class_name UpdateSheet
extends VBoxContainer
## Asks whether to update, shows the download, and starts the install.

var main: Main
var _shown := ""
var _bar: AcademyScreen.Progress
var _count: Label


static func open(m: Main) -> void:
	App.set_speed(0)
	App.updater.ask = false
	var s := UpdateSheet.new()
	s.main = m
	m.open_sheet("Tickerton %s is out" % App.updater.offer.version).add_child(s)


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	App.updater.changed.connect(_soon)
	_fill()


func _soon() -> void:
	App.when_free(_fill)


func _fill() -> void:
	var u := App.updater
	if u.offer.is_empty():  # withdrawn since
		main.close_sheet.call_deferred()
		return
	var now := u.state + str(u.waiting)
	if now != _shown:  # so a button is never swapped from under a finger
		_shown = now
		_build(u)
	if _bar and u.state == "fetching":
		_bar.part = u.part
		_bar.queue_redraw()
		_count.text = "%.0f of %.0f MB" % [u.part * u.offer.size / 1e6, u.offer.size / 1e6]


func _build(u: Updater) -> void:
	Kit.clear(self)
	_bar = null
	match u.state:
		"found", "checking", "current":
			add_child(Kit.label("You have version %s. Your progress stays as it is." % u.here, 15, Kit.INK_SOFT, "body", true))
			for l in Updater.lines(u.offer.notes):
				add_child(Kit.bullet("check-circle", Kit.SKY_DEEP, l[1]) if l[0] else Kit.label(l[1], 16, Kit.INK, "body", true))
			add_child(Kit.button("Update", "primary", "", u.fetch))
			add_child(Kit.button("Later", "plain", "", main.close_sheet))
			if u.skipped != u.offer.tag:
				add_child(Kit.button("Skip this version", "quiet", "", func():
					u.skip()
					main.close_sheet()))
		"fetching":
			_bar = AcademyScreen.Progress.make(u.part, Kit.PLUM_LIGHT, Kit.CARD, 14)
			_count = Kit.label("", 15, Kit.INK_SOFT, "num")
			add_child(_bar)
			add_child(_count)
			add_child(Kit.button("Play on meanwhile", "primary", "", main.close_sheet))
			add_child(Kit.button("Cancel", "plain", "", u.cancel))
		"ready":
			if u.kind != "android":
				add_child(Kit.label("The new version is ready. The game closes and starts again, which takes a few seconds.", 16, Kit.INK, "body", true))
				add_child(Kit.button("Restart now", "primary", "arrows-clockwise", u.install))
				add_child(Kit.button("When I close the game", "plain", "", main.close_sheet))
			else:
				add_child(Kit.label("Android wants your permission first. Allow installs from Tickerton, then come back here, and the update goes on." if u.waiting else "The new version is ready. Android asks you to confirm the update.", 16, Kit.INK, "body", true))
				add_child(Kit.button("Install", "primary", "", u.install))
				add_child(Kit.button("Later", "plain", "", main.close_sheet))
		"placing":
			add_child(Kit.label("Putting the new version in place.", 16, Kit.INK, "body", true))
		"failed":
			add_child(Kit.speech("bear", "worried", u.note))
			add_child(Kit.button("Try again", "primary", "arrows-clockwise", u.fetch))
			if u.offer.page != "":
				add_child(Kit.button("Open the download page", "plain", "", func(): OS.shell_open(u.offer.page)))
			add_child(Kit.button("Later", "plain", "", main.close_sheet))


class Card extends PanelContainer:
	## The same in one line, for Settings.
	var main: Main

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 16, 14))

	func _ready() -> void:
		App.updater.changed.connect(_soon)
		_fill()

	func _soon() -> void:
		App.when_free(_fill)

	func _fill() -> void:
		Kit.clear(self)
		var u := App.updater
		var known := not u.offer.is_empty()
		var row := Kit.hbox(10)
		var v := Kit.vbox(1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(Kit.label("Updates", 17, Kit.INK, "bold"))
		var says := "Version %s. The game looks for a new one by itself." % u.here
		match u.state:
			"checking": says = "Looking for a new version."
			"current": says = "Version %s is the latest." % u.here
			"found": says = "Version %s is out. You have %s." % [u.offer.version, u.here]
			"fetching": says = "Downloading version %s, %d%%." % [u.offer.version, roundi(u.part * 100)]
			"ready": says = "Version %s is ready to install." % u.offer.version
			"failed": says = u.note
		v.add_child(Kit.label(says, 15, Kit.INK_SOFT, "body", true))
		row.add_child(v)
		var b := Kit.button("Show" if known else "Check", "primary" if known else "plain", "", func():
			if known:
				UpdateSheet.open(main)
			else:
				u.check(true))
		b.accessibility_name = "Show the update" if known else "Check for updates"
		b.custom_minimum_size.x = 84
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = u.state in ["checking", "placing"]
		row.add_child(b)
		add_child(row)
