class_name TitleScreen
extends Screen
## Welcome: a slice of the street, then Bo and Bea introduce the idea in three beats.

const BEATS := [
	["bull", "happy", "Welcome to Tickerton! Every building on this street is a company, and you can own a piece of any of them."],
	["bear", "calm", "I'm Bea. He's Bo. He sees the bright side, I read the small print. Listen to both of us, then check the numbers yourself."],
	["bull", "calm", "Practise in this invented town, where three years pass in minutes. Or trade real companies on the NSE, the BSE or in the US, at real prices, with pretend money."],
	["bear", "happy", "Prices follow moods for weeks and businesses for years. Your job is to tell the two apart. Ready?"],
]

var _beat := 0
var _say: Control


func build() -> void:
	if App.market == null:
		App.new_season()
	var tarmac := ColorRect.new()
	tarmac.color = TownView.TARMAC
	fill(tarmac)
	var view := TownView.new()
	view.headroom = 4.0 if not wide else 150.0
	fill(view)
	view.offset_bottom = -232.0 if not wide else -190.0
	view.picked.connect(func(_id): pass)
	view.focus_on(4)
	var col := Kit.vbox(0)
	var logo := Kit.label("Tickerton", 54 if not wide else 84, Color.WHITE, "sign")
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_outline_color", Kit.PLUM)
	logo.add_theme_constant_override("outline_size", 18)
	var tag := Kit.label("Learn to read businesses. Then buy them.", 18, Kit.PLUM_DEEP, "bold", true)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(Kit.gap(44))
	col.add_child(logo)
	col.add_child(tag)
	col.add_child(Kit.spacer())
	_say = Kit.vbox(0)
	var mid := Centered.new()
	mid.max_width = 560
	mid.add_child(Kit.pad(_say, 14, 14, 14, 18))
	col.add_child(mid)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(col)
	_show_beat()


func _show_beat() -> void:
	Kit.clear(_say)
	var b: Array = BEATS[_beat]
	var c := Kit.card(Kit.CARD, 16, 12, 20)
	c[1].add_child(Kit.speech(b[0], b[1], b[2], 18))
	var row := Kit.hbox(10)
	if _beat == 0:
		row.add_child(Kit.button("Skip intro", "quiet", "", _done))
		if App.cloud.available() and not App.cloud.signed_in():
			c[1].add_child(Kit.button("I already play: sign in with Google", "plain", "", func(): Settings.open(main)))
	else:
		row.add_child(Kit.button("Back", "quiet", "", func():
			_beat -= 1
			_show_beat()))
	var next := Kit.button("Open the town" if _beat == BEATS.size() - 1 else "Next", "primary", "", func():
		if _beat == BEATS.size() - 1:
			_done()
		else:
			_beat += 1
			_show_beat())
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(next)
	c[1].add_child(row)
	_say.add_child(c[0])
	if wide:
		next.grab_focus(Kit.finger())


func _done() -> void:
	App.profile.intro = true
	App.save_game()
	main.show_screen("town")
	MarketPick.open(main)


func back() -> bool:
	if _beat > 0:
		_beat -= 1
		_show_beat()
		return true
	return false
