class_name Charts
## Hand-drawn charts: price history, simple multi-line comparisons, sparklines, bars.

const C_PRICE := Color("3f2350")
const C_FAST := Color("d9731a")   ## 20-day average
const C_SLOW := Color("0f75b5")   ## 50-day average, and the town fund
const C_YOU := Color("8b45b5")


static func nice_step(span: float, lines: int) -> float:
	if span <= 0.0:
		return 1.0
	var raw := span / lines
	var mag := pow(10.0, floorf(log(raw) / log(10.0)))
	for k in [1.0, 2.0, 2.5, 5.0, 10.0]:
		if raw <= k * mag:
			return k * mag
	return 10.0 * mag


class Price extends Control:
	## Candles or a line, averages, trade markers, and a crosshair on hover or drag.
	var id := 0
	var days := 120
	var candles := true
	var averages := true
	var marks: Array = []      ## [{day, price, buy}]
	var stop := 0.0
	var goal := 0.0
	var hover := -1.0
	## Practice charts supply their own candles instead of a market id.
	var own: Array = []        ## [{o,h,l,c}]
	var warm := 0              ## candles in `own` that only feed the averages

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 260)
		clip_contents = true
		mouse_exited.connect(func():
			hover = -1.0
			queue_redraw())

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			hover = e.position.x
			queue_redraw()

	func _series() -> Dictionary:
		var out := []
		var closes := PackedFloat32Array()
		var from := 0
		if not own.is_empty():
			for k in own:
				closes.append(k.c)
			from = warm
			for i in range(warm, own.size()):
				out.append({"o": own[i].o, "h": own[i].h, "l": own[i].l, "c": own[i].c, "at": i})
			return {"bars": out, "closes": closes, "group": 1}
		var m := App.market
		if id == Market.FUND:
			closes = m.s.fund
		else:
			closes = m.s.companies[id].c
		var n := closes.size()
		from = maxi(n - days, 0)
		var group := 5 if days > 130 else 1
		from -= from % group
		var i := from
		while i < n:
			var e := mini(i + group, n)
			if id == Market.FUND:
				out.append({"o": closes[maxi(i - 1, 0)], "h": closes[e - 1], "l": closes[e - 1], "c": closes[e - 1], "at": e - 1, "first": i})
			else:
				var c: Dictionary = m.s.companies[id]
				var hi := 0.0
				var lo := INF
				for k in range(i, e):
					hi = maxf(hi, c.h[k])
					lo = minf(lo, c.l[k])
				out.append({"o": c.o[i], "h": hi, "l": lo, "c": c.c[e - 1], "at": e - 1, "first": i})
			i = e
		return {"bars": out, "closes": closes, "group": group}

	func _avg(closes: PackedFloat32Array, at: int, n: int) -> float:
		if at < n - 1:
			return -1.0
		var s := 0.0
		for i in range(at - n + 1, at + 1):
			s += closes[i]
		return s / n

	func _draw() -> void:
		var d := _series()
		var bars: Array = d.bars
		if bars.is_empty():
			return
		var f := Kit.font("num")
		var right := 52.0
		var bottom := 24.0
		var plot := Rect2(4, 22, size.x - right - 8, size.y - bottom - 26)
		var lo := INF
		var hi := -INF
		for b in bars:
			lo = minf(lo, b.l if candles else b.c)
			hi = maxf(hi, b.h if candles else b.c)
		if stop > 0.0:
			lo = minf(lo, stop)
		if goal > 0.0:
			hi = maxf(hi, goal)
		var margin := maxf((hi - lo) * 0.06, hi * 0.004)
		lo = maxf(lo - margin, 0.0)
		hi += margin
		var y := func(v: float) -> float: return plot.end.y - (v - lo) / (hi - lo) * plot.size.y
		var slots := maxi(bars.size(), 24) if own.is_empty() else maxi(bars.size(), 40)
		var step := plot.size.x / slots
		var x := func(i: int) -> float: return plot.position.x + (i + 0.5) * step

		var grid := Charts.nice_step(hi - lo, 4)
		var v := ceilf(lo / grid) * grid
		while v < hi:
			var gy: float = y.call(v)
			draw_line(Vector2(plot.position.x, gy), Vector2(plot.end.x, gy), Color(Kit.INK, 0.09), 1.0)
			draw_string(f, Vector2(plot.end.x + 6, gy + 4.5), Fmt.axis(v, grid), HORIZONTAL_ALIGNMENT_LEFT, right, 13, Kit.INK_SOFT)
			v += grid
		if own.is_empty():
			_dates(bars, plot, x, f)
		if candles:
			var bw := clampf(step * 0.62, 1.4, 13.0)
			for i in bars.size():
				var b: Dictionary = bars[i]
				var up: bool = b.c >= b.o
				var col := Kit.up() if up else Kit.down()
				var cx: float = x.call(i)
				draw_line(Vector2(cx, y.call(b.h)), Vector2(cx, y.call(b.l)), col, 1.3)
				var y1: float = y.call(maxf(b.o, b.c))
				var y2: float = y.call(minf(b.o, b.c))
				var r := Rect2(cx - bw / 2, y1, bw, maxf(y2 - y1, 1.4))
				if up and bw > 4.0 and r.size.y > 3.0:
					draw_rect(r, Kit.CARD)
					draw_rect(r.grow(-0.7), col, false, 1.4)
				else:
					draw_rect(r, col)
		else:
			var pts := PackedVector2Array()
			for i in bars.size():
				pts.append(Vector2(x.call(i), y.call(bars[i].c)))
			if pts.size() > 1:
				draw_polyline(pts, Charts.C_PRICE, 2.2, true)
		if averages:
			for a in [[20, Charts.C_FAST], [50, Charts.C_SLOW]]:
				var pts := PackedVector2Array()
				for i in bars.size():
					var av := _avg(d.closes, bars[i].at, a[0])
					if av > 0.0:
						pts.append(Vector2(x.call(i), clampf(y.call(av), plot.position.y, plot.end.y)))
				if pts.size() > 1:
					draw_polyline(pts, a[1], 2.0, true)
		for line in [[stop, "Stop", Kit.down()], [goal, "Goal", Kit.up()]]:
			if line[0] > 0.0:
				var ly: float = y.call(line[0])
				draw_dashed_line(Vector2(plot.position.x, ly), Vector2(plot.end.x, ly), line[2], 1.6, 6.0)
				var lw := Kit.font("semi").get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_style_box(Kit.box(Kit.CARD, 4), Rect2(plot.position.x, ly - 18, lw + 8, 16))
				draw_string(Kit.font("semi"), Vector2(plot.position.x + 4, ly - 5), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, line[2])
		for mk in marks:
			var at: int = App.market.index_at(id, mk.day) if own.is_empty() else mk.day
			for i in bars.size():
				if bars[i].at >= at and bars[i].get("first", bars[i].at) <= at:
					_flag(Vector2(x.call(i), y.call(mk.price)), mk.buy)
		_last(bars[-1].c, y, plot, f)
		if hover >= 0.0:
			_cross(bars, d, clampi(int((hover - plot.position.x) / step), 0, bars.size() - 1), x, y, plot, f)

	func _dates(bars: Array, plot: Rect2, x: Callable, f: Font) -> void:
		var last_x := -100.0
		if App.market is LiveMarket:
			var dates: PackedInt32Array = App.market.bars(id).dates
			for i in range(1, bars.size()):
				var name: String = LiveMarket.date_name(dates[bars[i].at]).get_slice(" ", 1)
				if name != LiveMarket.date_name(dates[bars[i - 1].at]).get_slice(" ", 1):
					var cx: float = x.call(i)
					draw_line(Vector2(cx, plot.position.y), Vector2(cx, plot.end.y), Color(Kit.INK, 0.07), 1.0)
					if cx - last_x > 40.0 and cx < plot.end.x - 24.0:
						draw_string(f, Vector2(cx + 3, plot.end.y + 17), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
						last_x = cx
			return
		for i in bars.size():
			var first: int = bars[i].get("first", bars[i].at)
			for k in range(first, bars[i].at + 1):
				if k % Biz.DAYS_Q == 0:
					var cx: float = x.call(i)
					draw_line(Vector2(cx, plot.position.y), Vector2(cx, plot.end.y), Color(Kit.INK, 0.07), 1.0)
					var name := App.market.quarter_name(k / Biz.DAYS_Q - 4 + 1)
					if cx - last_x > 66.0 and cx < plot.end.x - 40.0:
						draw_string(f, Vector2(cx + 3, plot.end.y + 17), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
						last_x = cx

	func _flag(p: Vector2, buy: bool) -> void:
		var s := 6.5
		var pts := PackedVector2Array([p + Vector2(0, 3), p + Vector2(-s, 3 + s * 1.6), p + Vector2(s, 3 + s * 1.6)]) if buy else PackedVector2Array([p + Vector2(0, -3), p + Vector2(-s, -3 - s * 1.6), p + Vector2(s, -3 - s * 1.6)])
		draw_colored_polygon(pts, Kit.PLUM if buy else Kit.SUN_DEEP)
		pts.append(pts[0])
		draw_polyline(pts, Kit.CARD, 1.6, true)

	func _last(v: float, y: Callable, plot: Rect2, f: Font) -> void:
		var ly: float = y.call(v)
		draw_dashed_line(Vector2(plot.position.x, ly), Vector2(plot.end.x, ly), Color(Kit.INK, 0.35), 1.0, 3.0)
		var t := Fmt.price(v) if v < 1000.0 else Fmt.cash(v)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 9.0
		draw_style_box(Kit.box(Kit.PLUM, 5), Rect2(size.x - w, ly - 10, w, 20))
		draw_string(f, Vector2(size.x - w + 4.5, ly + 4.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

	func _cross(bars: Array, d: Dictionary, i: int, x: Callable, y: Callable, plot: Rect2, f: Font) -> void:
		var b: Dictionary = bars[i]
		var cx: float = x.call(i)
		draw_line(Vector2(cx, plot.position.y), Vector2(cx, plot.end.y), Color(Kit.INK, 0.5), 1.0)
		draw_circle(Vector2(cx, y.call(b.c)), 4.0, Kit.CARD)
		draw_circle(Vector2(cx, y.call(b.c)), 2.8, Kit.PLUM)
		var t := "Close %s" % Fmt.price(b.c)
		if candles and id != Market.FUND:
			t = "Open %s   High %s   Low %s   Close %s" % [Fmt.price(b.o), Fmt.price(b.h), Fmt.price(b.l), Fmt.price(b.c)]
			if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > size.x - 16:
				t = "O %.2f  H %.2f  L %.2f  C %.2f" % [b.o, b.h, b.l, b.c]
		if own.is_empty():
			var ago: int = d.closes.size() - 1 - b.at
			if App.market is LiveMarket:
				t = LiveMarket.date_name(App.market.bars(id).dates[b.at]) + "   " + t
			else: t = ("Today" if ago == 0 else ("%d weeks ago" % (ago / 5) if ago >= 10 else "%d days ago" % ago)) + "   " + t
		var w := minf(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0, size.x)
		var bx := clampf(cx - w / 2, 0.0, size.x - w)
		draw_style_box(Kit.box(Kit.PLUM_DEEP, 6), Rect2(bx, 0, w, 20))
		draw_string(f, Vector2(bx + 7, 14.5), t, HORIZONTAL_ALIGNMENT_LEFT, w - 10, 13, Color.WHITE)


class Lines extends Control:
	## Lines that share one axis, named at their ends. series: [{name, color, values}]
	var series: Array = []
	var fmt: Callable = func(v): return Fmt.cash(v)
	var baseline := NAN
	var hover := -1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 190)
		mouse_exited.connect(func():
			hover = -1.0
			queue_redraw())

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			hover = e.position.x
			queue_redraw()

	func _draw() -> void:
		var f := Kit.font("num")
		var lo := INF
		var hi := -INF
		var n := 0
		for s in series:
			n = maxi(n, s.values.size())
			for v in s.values:
				lo = minf(lo, v)
				hi = maxf(hi, v)
		if n == 0:
			return
		if not is_nan(baseline):
			lo = minf(lo, baseline)
			hi = maxf(hi, baseline)
		var m := maxf((hi - lo) * 0.08, absf(hi) * 0.004)
		lo -= m
		hi += m
		var plot := Rect2(2, 24, size.x - 62, size.y - 32)
		var y := func(v: float) -> float: return plot.end.y - (v - lo) / (hi - lo) * plot.size.y
		var grid := Charts.nice_step(hi - lo, 3)
		var g := ceilf(lo / grid) * grid
		while g < hi:
			draw_line(Vector2(plot.position.x, y.call(g)), Vector2(plot.end.x, y.call(g)), Color(Kit.INK, 0.09), 1.0)
			draw_string(f, Vector2(plot.end.x + 6, y.call(g) + 4.5), fmt.call(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
			g += grid
		if not is_nan(baseline):
			draw_dashed_line(Vector2(plot.position.x, y.call(baseline)), Vector2(plot.end.x, y.call(baseline)), Color(Kit.INK, 0.4), 1.2, 4.0)
		var lx := plot.position.x
		for s in series:
			var c: int = s.values.size()
			var pts := PackedVector2Array()
			var skip := maxi(1, c / 260)
			var i := 0
			while i < c:
				pts.append(Vector2(plot.position.x + plot.size.x * i / maxf(n - 1, 1), y.call(s.values[i])))
				i += skip
			if c > 0 and (c - 1) % skip != 0:
				pts.append(Vector2(plot.position.x + plot.size.x * (c - 1) / maxf(n - 1, 1), y.call(s.values[c - 1])))
			if pts.size() > 1:
				draw_polyline(pts, s.color, 2.2, true)
			elif pts.size() == 1:
				draw_circle(pts[0], 3.0, s.color)
			var k := clampi(roundi((hover - plot.position.x) / plot.size.x * (n - 1)), 0, c - 1) if hover >= 0.0 else c - 1
			if hover >= 0.0:
				var hp := Vector2(plot.position.x + plot.size.x * k / maxf(n - 1, 1), y.call(s.values[k]))
				draw_line(Vector2(hp.x, plot.position.y), Vector2(hp.x, plot.end.y), Color(Kit.INK, 0.4), 1.0)
				draw_circle(hp, 5.0, Kit.CARD)
				draw_circle(hp, 3.6, s.color)
			# legend doubles as the read-out
			var t := "%s %s" % [s.name, fmt.call(s.values[k])]
			draw_line(Vector2(lx, 9), Vector2(lx + 14, 9), s.color, 3.0)
			draw_string(f, Vector2(lx + 19, 14), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Kit.INK)
			lx += f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 36


class Spark extends Control:
	var values := PackedFloat32Array()
	var color := Kit.PLUM
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(56, 26)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		if values.size() < 2:
			return
		var lo := values[0]
		var hi := values[0]
		for v in values:
			lo = minf(lo, v)
			hi = maxf(hi, v)
		var pts := PackedVector2Array()
		for i in values.size():
			pts.append(Vector2(size.x * i / (values.size() - 1), size.y - 3 - (values[i] - lo) / maxf(hi - lo, 0.0001) * (size.y - 6)))
		draw_polyline(pts, color, 1.8, true)


class Bars extends Control:
	## Small column chart with a zero line, for one figure over several years.
	var values: Array = []
	var names: Array = []
	var fmt: Callable = func(v): return Fmt.money_m(v)
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 118)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
	func _draw() -> void:
		var f := Kit.font("num")
		var hi := 0.0
		var lo := 0.0
		for v in values:
			hi = maxf(hi, v)
			lo = minf(lo, v)
		if hi == lo:
			hi = 1.0
		var top := 20.0
		var bot := size.y - 22.0 - (16.0 if lo < 0.0 else 0.0)
		var zero := top + (bot - top) * hi / (hi - lo)
		var w := size.x / values.size()
		var bw := minf(w * 0.56, 46.0)
		for i in values.size():
			var v: float = values[i]
			var cx := (i + 0.5) * w
			var h: float = absf(v) / (hi - lo) * (bot - top)
			var b := Kit.box(Kit.PLUM_LIGHT if v >= 0.0 else Kit.down(), 0)
			if v >= 0.0:
				b.corner_radius_top_left = 4
				b.corner_radius_top_right = 4
			else:
				b.corner_radius_bottom_left = 4
				b.corner_radius_bottom_right = 4
			draw_style_box(b, Rect2(cx - bw / 2, zero - h if v >= 0.0 else zero, bw, maxf(h, 1.0)))
			var t: String = fmt.call(v)
			var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(f, Vector2(cx - tw / 2, (zero - h - 5) if v >= 0.0 else (zero + h + 13)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK)
			var nw := f.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(f, Vector2(cx - nw / 2, size.y - 4), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.INK_SOFT)
		draw_line(Vector2(0, zero), Vector2(size.x, zero), Color(Kit.INK, 0.35), 1.0)
