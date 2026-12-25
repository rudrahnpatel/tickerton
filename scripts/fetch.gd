class_name Fetch
extends HTTPRequest
## A web request that goes over IPv4 where it can. Some networks hand out IPv6 addresses that lead
## nowhere. The engine tries those first and waits half a minute on each, longer than anything here may take.

static var _engine_way := {}            ## hosts that did not answer over IPv4: leave the choice to the engine
static var trust: X509Certificate       ## only for tests, which run their own server

var as_is := false   ## send it without looking up the address, for a request that goes through a proxy
var stall := 0.0     ## give up after this many seconds without a single byte. 0 means only `timeout` counts.
var _still := 0.0
var _had := 0
var _sent := false
var _dropped := false


## Gives [result, code, headers, body], like request_completed. Follows redirects.
func send(url: String, head: Array = [], method: int = HTTPClient.METHOD_GET, body: PackedByteArray = PackedByteArray()) -> Array:
	max_redirects = 0  # each hop needs its own address
	for hop in 8:
		var host := url.get_slice("://", 1).get_slice("/", 0).get_slice("?", 0)
		var direct := as_is or OS.has_feature("web") or not url.begins_with("https://") or _engine_way.has(host)
		var ip := "" if direct else await _ipv4(host.get_slice(":", 0))
		var to := url
		var h := PackedStringArray(head)
		if ip != "":
			set_tls_options(TLSOptions.client(trust, host.get_slice(":", 0)))  # the certificate must still be the host's
			to = "https://%s%s%s" % [ip, ":" + host.get_slice(":", 1) if host.contains(":") else "", url.trim_prefix("https://" + host)]
			h.append("Host: " + host)
		elif not as_is:
			set_tls_options(TLSOptions.client(trust))
		_still = 0.0
		_had = 0
		_dropped = false
		if request_raw(to, h, method, body) != OK:
			return [RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()]
		_sent = true
		var got: Array = await request_completed
		_sent = false
		if got[1] == 0 and not _dropped and get_downloaded_bytes() == 0:  # nobody there, rather than cut off
			IP.clear_cache(host.get_slice(":", 0))
			if ip != "":
				_engine_way[host] = true
			else:
				_engine_way.erase(host)
		if got[0] != RESULT_REDIRECT_LIMIT_REACHED or method != HTTPClient.METHOD_GET:
			return got
		var next := ""
		for x: String in got[2]:
			if x.to_lower().begins_with("location:"):
				next = x.substr(9).strip_edges()
		if next == "" or (url.begins_with("https://") and next.begins_with("http://")):
			return got
		url = next if next.contains("://") else url.get_slice("://", 0) + "://" + host + next
	return [RESULT_REDIRECT_LIMIT_REACHED, 0, PackedStringArray(), PackedByteArray()]


## Stop. send() then returns with code 0.
func drop() -> void:
	if _sent:
		_dropped = true
		cancel_request()
		request_completed.emit(RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())


func _process(delta: float) -> void:
	if not _sent or stall <= 0.0:
		return
	_still = 0.0 if get_downloaded_bytes() != _had else _still + delta
	_had = get_downloaded_bytes()
	if _still > stall:
		drop()
		_dropped = false


func _ipv4(host: String) -> String:
	if host.is_valid_ip_address():
		return ""
	var id := IP.resolve_hostname_queue_item(host, IP.TYPE_IPV4)
	if id == IP.RESOLVER_INVALID_ID:
		return ""
	var late := Time.get_ticks_msec() + 5000
	while IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_WAITING and Time.get_ticks_msec() < late:
		await get_tree().process_frame
	var ip := IP.get_resolve_item_address(id) if IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(id)
	return ip
