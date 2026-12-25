class_name Updater
extends Node
## Finds a newer release on GitHub, fetches it and puts it in place. Android shows its own install
## screen at the end. On a computer the program file is replaced and the game starts again.
## Nothing about the player is sent. The web version needs none of this: a reload is the update.

signal changed

const REPO := "rudrahnpatel/tickerton"
const EVERY := 6 * 3600
const KEEP := "user://updates.cfg"
const DIR := "user://updates"
const FILES := {"android": ".apk", "linux": "-linux.zip", "windows": "-windows.zip"}  ## how each one's file in a release ends

## "" nothing known, "checking", "current", "found", "fetching", "ready", "placing", "failed"
var state := ""
var offer := {}        ## {tag, version, notes, page, name, url, size, digest}
var part := 0.0
var note := ""
var ask := false       ## a new version has been found and the player has not been asked yet
var waiting := false   ## for the player to allow installs in Android's settings
var last := 0
var skipped := ""
var pending := ""      ## a version that is downloaded but not in place yet, so its file is kept
var kind := ""         ## which file this copy needs, "" if it cannot update itself
var here := ""         ## the version that is running
var api := "https://api.github.com"
var _exe := ""
var _req: Fetch
var _native: Object
var _open := OS.shell_open


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	here = ProjectSettings.get_setting("application/config/version")
	_exe = OS.get_executable_path()  # asked for now, because Linux gives another answer once the file is replaced
	if OS.has_feature("template"):
		if OS.has_feature("android") and Engine.has_singleton("TickertonGoogle"):
			_native = Engine.get_singleton("TickertonGoogle")
			kind = "android"
		elif OS.has_feature("x86_64"):
			kind = "windows" if OS.has_feature("windows") else ("linux" if OS.has_feature("linux") else "")
	if kind == "":
		return
	start()
	if kind == "windows":  # the program an update replaced, once it has really ended
		get_tree().create_timer(8.0).timeout.connect(func():
			if FileAccess.file_exists(_exe + ".old"):
				DirAccess.remove_absolute(_exe + ".old"))
	var t := Timer.new()
	t.wait_time = 900.0
	t.timeout.connect(check)
	add_child(t)
	t.start()


func start() -> void:
	var c := ConfigFile.new()
	c.load(KEEP)
	last = c.get_value("updates", "last", 0)
	skipped = c.get_value("updates", "skipped", "")
	pending = c.get_value("updates", "pending", "")
	if not newer(pending, here):
		pending = ""
	var before: String = c.get_value("updates", "version", here)
	if newer(here, before):
		App.toast.emit.call_deferred("Tickerton is now version %s." % here, "good")
	_tidy()
	_keep()
	check()


func _keep() -> void:
	var c := ConfigFile.new()
	for x in [["last", last], ["skipped", skipped], ["pending", pending], ["version", here]]:
		c.set_value("updates", x[0], x[1])
	c.save(KEEP)


## Downloads for versions we already have.
func _tidy() -> void:
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if not (pending != "" and f.contains(pending.trim_prefix("v"))):
			DirAccess.remove_absolute(DIR + "/" + f)


func _now(s: String, why: String = "") -> void:
	state = s
	note = why
	changed.emit()


# --- versions ---

## "v1.2.3" -> [1, 2, 3], or [] for anything that is not a plain version.
static func parse(v: String) -> Array:
	var r := RegEx.create_from_string("^v?(\\d+)\\.(\\d+)(?:\\.(\\d+))?$").search(v.strip_edges())
	return [int(r.get_string(1)), int(r.get_string(2)), int(r.get_string(3))] if r else []


static func newer(a: String, b: String) -> bool:
	return parse(a) != [] and parse(b) != [] and parse(a) > parse(b)


## What a release offers this copy, or {}.
static func read(d: Variant, for_kind: String, version: String) -> Dictionary:
	if not (d is Dictionary and d.get("tag_name") is String) or d.get("draft", false) or d.get("prerelease", false) or not newer(d.tag_name, version):
		return {}
	for a in d.get("assets", []):
		if str(a.get("name", "")).to_lower().ends_with(FILES[for_kind]) and str(a.get("browser_download_url", "")).begins_with("https://"):
			return {"tag": d.tag_name, "version": d.tag_name.trim_prefix("v"), "notes": d.body if d.get("body") is String else "", "page": str(d.get("html_url", "")),
				"name": str(a.name).get_file().validate_filename(), "url": a.browser_download_url, "size": int(a.get("size", 0)), "digest": a.digest if a.get("digest") is String else ""}
	return {}


## Release notes as [[is a point in a list, text]], up to the first line across, below which is only for the website.
static func lines(notes: String) -> Array:
	var out := []
	for l in notes.split("\n"):
		var t := l.strip_edges()
		if t.begins_with("---"):
			break
		var point := t.begins_with("- ") or t.begins_with("* ")
		t = t.trim_prefix("- ").trim_prefix("* ").lstrip("# ").replace("**", "").replace("`", "")
		if t != "":
			out.append([point, t])
	return out


# --- looking ---

## By itself at most every six hours, and silent if it goes wrong. By hand always, and it says so.
func check(by_hand: bool = false) -> void:
	if kind == "" or state in ["checking", "fetching", "ready", "placing"]:
		return
	var now := App.clock()
	if not by_hand and (state == "found" or (pending == "" and now >= last and now - last < EVERY)):
		return
	_now("checking")
	var r := Fetch.new()
	r.timeout = 20.0
	add_child(r)
	var got := await r.send("%s/repos/%s/releases/latest" % [api, REPO], ["Accept: application/vnd.github+json", "X-GitHub-Api-Version: 2022-11-28", "User-Agent: Tickerton/" + here])
	r.queue_free()
	if got[1] in [200, 404]:
		last = now
	_keep()
	if got[1] == 404:  # no release yet
		_now("current")
	elif got[1] != 200:
		_now("failed" if by_hand else "", "GitHub could not be reached. Are you online?" if got[1] == 0 else "GitHub answered with error %d. Try again later." % got[1])
	else:
		offer = read(JSON.parse_string(got[3].get_string_from_utf8()), kind, here)
		ask = not offer.is_empty() and not by_hand and offer.tag != skipped
		_now("current" if offer.is_empty() else "found")


func skip() -> void:
	skipped = offer.tag
	pending = ""
	_tidy()
	_keep()
	_now("found")


# --- fetching ---

func file() -> String:
	return DIR + "/" + offer.name


## All of it, and exactly what GitHub says it is.
func _whole(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or (offer.size > 0 and f.get_length() != offer.size):
		return false
	f.close()
	return not offer.digest.begins_with("sha256:") or FileAccess.get_sha256(path) == offer.digest.trim_prefix("sha256:").to_lower()


func fetch() -> void:
	if offer.is_empty() or state in ["fetching", "placing"]:
		return
	part = 0.0
	_now("fetching")
	DirAccess.make_dir_recursive_absolute(DIR)
	if not _whole(file()):
		var tmp := file() + ".part"
		_req = Fetch.new()
		_req.stall = 30.0
		_req.accept_gzip = false
		_req.download_chunk_size = 1 << 20
		_req.download_file = tmp
		add_child(_req)
		var got := await _req.send(offer.url, ["User-Agent: Tickerton/" + here])
		_req.queue_free()
		_req = null
		if state != "fetching":
			DirAccess.remove_absolute(tmp)
			return  # cancelled
		if got[0] != HTTPRequest.RESULT_SUCCESS or got[1] != 200:
			DirAccess.remove_absolute(tmp)
			_now("failed", "The download stopped halfway." if got[1] in [0, 200] else "GitHub answered with error %d." % got[1])
			return
		if not _whole(tmp):
			DirAccess.remove_absolute(tmp)
			_now("failed", "The download arrived damaged, so it was thrown away.")
			return
		DirAccess.rename_absolute(tmp, file())
	part = 1.0
	pending = offer.tag
	_keep()
	_now("ready")


func cancel() -> void:
	if state == "fetching" and _req:
		_now("found")
		_req.drop()


func _process(_delta: float) -> void:
	if _req and state == "fetching" and offer.size > 0:
		var p := clampf(_req.get_downloaded_bytes() / float(offer.size), 0.0, 1.0)
		if p - part >= 0.01:
			part = p
			changed.emit()


# --- putting it in place ---

func install() -> void:
	if state != "ready":
		return
	if kind == "android":
		if not _native.canInstall():
			waiting = true  # some phones close the game when this is changed, and then it asks again
			_native.askInstall()
			changed.emit()
			return
		waiting = false
		if _open.call(ProjectSettings.globalize_path(file())) != OK:
			_now("failed", "Android would not open the download.")
		return
	_now("placing")
	await get_tree().process_frame
	await get_tree().process_frame
	await App.send_last()
	if swap():
		OS.create_process(_exe, OS.get_cmdline_args())
		get_tree().quit()


## Called when the player comes back to the game.
func back() -> void:
	if waiting and _native and _native.canInstall():
		install()
	check()


## Replace the program with the one in the download. The game must close right after, because
## it reads its pictures and sounds from that file.
func swap() -> bool:
	var zip := ZIPReader.new()
	var data := PackedByteArray()
	if zip.open(file()) == OK:
		for f in zip.get_files():
			if f.ends_with(".exe" if kind == "windows" else ".x86_64"):
				data = zip.read_file(f)
		zip.close()
	if data.is_empty():
		_now("failed", "The download could not be unpacked.")
		return false
	var f := FileAccess.open(_exe + ".new", FileAccess.WRITE)
	var written := f != null and f.store_buffer(data)
	if f:
		f.close()
	if not written:
		DirAccess.remove_absolute(_exe + ".new")
		_now("failed", "The game may not change files in its own folder, or the disk is full. You can get the new version from the download page.")
		return false
	if kind == "windows":  # a running program can be renamed there, but not replaced
		DirAccess.rename_absolute(_exe, _exe + ".old")
	else:
		FileAccess.set_unix_permissions(_exe + ".new", 0x1ed)  # rwxr-xr-x
	if DirAccess.rename_absolute(_exe + ".new", _exe) != OK:
		if kind == "windows":
			DirAccess.rename_absolute(_exe + ".old", _exe)
		DirAccess.remove_absolute(_exe + ".new")
		_now("failed", "The new version could not be put in place. You can get it from the download page.")
		return false
	return true


## The game is closing anyway: a finished download on a computer can go in now.
func closing() -> void:
	if state == "ready" and kind != "android":
		swap()
