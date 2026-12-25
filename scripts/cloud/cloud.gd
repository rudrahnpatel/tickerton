class_name Cloud
extends Node
## Keeps one save file in the player's own Google Drive, in the hidden folder that only this
## game can open. There is no server of ours: the game talks to Google and to nobody else.

signal changed

const SCOPE := "https://www.googleapis.com/auth/drive.appdata"
const FILE := "tickerton.save"
const KEEP := "user://google.dat"
const QUIET := 8.0         ## seconds after the last change before it is sent
const OFTEN := 30.0        ## and never more often than this

## Tests point these at a stand-in for Google.
var auth_url := "https://accounts.google.com/o/oauth2/v2/auth"
var token_url := "https://oauth2.googleapis.com/token"
var api := "https://www.googleapis.com"
var open_browser := func(url: String): OS.shell_open(url)

var client_id := ""
var client_secret := ""    ## Google does not treat this as a secret for installed programs
var who := ""              ## the signed-in address
var note := ""             ## the last thing worth telling the player
var synced_at := 0
var busy := false
var _refresh := ""
var _access := ""
var _until := 0
var _seen_version := ""
var _sent := 0             ## essence of the copy Google has
var _due := -1.0
var _rest := 0.0
var _server: TCPServer
var _peer: StreamPeerTCP
var _heard := ""
var _state := ""
var _verifier := ""
var _give_up := 0.0
var _clicked := false
## Phones and browsers get their passes from Google's own code, through these two calls:
## `_ask_native` starts asking, `_take_native` gives the answer once there is one.
var _ask_native := Callable()
var _take_native := Callable()
var _drop_native := Callable()
var _web := false

const WEB := """
window.tkt = {out: ''};
(function () {
	const s = document.createElement('script');
	s.src = 'https://accounts.google.com/gsi/client';
	s.async = true;
	document.head.appendChild(s);
})();
window.tktAsk = function (id, scope, who, pick) {
	tkt.out = '';
	if (!window.google || !google.accounts) { tkt.out = 'eGoogle sign-in has not loaded yet. Try again in a moment.'; return; }
	const o = {client_id: id, scope: scope, prompt: pick ? 'select_account' : '',
		callback: r => { tkt.out = r.access_token ? 't' + r.access_token : (r.error === 'access_denied' ? 'c' : 'e' + r.error); },
		error_callback: e => { tkt.out = e.type === 'popup_closed' ? 'c' : (e.type === 'popup_failed_to_open' ? 'eYour browser blocked the Google window. Allow pop-ups for this page.' : 'e' + e.type); }};
	if (who) o.login_hint = who;
	google.accounts.oauth2.initTokenClient(o).requestAccessToken();
};
window.tktTake = function () { const a = tkt.out; tkt.out = ''; return a; };
"""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton("TickertonGoogle"):
		var g := Engine.get_singleton("TickertonGoogle")
		_ask_native = func(ask: bool): g.authorize(SCOPE, ask, who)
		_take_native = func() -> String: return g.take()
		_drop_native = func(t: String): g.drop(t)
	var cfg := ConfigFile.new()
	# A file beside the program wins over the one built in, so a finished build can be set up too.
	if cfg.load(OS.get_executable_path().get_base_dir().path_join("google.cfg")) == OK or cfg.load("res://google.cfg") == OK:
		client_id = cfg.get_value("desktop", "client_id", "")
		client_secret = cfg.get_value("desktop", "client_secret", "")
		if OS.has_feature("web") and cfg.get_value("web", "client_id", "") != "":
			_web = true
			client_id = cfg.get_value("web", "client_id")
			JavaScriptBridge.eval(WEB, true)
			_ask_native = func(ask: bool): JavaScriptBridge.eval("tktAsk(%s, %s, %s, %s)" % [JSON.stringify(client_id), JSON.stringify(SCOPE), JSON.stringify(who if who.contains("@") else ""), "true" if ask else "false"], true)
			_take_native = func() -> String: return str(JavaScriptBridge.eval("tktTake()", true))
	var f := FileAccess.open_encrypted_with_pass(KEEP, FileAccess.READ, _key()) if FileAccess.file_exists(KEEP) else null
	if f:
		var d = f.get_var()
		if d is Dictionary:
			who = d.get("who", "")
			_refresh = d.get("refresh", "")
			synced_at = d.get("synced_at", 0)


static func _key() -> String:
	return "tickerton" + ("" if OS.has_feature("web") else OS.get_unique_id())  # browsers have no machine id


func _keep() -> void:
	var f := FileAccess.open_encrypted_with_pass(KEEP, FileAccess.WRITE, _key())
	if f:
		f.store_var({"who": who, "refresh": _refresh, "synced_at": synced_at})


## Whether this copy of the game has been set up for signing in at all.
func available() -> bool:
	return _ask_native.is_valid() or (client_id != "" and not OS.has_feature("mobile") and not OS.has_feature("web"))


func signed_in() -> bool:
	return who != ""


func signing_in() -> bool:
	return _server != null


# --- signing in ---

func sign_in() -> void:
	note = ""
	if _ask_native.is_valid():
		busy = true
		changed.emit()
		var t := await _token(true)
		busy = false
		if t != "":
			await _welcome()
		changed.emit()
		return
	cancel()
	_server = TCPServer.new()
	if _server.listen(0, "127.0.0.1") != OK:
		_server = null
		_say("This computer would not let the game wait for Google's answer.")
		return
	_state = _random()
	_verifier = _random() + _random()
	_give_up = 300.0
	var ask := {"client_id": client_id, "redirect_uri": _back(), "response_type": "code", "scope": SCOPE, "state": _state,
		"code_challenge": _url64(_verifier.sha256_buffer()), "code_challenge_method": "S256", "access_type": "offline", "prompt": "consent"}
	open_browser.call(auth_url + "?" + _form(ask))
	changed.emit()


func cancel() -> void:
	if _server:
		_server.stop()
	_server = null
	_peer = null
	_heard = ""
	changed.emit()


func _back() -> String:
	return "http://127.0.0.1:%d" % _server.get_local_port()


static func _random() -> String:
	return _url64(Crypto.new().generate_random_bytes(32))


static func _url64(b: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").trim_suffix("=")


static func _form(d: Dictionary) -> String:
	return "&".join(d.keys().map(func(k): return "%s=%s" % [k, String(d[k]).uri_encode()]))


func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if _due >= 0.0:
		_due -= delta
		if _due < 0.0:
			if busy or _rest > 0.0:
				_due = 2.0
			else:
				sync()
	if _server == null:
		return
	_give_up -= delta
	if _give_up <= 0.0:
		cancel()
		_say("Signing in took too long. Try again.")
		return
	if _peer == null and _server.is_connection_available():
		_peer = _server.take_connection()
		_heard = ""
	if _peer:
		_peer.poll()
		if _peer.get_available_bytes() > 0:
			_heard += _peer.get_string(_peer.get_available_bytes())
		if _heard.contains("\r\n\r\n") or _heard.length() > 16384:
			_answered(_heard.get_slice("\r\n", 0))
		elif _peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peer = null


## The browser has come back to us. Anything without our own state is not Google's answer.
func _answered(line: String) -> void:
	var got := {}
	for x in line.get_slice(" ", 1).get_slice("?", 1).split("&"):
		got[x.get_slice("=", 0)] = x.get_slice("=", 1).uri_decode()
	if got.get("state", "") != _state:
		_page("404 Not Found", "Nothing here.")
		_peer = null
		return
	var back := _back()
	var fine: bool = got.has("code")
	_page("200 OK", "You are signed in. You can close this page and go back to Tickerton." if fine else "Signing in was cancelled. You can close this page.")
	cancel()
	if not fine:
		_say("Signing in was cancelled.")
		return
	busy = true
	changed.emit()
	var r := await _post(token_url, {"client_id": client_id, "client_secret": client_secret, "code": got.code, "code_verifier": _verifier,
		"grant_type": "authorization_code", "redirect_uri": back})
	busy = false
	if not _take_token(r):
		_say("Google did not accept the sign-in. Try again.")
		return
	await _welcome()


func _page(status: String, text: String) -> void:
	var html := "<!doctype html><meta charset=utf-8><title>Tickerton</title><body style='font:20px sans-serif;background:#3f2350;color:#fff;display:grid;place-items:center;height:90vh'><p>%s</p>" % text
	_peer.put_data(("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [status, html.to_utf8_buffer().size(), html]).to_utf8_buffer())


func _take_token(r: Dictionary) -> bool:
	var d = JSON.parse_string(r.body.get_string_from_utf8()) if r.code == 200 else null
	if not d is Dictionary or not d.has("access_token"):
		return false
	if d.has("scope") and not String(d.scope).contains(SCOPE):
		return false  # the box for the app folder was left unticked
	_access = d.access_token
	_until = App.clock() + int(d.get("expires_in", 3000)) - 120
	_refresh = d.get("refresh_token", _refresh)
	return true


func _welcome() -> void:
	var r := await _call(HTTPClient.METHOD_GET, "/drive/v3/about?fields=user(emailAddress)")
	var d = JSON.parse_string(r.body.get_string_from_utf8()) if r.code == 200 else null
	who = d.user.emailAddress if d is Dictionary and d.get("user") is Dictionary and d.user.has("emailAddress") else "your Google account"
	_seen_version = ""
	_sent = 0
	_keep()
	await sync()


## An access token that still works, or "". Only `ask` may show Google's own screens.
func _token(ask: bool = false) -> String:
	if _access != "" and App.clock() < _until:
		return _access
	if _ask_native.is_valid():
		return await _native(ask)
	if _refresh == "":
		return ""
	var r := await _post(token_url, {"client_id": client_id, "client_secret": client_secret, "refresh_token": _refresh, "grant_type": "refresh_token"})
	if _take_token(r):
		_keep()
		return _access
	if r.code in [400, 401]:  # access was withdrawn, or has run out
		_forget()
		_say("Google asks you to sign in again. Your progress here is safe.")
	return ""


func _native(ask: bool) -> String:
	if _web and not ask and not _clicked:
		return ""  # browsers only let Google open its window straight after a click
	_ask_native.call(ask)
	var a := ""
	var left := 300.0 if ask or _web else 20.0
	while a == "" and left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
		a = _take_native.call()
	match a.left(1):
		"t":
			_access = a.substr(1)
			_until = App.clock() + 3000
			return _access
		"n":
			_forget()
			_say("Google asks you to sign in again. Your progress here is safe.")
		"c":
			_say("Signing in was cancelled.")
		"u":
			_say("Google does not know this copy of the game yet. Whoever built it has to register it first: see docs/google-sign-in.md.")
		"e":
			if ask or _web:
				_say("Google said: %s" % a.substr(1))
		_:
			_say("Google did not answer. Try again.")
	return ""


## A browser's pass lasts an hour and only a click can renew it.
func needs_click() -> bool:
	return _web and signed_in() and (_access == "" or App.clock() >= _until)


## The player pressed "Sync now".
func sync_now() -> void:
	_clicked = true
	await sync()
	_clicked = false


func _forget() -> void:
	who = ""
	_refresh = ""
	_access = ""
	_due = -1.0
	if FileAccess.file_exists(KEEP):
		DirAccess.remove_absolute(KEEP)


## Progress stays on this device and in Drive. Only this device forgets its login: handing the
## pass back to Google could sign the player's other devices out as well.
func sign_out() -> void:
	_forget()
	changed.emit()


# --- the file in Drive ---

func soon() -> void:
	if signed_in() and _due < 0.0:
		_due = QUIET


## Fetch, join with what is here, and send back whatever Google did not have yet.
func sync() -> bool:
	if not signed_in() or busy or (needs_click() and not _clicked):
		return false
	busy = true
	_due = -1.0
	_rest = OFTEN
	changed.emit()
	var ok := await _sync()
	busy = false
	if ok:
		synced_at = App.clock()
		note = ""
		_keep()
	changed.emit()
	return ok


func _sync() -> bool:
	var files = await _files()
	if files == null:
		return false
	var remote := {}
	if files.is_empty():
		_sent = 0
	for f in files:
		if f.version == _seen_version and files.size() == 1:
			break  # nobody else has written since we did
		var r := await _call(HTTPClient.METHOD_GET, "/drive/v3/files/%s?alt=media" % f.id)
		if r.code != 200:
			return _trouble(r)
		var d := Merge.unpack(r.body)
		if d.is_empty():
			_sent = 0  # damaged, so replace it
			continue
		if d.version > App.SAVE_VERSION:
			_say("Another device has a newer version of the game. Update this one to sync.")
			return false
		remote = d if remote.is_empty() else Merge.docs(remote, d)
	if not remote.is_empty():
		_sent = Merge.essence(remote)
		var here := App.snapshot()
		var both := Merge.docs(here, remote)
		if Merge.essence(both) != Merge.essence(here):
			App.adopt(both)
	var now := App.snapshot()
	if files.size() == 1 and Merge.essence(now) == _sent:
		_seen_version = files[0].version
		return true
	var up: Dictionary
	if files.is_empty():
		up = await _create(Merge.pack(now))
	else:
		up = await _call(HTTPClient.METHOD_PATCH, "/upload/drive/v3/files/%s?uploadType=media&fields=id,version" % files[0].id, Merge.pack(now), "application/octet-stream")
	if up.code != 200:
		return _trouble(up)
	_sent = Merge.essence(now)
	_seen_version = str(JSON.parse_string(up.body.get_string_from_utf8()).get("version", ""))
	for f in files.slice(1):  # two devices made a first copy at the same moment
		await _call(HTTPClient.METHOD_DELETE, "/drive/v3/files/%s" % f.id)
	return true


func _files() -> Variant:
	var r := await _call(HTTPClient.METHOD_GET, "/drive/v3/files?spaces=appDataFolder&orderBy=createdTime&fields=files(id,version)&q=" + ("name='%s'" % FILE).uri_encode())
	var d = JSON.parse_string(r.body.get_string_from_utf8()) if r.code == 200 else null
	if not d is Dictionary:
		_trouble(r)
		return null
	return d.get("files", [])


func _create(data: PackedByteArray) -> Dictionary:
	var cut := "tickerton" + _random()
	var body := ("--%s\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n%s\r\n--%s\r\nContent-Type: application/octet-stream\r\n\r\n" % [cut, JSON.stringify({"name": FILE, "parents": ["appDataFolder"]}), cut]).to_utf8_buffer()
	body.append_array(data)
	body.append_array(("\r\n--%s--\r\n" % cut).to_utf8_buffer())
	return await _call(HTTPClient.METHOD_POST, "/upload/drive/v3/files?uploadType=multipart&fields=id,version", body, "multipart/related; boundary=" + cut)


## Remove the copy in Drive. What is on this device stays.
func delete_copy() -> bool:
	busy = true
	changed.emit()
	var files = await _files()
	var ok: bool = files != null
	for f in (files if ok else []):
		var r := await _call(HTTPClient.METHOD_DELETE, "/drive/v3/files/%s" % f.id)
		ok = ok and r.code in [200, 204, 404]
	busy = false
	changed.emit()
	return ok


func _trouble(r: Dictionary) -> bool:
	if signed_in():
		_say("Could not reach Google Drive. Your progress is saved here and will sync later." if r.code == 0 else "Google Drive answered with error %d. The game will try again." % r.code)
	return false


func _say(text: String) -> void:
	note = text
	changed.emit()


# --- requests ---

func _call(method: int, path: String, body := PackedByteArray(), type: String = "") -> Dictionary:
	for go in 2:
		var t := await _token()
		if t == "":
			return {"code": 0, "body": PackedByteArray()}
		var head := ["Authorization: Bearer " + t]
		if type != "":
			head.append("Content-Type: " + type)
		var r := await _http(method, api + path, head, body)
		if r.code != 401:
			return r
		if _drop_native.is_valid():
			_drop_native.call(t)
		_access = ""  # ran out early; ask for a new one, once
	return {"code": 401, "body": PackedByteArray()}


func _post(url: String, form: Dictionary) -> Dictionary:
	return await _http(HTTPClient.METHOD_POST, url, ["Content-Type: application/x-www-form-urlencoded"], _form(form).to_utf8_buffer())


func _http(method: int, url: String, head: Array, body: PackedByteArray) -> Dictionary:
	var r := HTTPRequest.new()
	r.timeout = 20.0
	add_child(r)
	if r.request_raw(url, head, method, body) != OK:
		r.queue_free()
		return {"code": 0, "body": PackedByteArray()}
	var got: Array = await r.request_completed
	r.queue_free()
	return {"code": got[1] if got[0] == HTTPRequest.RESULT_SUCCESS else 0, "body": got[3]}
