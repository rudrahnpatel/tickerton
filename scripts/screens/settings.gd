class_name Settings

static func open(main: Main) -> void:
	var col := main.open_sheet("Settings")
	var s: Dictionary = App.profile.settings
	col.add_child(CloudCard.new())
	for x in [["sound", "Sound effects", ""], ["color_blind", "Colour-blind palette", "Gains in blue, losses in orange."], ["calm", "Calm mode", "No moving crowd, clouds or fades."]]:
		var c := Kit.card(Kit.CARD, 14, 2)
		var row := Kit.hbox(10)
		var v := Kit.vbox(1)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(Kit.label(x[1], 17, Kit.INK, "bold"))
		if x[2] != "":
			v.add_child(Kit.label(x[2], 15, Kit.INK_SOFT, "body", true))
		row.add_child(v)
		var b := Kit.button("On" if s[x[0]] else "Off", "dark" if s[x[0]] else "plain")
		b.custom_minimum_size.x = 74
		b.pressed.connect(func():
			s[x[0]] = not s[x[0]]
			b.text = "On" if s[x[0]] else "Off"
			Kit.paint_button(b, "dark" if s[x[0]] else "plain")
			App.apply_settings()
			App.save_game()
			main.refresh_screen())
		row.add_child(b)
		c[1].add_child(row)
		col.add_child(c[0])
	if App.updater.kind != "":
		var up := UpdateSheet.Card.new()
		up.main = main
		col.add_child(up)
	if App.market is LiveMarket:
		var key: String = App.place
		col.add_child(Kit.button("Close this %s account" % Exchange.now.name, "plain", "arrows-clockwise", func():
			_confirm(main, "Close this account?", "Your pretend holdings and their history on this market are dropped. You can open a new account at any time. Lessons, XP and best scores stay.", "Close it", func():
				App.close_place(key)
				main.show_screen("town"))))
	elif App.market:
		col.add_child(Kit.button("Start a new season", "plain", "arrows-clockwise", func():
			_confirm(main, "Start a new season?", "Your current holdings are dropped and this season is not graded. Lessons, XP and best scores stay.", "Start over", func():
				App.new_season()
				main.show_screen("town"))))
	col.add_child(Kit.button("Erase all progress", "plain", "x-circle", func():
		_confirm(main, "Erase everything?", "This deletes your XP, lessons, scores and accounts on this device%s. It cannot be undone." % (", in Google Drive, and on your other devices when they next sync" if App.cloud.signed_in() else ""), "Erase it all", func():
			App.erase_everything()
			main.show_screen("title"))))
	col.add_child(Kit.label("Tickerton is a game and never places a real order. The practice town is invented. Live markets show real companies with data from Yahoo Finance, which can be late or wrong. The game is not connected with those companies, Yahoo or any exchange, and nothing here is financial advice.", 14, Kit.INK_SOFT, "body", true))
	col.add_child(Kit.label("Version %s. Made with Godot. Fonts: Bungee, Barlow, Hind, Noto (OFL). Icons: Phosphor (MIT)." % ProjectSettings.get_setting("application/config/version"), 14, Kit.INK_SOFT, "body", true))


static func _confirm(main: Main, title: String, body: String, yes: String, act: Callable) -> void:
	var foot := Kit.hbox(10)
	var keep := Kit.button("Keep playing", "primary", "", main.close_sheet)
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(Kit.button(yes, "bad", "", func():
		main.close_sheet()
		main.close_sheet()
		act.call()))
	foot.add_child(keep)
	var col := main.open_sheet(title, true, foot)
	col.add_child(Kit.label(body, 16, Kit.INK, "body", true))


class CloudCard extends PanelContainer:
	## Sign in with Google, and what it does and does not touch.
	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 16, 14))

	func _ready() -> void:
		App.cloud.changed.connect(_soon)
		_fill()

	func _soon() -> void:
		App.when_free(_fill)

	func _fill() -> void:
		Kit.clear(self)
		var cl := App.cloud
		var v := Kit.vbox(8)
		add_child(v)
		v.add_child(Kit.label("Play on all your devices", 17, Kit.INK, "bold", true))
		if not cl.available():
			v.add_child(Kit.label("Google sign-in is not set up in this copy of the game yet, so progress stays on this device.", 15, Kit.INK_SOFT, "body", true))
			return
		if cl.signing_in():
			v.add_child(Kit.label("Finish signing in in your browser, then come back here.", 15, Kit.INK, "body", true))
			v.add_child(Kit.button("Cancel", "plain", "", cl.cancel))
		elif cl.signed_in():
			var when := "Syncing now" if cl.busy else ("Not synced yet" if cl.synced_at == 0 else "Last synced %s" % _ago(App.clock() - cl.synced_at))
			v.add_child(Kit.label("%s\n%s" % [cl.who, when], 15, Kit.INK, "num", true))
			var row := Kit.flow(8)
			var now := Kit.button("Sync now", "primary", "arrows-clockwise", cl.sync_now)
			now.disabled = cl.busy
			row.add_child(now)
			row.add_child(Kit.button("Sign out", "plain", "sign-out", cl.sign_out))
			row.add_child(Kit.button("Delete the copy in Drive", "plain", "x-circle", _delete))
			v.add_child(row)
			if cl.needs_click():
				v.add_child(Kit.label("Browsers let the game stay connected for an hour at a time. Press Sync now to connect again.", 14, Kit.INK_SOFT, "body", true))
		else:
			v.add_child(Kit.label("Sign in with Google to carry your XP, lessons and market accounts between phone and computer. They are kept in a private folder in your own Google Drive. The game cannot see your other files.", 15, Kit.INK, "body", true))
			v.add_child(Kit.label("Lessons and XP from both devices are added together. For each market, the account you played most recently is kept.", 14, Kit.INK_SOFT, "body", true))
			var go := Kit.button("Sign in with Google", "primary", "", cl.sign_in)
			go.disabled = cl.busy
			v.add_child(go)
		if cl.note != "":
			v.add_child(Kit.label(cl.note, 15, Kit.down(), "semi", true))

	func _delete() -> void:
		var cl := App.cloud
		if await cl.delete_copy():
			cl.sign_out()  # otherwise the next sync would put it straight back
			cl.note = "The copy in Drive is gone and you are signed out. Your progress on this device is untouched."
			cl.changed.emit()

	static func _ago(s: int) -> String:
		return "just now" if s < 90 else ("%d min ago" % (s / 60) if s < 5400 else ("%d hours ago" % (s / 3600) if s < 172800 else "%d days ago" % (s / 86400)))
