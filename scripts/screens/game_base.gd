class_name GameBase
extends Screen
## Shared frame for the practice games: header with lives and score, body, footer.

var score := 0
var lives := 3
var title := ""
var _head: HBoxContainer
var body: VBoxContainer
var foot: VBoxContainer
var scroller: ScrollContainer
var rng := RandomNumberGenerator.new()


func frame(name: String, max_width: float = 720.0) -> void:
	title = name
	var bg := ColorRect.new()
	bg.color = Kit.PAPER
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(bg)
	var col := Kit.vbox(0)
	_head = Kit.hbox(8)
	col.add_child(Kit.pad(_head, 10, 10, 16, 6))
	body = Kit.vbox(12)
	var c := Centered.new()
	c.max_width = max_width
	c.add_child(Kit.pad(body, 14, 6, 14, 16))
	scroller = Kit.scroll(c)
	col.add_child(scroller)
	foot = Kit.vbox(0)
	col.add_child(foot)
	fill(col)
	paint_head()


func paint_head(show_lives: bool = true, text: String = "") -> void:
	Kit.clear(_head)
	_head.add_child(Kit.icon_button("caret-left", "quiet", "Back to Practice", func(): main.show_screen("practice")))
	var t := Kit.sign_text(title, 19)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(t)
	if show_lives:
		for i in 3:
			_head.add_child(Kit.icon("heart", 22, Kit.down() if i < lives else Kit.LINE))
	_head.add_child(Kit.chip(text if text != "" else str(score), Kit.SUN, Kit.PLUM_DEEP, "star"))


func put_foot(parts: Array, bg: Color = Color.TRANSPARENT, max_width: float = 720.0) -> void:
	Kit.clear(foot)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(bg, 0))
	var v := Kit.vbox(10)
	for x in parts:
		v.add_child(x)
	var c := Centered.new()
	c.max_width = max_width
	c.add_child(Kit.pad(v, 14, 10, 14, 14))
	p.add_child(c)
	foot.add_child(p)


func verdict(ok: bool, text: String) -> Control:
	var row := Kit.hbox(9)
	var i := Kit.icon("check-circle" if ok else "x-circle", 26, Kit.up() if ok else Kit.down())
	i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(i)
	row.add_child(Kit.label(text, 17, Kit.INK, "semi", true))
	return row


func wide_button(text: String, act: Callable, kind: String = "primary") -> Button:
	var b := Kit.button(text, kind, "", act)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func game_over(game: String, text: String, tip: String, shown: String = "") -> void:
	Kit.clear(body)
	var record := App.best(game, score)
	var xp := mini(score * 2, 40) if game != "runner" and game != "guess" else (20 if score > 0 else 5)
	App.add_xp(xp)
	Sfx.play("win" if record else "right")
	body.add_child(Kit.gap(20))
	var f := Kit.face("bull" if record else "bear", "happy" if record else "calm", 150)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(f)
	var s := Kit.label(shown if shown != "" else str(score), 56, Kit.INK, "sign")
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(s)
	var l := Kit.label(text + (" New best!" if record else " Your best is %s." % (Fmt.cash(App.profile.best.get(game, 0)) if game == "runner" else str(App.profile.best.get(game, 0)))), 18, Kit.INK, "bold", true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(l)
	var t := Kit.card(Kit.BUTTER, 14)
	t[1].add_child(Kit.bullet("lightbulb", Kit.SUN_DEEP, tip))
	body.add_child(t[0])
	put_foot([wide_button("Play again", func(): main.show_screen(main.screen_name)), wide_button("Back to Practice", func(): main.show_screen("practice"), "plain")])
