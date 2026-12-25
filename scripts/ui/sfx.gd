class_name Sfx
## Fire-and-forget sound effects. Muted through settings.

static var on := true
static var _players := {}


static func play(name: String) -> void:
	if not on or DisplayServer.get_name() == "headless":
		return
	if not _players.has(name) or not is_instance_valid(_players[name]):
		var path := "res://assets/sfx/%s.wav" % name
		if not ResourceLoader.exists(path):
			return
		var p := AudioStreamPlayer.new()
		p.stream = load(path)
		p.volume_db = -6.0
		App.add_child(p)
		_players[name] = p
	_players[name].play()
