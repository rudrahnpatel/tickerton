class_name Merge
## Joins the progress of two devices without losing any. Lessons, quests, scores and XP add up.
## Each market account is one story, so there the one played most recently is kept.

static func docs(mine: Dictionary, theirs: Dictionary) -> Dictionary:
	var a: Dictionary = mine.profile
	var b: Dictionary = theirs.profile
	# "Erase all progress" on one device must not be undone by an older copy from another. Every
	# fresh start is a new life with its own name, and erasing names the lives that ended, so
	# progress that was never part of the erased one is safe.
	for x in [[mine, theirs], [theirs, mine]]:
		if x[0].profile.lives.keys().any(func(k): return x[1].profile.dead.has(k)):
			var out: Dictionary = x[1].duplicate(true)
			_local(out.profile, a)
			return out
	var p: Dictionary = a.duplicate(true)
	p.xp_by = _most(a.xp_by, b.xp_by)
	p.xp = 0
	for k in p.xp_by:
		p.xp += p.xp_by[k]
	p.lessons = _most(a.lessons, b.lessons)
	p.best = _most(a.best, b.best)
	p.closed = _most(a.closed, b.closed)
	for k in ["quests", "seen", "lives", "dead"]:
		p[k] = a[k].merged(b[k])
	p.intro = a.intro or b.intro
	for x in b.seasons:
		if not a.seasons.any(func(y): return y.get("at", 0) == x.get("at", 0) and y.total == x.total):
			p.seasons.append(x)
	p.seasons.sort_custom(func(x, y): return x.get("at", 0) < y.get("at", 0))
	var places := {}
	for src in [mine.places, theirs.places]:
		for k in src:
			var x: Dictionary = src[k]
			if x.touched <= p.closed.get(k, 0):
				continue  # closed on one device after it was last played on the other
			if not places.has(k) or _newer(x, places[k]):
				places[k] = x
	return {"version": maxi(mine.version, theirs.version), "profile": p, "places": places}


## Settings and the market on screen belong to the device, not to the player.
static func _local(p: Dictionary, mine: Dictionary) -> void:
	for k in ["settings", "place", "exchange"]:
		p[k] = mine[k]


static func _most(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = maxi(int(out.get(k, 0)), int(b[k]))
	return out


static func _newer(x: Dictionary, y: Dictionary) -> bool:
	if x.touched != y.touched:
		return x.touched > y.touched
	return x.book.get("seen", x.market.get("day", 0)) > y.book.get("seen", y.market.get("day", 0))


## Everything that should be the same on every device, for telling whether two copies differ.
static func essence(d: Dictionary) -> int:
	var p: Dictionary = d.profile.duplicate()
	for k in ["settings", "place", "exchange", "looked"]:
		p.erase(k)
	var t := {}
	for k in d.places:
		t[k] = [d.places[k].touched, d.places[k].book.get("seen", d.places[k].market.get("day", 0))]
	return [_sorted(p), _sorted(t)].hash()


static func _sorted(v: Variant) -> Variant:
	if v is Dictionary:
		var keys: Array = v.keys()
		keys.sort()
		return keys.map(func(k): return [k, _sorted(v[k])])
	return v.map(func(x): return _sorted(x)) if v is Array else v


# --- the file ---

const MARK := "TKT1"

static func pack(d: Dictionary) -> PackedByteArray:
	return MARK.to_ascii_buffer() + var_to_bytes(d).compress(FileAccess.COMPRESSION_GZIP)


static func unpack(b: PackedByteArray) -> Dictionary:
	if b.size() < 8 or b.slice(0, 4).get_string_from_ascii() != MARK:
		return {}
	var raw := b.slice(4).decompress_dynamic(64 << 20, FileAccess.COMPRESSION_GZIP)
	if raw.is_empty():
		return {}
	var d = bytes_to_var(raw)  # plain data only: objects are refused
	if not (d is Dictionary and d.get("version") is int and d.get("profile") is Dictionary and d.get("places") is Dictionary):
		return {}
	return d
