class_name Settings

static func open(main: Main) -> void:
	var col := main.open_sheet("Settings")
	var s: Dictionary = App.profile.settings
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
	if App.market is LiveMarket:
		var key: String = App.place
		col.add_child(Kit.button("Close this %s account" % Exchange.now.name, "plain", "arrows-clockwise", func():
			_confirm(main, "Close this account?", "Your pretend holdings and their history on this market are dropped. You can open a new account at any time. Lessons, XP and best scores stay.", "Close it", func():
				App.close_place(key)
				main.show_screen("town"))))
	elif App.market:
		col.add_child(Kit.button("Abandon this season and start a new one", "plain", "arrows-clockwise", func():
			_confirm(main, "Start a new season?", "Your current holdings are dropped and this season is not graded. Lessons, XP and best scores stay.", "Start over", func():
				App.new_season()
				main.show_screen("town"))))
	col.add_child(Kit.button("Erase all progress", "plain", "x-circle", func():
		_confirm(main, "Erase everything?", "This deletes your XP, lessons, scores and seasons on this device. It cannot be undone.", "Erase it all", func():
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
