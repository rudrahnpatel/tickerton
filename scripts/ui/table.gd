class_name Table
## Small statement table. With `on_tap` every row becomes a button.

static func make(cols: Array, rows: Array, on_tap: Callable = Callable()) -> Control:
	var c := Kit.card(Kit.CARD, 6, 2)
	c[1].add_child(_line([""] + cols, true))
	for i in rows.size():
		var line := _line(rows[i], false)
		if on_tap.is_valid():
			var made := Kit.row_button(line, 48)
			var b: Button = made[1]
			b.accessibility_name = ", ".join(rows[i])
			paint(b, Color(Kit.PLUM, 0.05))
			b.pressed.connect(func(): on_tap.call(i, b))
			c[1].add_child(made[0])
		else:
			line.custom_minimum_size.y = 34
			c[1].add_child(line)
	return c[0]


static func paint(b: Button, color: Color) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, Kit.box(color if st == "normal" or Kit.finger() else color.lerp(Kit.PLUM, 0.1), 9))
	var ring := Kit.box(Color.TRANSPARENT, 10)
	ring.draw_center = false
	ring.border_color = Kit.SKY_DEEP
	ring.set_border_width_all(3)
	b.add_theme_stylebox_override("focus", ring)


static func _line(cells: Array, head: bool) -> MarginContainer:
	var row := Kit.hbox(4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in cells.size():
		var l := Kit.label(str(cells[i]), 14 if head else 16, Kit.INK_SOFT if head else Kit.INK, "semi" if i == 0 else "num")
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if i == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 90
		else:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size.x = 70 if cells.size() > 3 else 86
		row.add_child(l)
	var m := Kit.pad(row, 9, 5, 9, 5)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m
