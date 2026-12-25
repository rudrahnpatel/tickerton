class_name Demos
## Hands-on widgets used inside lessons.

static func make(kind: String) -> Control:
	var c := Kit.card(Kit.CARD, 16, 10)
	var v: VBoxContainer = c[1]
	var pic := Pic.new()
	pic.kind = kind
	v.add_child(pic)
	var out := Kit.label("", 18, Kit.INK, "semi", true)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(out)
	var knobs: Array = {
		"slice": [["Shares you own", 0, 1000, 10, 100, "%d"]],
		"compound": [["Years", 1, 40, 1, 10, "%d"], ["Rate a year", 2, 15, 1, 8, "%d%%"]],
		"spread": [["Companies you own", 1, 20, 1, 1, "%d"]],
		"discount": [["Return you demand", 2, 20, 1, 9, "%d%%"]],
		"candle": [["Closing price", 30, 70, 1, 62, "$%d"]],
		"size": [["Share of your money at risk", 0.5, 5, 0.5, 1, "%.1f%%"], ["Buy at $50, stop at", 35, 49, 1, 45, "$%d"]],
	}[kind]
	var values := []
	for k in knobs:
		values.append(float(k[4]))
	var paint := func():
		pic.v = values
		pic.queue_redraw()
		out.text = _say(kind, values)
	for i in knobs.size():
		var k: Array = knobs[i]
		var line := Leader.make(k[0], k[5] % k[4], Kit.INK, true)
		var s := HSlider.new()
		s.min_value = k[1]
		s.max_value = k[2]
		s.step = k[3]
		s.value = k[4]
		s.custom_minimum_size.y = 38
		s.accessibility_name = k[0]
		s.value_changed.connect(func(x):
			values[i] = x
			line.set_right(k[5] % x)
			paint.call())
		v.add_child(line)
		v.add_child(s)
	paint.call()
	return c[0]


static func _say(kind: String, v: Array) -> String:
	match kind:
		"slice": return "You own %s of the bakery." % Fmt.pct(v[0] / 1000.0)
		"compound": return "$1,000 becomes %s. Without growth on growth it would be %s." % [Fmt.cash(1000.0 * pow(1.0 + v[1] / 100.0, v[0])), Fmt.cash(1000.0 * (1.0 + v[1] / 100.0 * v[0]))]
		"spread": return "One company goes bust and you lose %s of your money." % Fmt.pct(1.0 / v[0]) if v[0] > 1 else "One company goes bust and you lose everything."
		"discount":
			var t := 0.0
			for i in range(1, 11):
				t += 100.0 / pow(1.0 + v[0] / 100.0, i)
			return "It will pay $1,000 in total. To you it is worth %s today." % Fmt.cash(t)
		"candle": return "Opened at $50, closed at $%d. %s" % [v[0], "Buyers won the day: a hollow candle." if v[0] > 50 else ("Sellers won the day: a solid candle." if v[0] < 50 else "A draw.")]
		"size":
			var risk: float = 10000.0 * v[0] / 100.0
			var n := int(risk / (50.0 - v[1]))
			return "Risk %s ÷ %s a share = %d shares, costing %s." % [Fmt.cash(risk), Fmt.cash(50.0 - v[1]), n, Fmt.cash(n * 50.0)]
	return ""


class Pic extends Control:
	var kind := ""
	var v: Array = []
	func _init() -> void:
		custom_minimum_size = Vector2(0, 190)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var f := Kit.font("num")
		var mid := size / 2.0
		match kind:
			"slice":
				var r := 84.0
				draw_circle(mid + Vector2(0, 7), r, Color("b96f2e"))
				draw_circle(mid, r, Color("f6d9a8"))
				var part: float = v[0] / 1000.0
				if part >= 0.999:
					draw_circle(mid, r, Color("ff8fab"))
				elif part > 0.0:
					var pts := PackedVector2Array([mid])
					for i in 41:
						var a := -PI / 2 + TAU * part * i / 40.0
						pts.append(mid + Vector2(cos(a), sin(a)) * r)
					draw_colored_polygon(pts, Color("ff8fab"))
				for i in 10:
					var a := -PI / 2 + TAU * i / 10.0
					draw_line(mid, mid + Vector2(cos(a), sin(a)) * r, Color(Kit.INK, 0.12), 1.5)
				draw_circle(mid, 9, Kit.DOWN)
			"compound":
				var n := int(v[0])
				var w := minf(size.x / (n + 1), 40.0)
				var top := 1000.0 * pow(1.0 + v[1] / 100.0, n)
				var x0 := (size.x - w * (n + 1)) / 2.0
				for i in n + 1:
					var a := 1000.0 * pow(1.0 + v[1] / 100.0, i)
					var plain: float = 1000.0 * (1.0 + v[1] / 100.0 * i)
					var h := a / top * (size.y - 10)
					var hp := plain / top * (size.y - 10)
					draw_rect(Rect2(x0 + i * w + 1, size.y - h, maxf(w - 2, 1.5), h - hp), Kit.SUN_DEEP)
					draw_rect(Rect2(x0 + i * w + 1, size.y - hp, maxf(w - 2, 1.5), hp), Kit.PLUM_LIGHT)
				draw_rect(Rect2(0, 0, 12, 12), Kit.SUN_DEEP)
				draw_string(Kit.font("body"), Vector2(17, 11), "Growth on growth", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Kit.INK)
			"spread":
				var n := int(v[0])
				var cols := mini(n, 5)
				var rows := ceili(n / 5.0)
				var cell := minf(44.0, 180.0 / rows)
				for i in n:
					var c := Color(Companies.LIST[i % 12].color)
					var p := Vector2(mid.x - cols * cell / 2 + (i % 5) * cell, mid.y - rows * cell / 2 + (i / 5) * cell)
					draw_style_box(Kit.box(Color("8d8794") if i == 0 else c, 7), Rect2(p + Vector2(3, 3), Vector2(cell - 6, cell - 6)))
					if i == 0:
						draw_line(p + Vector2(10, 10), p + Vector2(cell - 10, cell - 10), Kit.DOWN, 4.0)
						draw_line(p + Vector2(cell - 10, 10), p + Vector2(10, cell - 10), Kit.DOWN, 4.0)
			"discount":
				var w := size.x / 10.0
				for i in 10:
					var h := 150.0 / pow(1.0 + v[0] / 100.0, i + 1)
					var r := Rect2(i * w + 3, size.y - 24 - 150, w - 6, 150)
					draw_rect(r, Color(Kit.PLUM, 0.10))
					draw_rect(Rect2(r.position.x, size.y - 24 - h, w - 6, h), Kit.PLUM_LIGHT)
					var t := str(roundi(h / 1.5))
					draw_string(f, Vector2(i * w + w / 2 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2, size.y - 28 - h), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK)
					draw_string(f, Vector2(i * w + w / 2 - 4, size.y - 7), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
			"candle":
				var y := func(p: float) -> float: return size.y - 12 - (p - 26.0) / 48.0 * (size.y - 24)
				var up: bool = v[0] >= 50
				var col := Kit.up() if up else Kit.down()
				var hi: float = maxf(50, v[0]) + 3
				var lo: float = minf(50, v[0]) - 3
				draw_line(Vector2(mid.x, y.call(hi)), Vector2(mid.x, y.call(lo)), col, 4.0)
				var a: float = y.call(maxf(50, v[0]))
				var b: float = y.call(minf(50, v[0]))
				var r := Rect2(mid.x - 26, a, 52, maxf(b - a, 3.0))
				draw_rect(r, Kit.CARD if up else col)
				draw_rect(r.grow(-1.5), col, false, 4.0)
				draw_string(f, Vector2(mid.x + 38, y.call(50) + 5), "Open $50", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.INK)
				if absf(v[0] - 50) > 3:
					draw_string(f, Vector2(mid.x - 38 - f.get_string_size("Close $%d" % v[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, y.call(v[0]) + 5), "Close $%d" % v[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.INK)
				draw_string(f, Vector2(mid.x + 10, y.call(hi) + 2), "High", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
				draw_string(f, Vector2(mid.x + 10, y.call(lo) + 8), "Low", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
			"size":
				var n := int(10000.0 * v[0] / 100.0 / (50.0 - v[1]))
				var used := minf(n * 50.0 / 10000.0, 1.0)
				var w := size.x - 20
				draw_string(Kit.font("semi"), Vector2(10, 40), "Your $10,000", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.INK)
				draw_style_box(Kit.box(Color(Kit.PLUM, 0.12), 8), Rect2(10, 50, w, 44))
				draw_style_box(Kit.box(Kit.PLUM_LIGHT, 8), Rect2(10, 50, maxf(w * used, 10), 44))
				draw_string(Kit.font("semi"), Vector2(10, 124), "The part you could lose" if n * 50.0 <= 10000.0 else "Too big: you cannot afford this many", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.INK)
				draw_style_box(Kit.box(Color(Kit.PLUM, 0.12), 8), Rect2(10, 134, w, 22))
				draw_style_box(Kit.box(Kit.DOWN, 5), Rect2(10, 134, maxf(w * v[0] / 100.0, 10), 22))
