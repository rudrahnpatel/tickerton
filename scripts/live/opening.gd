class_name Opening
## A real market on its way to being opened, which takes a few dozen small requests.
## Every answer goes to disk as it comes in, so closing the sheet, or the whole game, loses nothing.

const BOOKS_KEEP := 7 * 86400  ## seconds before accounts are asked for again. Prices last until the day is over.

var key := ""
var quotes := {}
var books := {}
var at := {}       ## [symbol, kind] -> when the answer came in
var gone := {}     ## [symbol, kind] -> why the price service has nothing usable. Not kept on disk.
var going := true  ## false once the player has stopped it, or it has failed
var why := ""      ## what is holding it up
var next_try := 0


static func path(k: String) -> String:
	return "user://opening-%s.dat" % k


## Pick up where an earlier try left off, or null if there was none.
static func resume(k: String) -> Opening:
	if not FileAccess.file_exists(path(k)):
		return null
	var f := FileAccess.open(path(k), FileAccess.READ)
	var d = f.get_var() if f else null
	if not (d is Dictionary and d.has_all(["quotes", "books", "at", "going"])):
		return null
	var o := Opening.new()
	o.key = k
	o.quotes = d.quotes
	o.books = d.books
	o.at = d.at
	o.going = d.going
	return o


static func forget(k: String) -> void:
	if FileAccess.file_exists(path(k)):
		DirAccess.remove_absolute(path(k))


func save() -> void:
	var f := FileAccess.open(path(key) + ".tmp", FileAccess.WRITE)
	if f == null:
		return  # it still opens, it just starts over if the game is closed first
	f.store_var({"quotes": quotes, "books": books, "at": at, "going": going})
	f.close()
	DirAccess.rename_absolute(path(key) + ".tmp", path(key))


func go() -> void:
	going = true
	gone = {}
	why = ""
	next_try = 0
	save()


func stop(because: String = "") -> void:
	going = false
	why = because
	save()


## The fund first, then each company's prices and accounts.
func parts() -> Array:
	var out := [[Roster.FUNDS[key].symbol, "quote"]]
	for x in Roster.companies(key):
		out.append([x.symbol, "quote"])
		out.append([x.symbol, "accounts"])
	return out


func total() -> int:
	return parts().size()


func done() -> int:
	return parts().filter(func(p): return at.has(p) or gone.has(p)).size()


func _fresh(p: Array, now: int) -> bool:
	if not at.has(p):
		return false
	if p[1] == "accounts":
		return now - at[p] < BOOKS_KEEP
	var off := int(quotes[p[0]].offset)
	return floori((at[p] + off) / 86400.0) == floori((now + off) / 86400.0)


## What to ask for next, or [] once everything that can be had is in.
func next(now: int) -> Array:
	for p in parts():
		if not gone.has(p) and not _fresh(p, now):
			at.erase(p)
			return p
	return []


## Returns false if the answer is not for this market.
func take(symbol: String, kind: String, data: Variant, now: int) -> bool:
	var p := [symbol, kind]
	if not parts().has(p):
		return false
	(quotes if kind == "quote" else books)[symbol] = data
	at[p] = now
	why = ""
	next_try = 0
	save()
	return true


## `again`: the trouble is with the connection, not with this one company, so it is worth another try.
func miss(symbol: String, kind: String, because: String, again: bool, now: int) -> bool:
	var p := [symbol, kind]
	if not parts().has(p):
		return false
	why = because
	if again:
		next_try = now + 10
	else:
		gone[p] = because
	return true


func symbols() -> Array:
	return books.keys().filter(func(k): return quotes.has(k) and LiveMarket.fits(quotes[k], books[k]))


func enough() -> bool:
	return symbols().size() >= App.MIN_STREET and quotes.has(Roster.FUNDS[key].symbol)
