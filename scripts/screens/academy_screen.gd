class_name AcademyScreen
extends Screen

func build() -> void:
	var col := page(760)
	var done: int = App.profile.lessons.size()
	var top := Kit.hbox(12)
	top.add_child(Kit.face("bull", "happy", 72))
	top.add_child(Kit.face("bear", "happy", 72))
	var v := Kit.vbox(2)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Kit.sign_text("Academy", 26))
	v.add_child(Kit.label("%d of %d lessons done, about three minutes each." % [done, Lessons.ALL.size()], 16, Kit.INK, "body", true))
	top.add_child(v)
	col.add_child(top)
	var p := App.rank_progress()
	var r := Kit.card(Kit.PLUM, 14, 8)
	var line := Kit.hbox(8)
	line.add_child(Kit.icon("star", 22, Kit.SUN))
	line.add_child(Kit.label(App.rank(), 18, Color.WHITE, "bold", true))
	line.add_child(Kit.label("%d XP" % App.profile.xp if p[1] == 0 else "%d / %d XP" % [p[0], p[1]], 15, Color("d9c7e6"), "num"))
	r[1].add_child(line)
	r[1].add_child(Progress.make(p[0] / float(maxi(p[1], 1)), Kit.SUN, Color(1, 1, 1, 0.16)))
	col.add_child(r[0])

	var next := next_lesson()
	for ch in Lessons.CHAPTERS:
		col.add_child(Kit.gap(2))
		col.add_child(Kit.sign_text(ch.name, 20))
		var grid := GridContainer.new()
		grid.columns = 2 if wide else 1
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 10)
		grid.mouse_filter = Control.MOUSE_FILTER_PASS
		for id in ch.lessons:
			grid.add_child(_card(id, Color(ch.color), id == next))
		col.add_child(grid)
	col.add_child(Kit.gap(4))
	col.add_child(Kit.button("Open the glossary", "plain", "book-open", func(): main.show_screen("words")))


static func next_lesson() -> String:
	for ch in Lessons.CHAPTERS:
		for id in ch.lessons:
			if not App.profile.lessons.has(id):
				return id
	return ""


func _card(id: String, color: Color, is_next: bool) -> Control:
	var stars: int = App.profile.lessons.get(id, 0)
	var t := Kit.tap_card(func(): main.show_screen("lesson", {"id": id}), Kit.BUTTER if is_next else Kit.CARD, 12)
	var row := Kit.hbox(12)
	var dot := PanelContainer.new()
	dot.add_theme_stylebox_override("panel", Kit.box(color if stars > 0 or is_next else color.lerp(Color.WHITE, 0.6), 12, 9))
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dot.add_child(Kit.icon("check" if stars > 0 else "play", 22, Kit.PLUM_DEEP))
	row.add_child(dot)
	var v := Kit.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Kit.label(Lessons.ALL[id].name, 17, Kit.INK, "bold", true))
	if is_next:
		v.add_child(Kit.label("Up next", 14, Kit.INK, "semi"))
	row.add_child(v)
	if stars > 0:
		for i in 3:
			row.add_child(Kit.icon("star", 18, Kit.SUN_DEEP if i < stars else Kit.LINE))
	t[1].add_child(row)
	return t[0]


class Progress extends Control:
	var part := 0.0
	var fg := Kit.SUN
	var bg := Kit.LINE
	static func make(p: float, f: Color, b: Color, h: float = 10.0) -> Progress:
		var x := Progress.new()
		x.part = clampf(p, 0.0, 1.0)
		x.fg = f
		x.bg = b
		x.custom_minimum_size = Vector2(0, h)
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return x
	func _draw() -> void:
		draw_style_box(Kit.box(bg, int(size.y / 2)), Rect2(Vector2.ZERO, size))
		if part > 0.0:
			draw_style_box(Kit.box(fg, int(size.y / 2)), Rect2(0, 0, maxf(size.x * part, size.y), size.y))
