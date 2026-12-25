class_name Art
## All illustration is SVG text built here and rasterised at the size it is needed.
## Light comes from the left, so right-hand planes are darker.

const LIT := "#ffe9a3"
const DARK := "#4a3a5e"
const W := 200
const H := 360
const GROUND := 360

static var _cache := {}


static func texture(svg: String, scale: float) -> ImageTexture:
	var key := hash([svg, snappedf(scale, 0.05)])
	if _cache.has(key):
		return _cache[key]
	var img := Image.new()
	img.load_svg_from_string(svg, scale)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	if _cache.size() > 240:
		_cache.clear()
	_cache[key] = t
	return t


static func forget() -> void:
	_cache.clear()


# --- small SVG helpers ---

static func _r(x: float, y: float, w: float, h: float, fill: String, rx: float = 0.0, extra: String = "") -> String:
	return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" fill="%s" %s/>' % [x, y, w, h, rx, fill, extra]


static func _c(x: float, y: float, r: float, fill: String, extra: String = "") -> String:
	return '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" %s/>' % [x, y, r, fill, extra]


static func _p(d: String, fill: String, stroke: String = "none", sw: float = 0.0, extra: String = "") -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round" %s/>' % [d, fill, stroke, sw, extra]


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


static func _svg(w: float, h: float, body: String) -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [w, h, w, h, body]


# --- buildings ---

## look: {floors 1..4, lit 0..1, scaffold, shabby, closed, crane}
static func building(shape: String, color: Color, look: Dictionary) -> String:
	var floors: int = look.get("floors", 2)
	var lit: float = look.get("lit", 0.7)
	var closed: bool = look.get("closed", false)
	if closed:
		color = color.lerp(Color("8d8794"), 0.75)
		lit = 0.0
	elif look.get("shabby", false):
		color = color.lerp(Color("9a8f99"), 0.38)
	var body := _hex(color)
	var shade := _hex(color.darkened(0.16))
	var trim := _hex(color.lightened(0.55))
	var deep := _hex(color.darkened(0.42))
	var x := 24.0
	var w := 152.0
	var shop_y := GROUND - 104.0
	var top := shop_y - floors * 44.0
	var s := ""
	# cast shadow on the pavement
	s += '<ellipse cx="108" cy="%d" rx="92" ry="7" fill="#2f1b3c" opacity="0.16"/>' % (GROUND - 4)
	s += _roof(shape, top, color, closed)
	# body, shade plane and light edge
	s += _r(x, top, w, GROUND - top - 4, body, 3)
	s += _r(x + w - 26, top, 26, GROUND - top - 4, shade, 2)
	s += _r(x, top, 5, GROUND - top - 4, trim, 2, 'opacity="0.55"')
	# upper windows
	var n := 0
	var total := floors * 3
	for f in floors:
		var y := shop_y - (f + 1) * 44.0 + 9
		if f > 0:
			s += _r(x, y + 35, w, 3, shade, 0, 'opacity="0.7"')
		for k in 3:
			var wx := x + 15 + k * 43.0
			var on := (n * 7 % total) < roundi(lit * total)
			s += _window(shape, wx, y, LIT if on else DARK, trim)
			if look.get("shabby", false) and not on and (n % 2 == 0):
				s += _p("M%.1f %.1fL%.1f %.1fM%.1f %.1fL%.1f %.1f" % [wx - 3, y + 4, wx + 31, y + 22, wx - 2, y + 23, wx + 30, y + 6], "none", "#b08968", 5)
			n += 1
	s += _r(x - 5, shop_y - 6, w + 10, 9, trim, 2)
	s += _r(x + w - 26, shop_y - 6, 31, 9, shade, 2, 'opacity="0.35"')
	s += _shopfront(shape, x, shop_y, w, color, trim, deep, lit > 0.0)
	if look.get("scaffold", false) and not closed:
		s += _scaffold(x, top, w, shop_y)
	if look.get("crane", false) and not closed:
		s += _crane(top)
	if closed:
		for i in 3:
			s += _r(x + 48, shop_y + 34 + i * 22, 64, 10, "#b08968", 1, 'transform="rotate(%d %.1f %.1f)"' % [[-6, 4, -3][i], x + 80, shop_y + 40 + i * 22])
	return _svg(W, H, s)


static func _window(shape: String, x: float, y: float, glass: String, trim: String) -> String:
	match shape:
		"harbor":
			return _c(x + 14, y + 13, 14, trim) + _c(x + 14, y + 13, 10, glass)
		"water", "bank", "hall":
			return _p("M%.1f %.1fv-14a13 13 0 0 1 26 0v14z" % [x + 1, y + 28], trim) + _p("M%.1f %.1fv-11a10 10 0 0 1 20 0v11z" % [x + 4, y + 26], glass)
		"tech":
			return _r(x - 4, y, 36, 26, glass, 1) + _p("M%.1f %.1fl12 0l-14 26l-10 0z" % [x + 10, y], "#ffffff", "none", 0, 'opacity="0.18"')
		"shop":
			return _r(x - 2, y, 32, 27, trim, 2) + _r(x + 1, y + 3, 26, 21, glass, 1) + _c(x + 14, y + 27, 3, "#6b4a3a")
		"factory":
			var g := _r(x - 2, y + 1, 32, 24, glass, 0)
			for i in 3:
				g += _r(x + 5 + i * 8, y + 1, 1.5, 24, trim)
			return g + _r(x - 2, y + 12, 32, 1.5, trim)
		_:
			return _r(x - 1, y - 1, 30, 29, trim, 2) + _r(x + 2, y + 2, 24, 23, glass, 1) + _r(x + 13, y + 2, 2, 23, trim) + _r(x - 3, y + 26, 34, 4, trim, 1)


static func _shopfront(shape: String, x: float, y: float, w: float, color: Color, trim: String, deep: String, open: bool) -> String:
	var s := ""
	var base := GROUND - 4.0
	var glass := "#fff3c9" if open else DARK
	match shape:
		"garage":
			s += _r(x + 14, y + 40, 84, base - y - 40, "#dfe7ea", 2)
			for i in 5:
				s += _r(x + 14, y + 48 + i * 11, 84, 2, "#a9b8be")
			s += _r(x + 108, y + 44, 30, base - y - 44, deep, 2) + _r(x + 112, y + 49, 22, 20, glass, 1)
		"factory":
			s += _r(x + 20, y + 36, 74, base - y - 36, deep, 2) + _r(x + 28, y + 44, 58, base - y - 44, "#ff9f43" if open else DARK, 0)
			s += _r(x + 28, y + 74, 58, 8, "#c9ccd8") + _r(x + 28, y + 70, 58, 4, "#8a8fa3") + _r(x + 28, y + 82, 58, 4, "#8a8fa3")
			s += _r(x + 106, y + 46, 30, base - y - 46, deep, 2)
		"harbor":
			var cols := ["#e76f51", "#2a9d8f", "#e9c46a", "#f4a261"]
			for i in 4:
				s += _r(x + 10 + (i % 2) * 42, base - 26 - (i / 2) * 25, 40, 24, cols[i], 1)
				for k in 4:
					s += _r(x + 16 + (i % 2) * 42 + k * 9, base - 23 - (i / 2) * 25, 2, 18, "#2f1b3c", 0, 'opacity="0.22"')
			s += _r(x + 102, y + 42, 34, base - y - 42, deep, 3) + _c(x + 119, y + 60, 8, glass)
		"cinema":
			s += _r(x + 6, y + 38, w - 12, base - y - 38, deep, 0)
			s += _r(x + 14, y + 46, 28, 42, "#ffe9a3", 1) + _r(x + 18, y + 50, 20, 34, "#c0392f") + _r(x + w - 42, y + 46, 28, 42, "#ffe9a3", 1) + _r(x + w - 38, y + 50, 20, 34, "#2f6f8f")
			s += _r(x + 52, y + 48, 22, base - y - 48, glass, 1) + _r(x + 78, y + 48, 22, base - y - 48, glass, 1)
		"tech":
			s += _r(x + 8, y + 38, w - 16, base - y - 38, "#cfe6ff" if open else DARK, 2)
			for i in 4:
				s += _r(x + 38 + i * 28, y + 38, 2, base - y - 38, deep)
			s += _p("M%.1f %.1fl24 0l-40 %.1fl-16 0z" % [x + 30, y + 38, base - y - 38], "#ffffff", "none", 0, 'opacity="0.4"')
		"bank", "hall":
			s += _r(x + 6, y + 40, w - 12, base - y - 40, deep)
			s += _r(x + 60, y + 50, 32, base - y - 50, glass, 1)
			for i in 4:
				var cx := x + 12 + i * 34 + (14 if i > 1 else 0)
				s += _r(cx, y + 40, 13, base - y - 40, trim) + _r(cx + 9, y + 40, 4, base - y - 40, "#2f1b3c", 0, 'opacity="0.12"') + _r(cx - 3, y + 38, 19, 5, trim) + _r(cx - 3, base - 6, 19, 6, trim)
			s += _r(x - 6, base - 3, w + 12, 7, trim, 1)
		_:
			s += _r(x + 12, y + 42, 78, base - y - 58, trim, 2) + _r(x + 16, y + 46, 70, base - y - 66, glass, 1)
			s += _r(x + 104, y + 42, 34, base - y - 42, deep, 2) + _r(x + 109, y + 48, 24, 26, glass, 1) + _c(x + 112, y + 82, 2.5, trim)
			s += _goods(shape, x + 16, base - 20)
	# awning over most shops
	if shape in ["bakery", "cafe", "shop", "pharmacy", "arcade", "solar"]:
		var stripe := {"bakery": "#fff4e2", "cafe": "#f3dfc1", "shop": "#fff7d6", "pharmacy": "#eafff9", "arcade": "#ffe3f1", "solar": "#fff0dc"}
		var a := _hex(color.darkened(0.28))
		for i in 8:
			var ax := x + 4 + i * 18.0
			s += _p("M%.1f %.1fh18v13a9 9 0 0 1 -18 0z" % [ax, y + 24], a if i % 2 == 0 else stripe[shape])
		s += _r(x + 4, y + 36, 144, 3, "#2f1b3c", 0, 'opacity="0.12"')
	elif shape == "cinema":
		s += _r(x - 8, y + 24, w + 16, 16, "#fff3c9", 3) + _r(x - 8, y + 36, w + 16, 4, "#d99a2b", 2)
		for i in 12:
			s += _c(x - 1 + i * 14, y + 38, 2.6, "#ffd23f" if i % 2 == 0 else "#ffffff")
	# sign board (the name is a label placed on top of this)
	s += _r(x + 2, y + 1, w - 4, 25, "#2d1639", 4) + _r(x + 2, y + 1, w - 4, 3, "#ffffff", 2, 'opacity="0.18"')
	return s


static func _goods(shape: String, x: float, y: float) -> String:
	var s := ""
	match shape:
		"bakery":
			for i in 3:
				s += '<ellipse cx="%.1f" cy="%.1f" rx="10" ry="6" fill="#d98e44"/>' % [x + 13 + i * 22, y - 5] + _p("M%.1f %.1fl4 5m2 -5l4 5" % [x + 8 + i * 22, y - 9], "none", "#a7632a", 1.5)
		"pharmacy":
			for i in 5:
				s += _r(x + 6 + i * 13, y - 14, 8, 14, ["#ff7b7b", "#ffffff", "#3bb7a6", "#ffd23f", "#7f8cf0"][i], 2) + _r(x + 7 + i * 13, y - 17, 6, 4, "#2d1639", 1)
		"arcade":
			for i in 3:
				s += _r(x + 6 + i * 22, y - 26, 16, 26, "#3f2350", 2) + _r(x + 8 + i * 22, y - 23, 12, 10, ["#7bffb0", "#8ed1e8", "#ffd23f"][i], 1)
		"cafe":
			for i in 3:
				s += _p("M%.1f %.1fh13v5a5 5 0 0 1 -13 0z" % [x + 8 + i * 21, y - 9], "#ffffff") + _r(x + 7 + i * 21, y - 2, 15, 2, "#d9c4ad", 1)
		"shop":
			for i in 4:
				s += _p("M%.1f %.1fh7v13l5 5a4 4 0 0 1 -5 6l-7 -7z" % [x + 5 + i * 17, y - 26], ["#e76f51", "#2a9d8f", "#7f8cf0", "#d85a9e"][i])
		"solar":
			for i in 2:
				s += _r(x + 6 + i * 32, y - 20, 26, 17, "#2b4c7e", 1) + _r(x + 18 + i * 32, y - 20, 1.5, 17, "#8ed1e8") + _r(x + 6 + i * 32, y - 12, 26, 1.5, "#8ed1e8")
		"water":
			for i in 3:
				s += _p("M%.1f %.1fc8 10 8 18 0 18c-8 0 -8 -8 0 -18z" % [x + 14 + i * 21, y - 24], "#4f9bd9")
	return s


static func _roof(shape: String, top: float, color: Color, closed: bool) -> String:
	var deep := _hex(color.darkened(0.42))
	var mid := _hex(color.darkened(0.25))
	var t := top
	var s := ""
	match shape:
		"bakery":
			s += _r(40, t - 9, 120, 10, mid, 2) + _r(66, t - 18, 8, 12, deep) + _r(126, t - 18, 8, 12, deep)
			s += _p("M44 %.1fc-10 -34 22 -48 56 -48s66 14 56 48q-56 10 -112 0z" % (t - 17), "#d98e44")
			s += _p("M128 %.1fc26 6 34 20 28 40q-14 3 -26 4c8 -16 8 -30 -2 -44z" % (t - 60), "#b96f2e")
			s += _p("M70 %.1fq10 12 6 30M96 %.1fq10 14 6 32M122 %.1fq9 12 5 28" % [t - 58, t - 63, t - 59], "none", "#f6cf95", 6)
		"garage":
			s += _r(30, t - 7, 140, 8, mid, 2)
			s += _c(72, t - 14, 12, "#2d1639") + _c(130, t - 14, 12, "#2d1639") + _c(72, t - 14, 5, "#dfe7ea") + _c(130, t - 14, 5, "#dfe7ea")
			s += _p("M56 %.1fc0 -38 26 -46 46 -46s46 10 46 46z" % (t - 18), "#5aa02c" if not closed else "#8d8794") + _p("M102 %.1fc24 0 46 10 46 46h-22c2 -20 -6 -38 -24 -46z" % (t - 64), "#3f7a1d", "none", 0, 'opacity="0.6"')
			s += _p("M102 %.1fv46" % (t - 64), "none", "#2d1639", 2.5) + _c(82, t - 40, 5, "#2d1639") + _c(122, t - 40, 5, "#2d1639") + _c(88, t - 27, 3.5, "#2d1639")
			s += _p("M56 %.1fq-12 -6 -14 -20M60 %.1fq-6 -12 -2 -24" % [t - 34, t - 42], "none", "#2d1639", 3) + _c(42, t - 55, 3.5, "#ffd23f") + _c(58, t - 67, 3.5, "#ffd23f")
		"pharmacy":
			s += _r(30, t - 7, 140, 8, mid, 2) + _r(97, t - 20, 6, 16, deep)
			s += _c(100, t - 44, 29, "#ffffff") + _p("M100 %.1fa29 29 0 0 1 0 58z" % (t - 73), "#d7efe9")
			s += _r(92, t - 64, 16, 40, "#19a37a", 2) + _r(80, t - 52, 40, 16, "#19a37a", 2)
		"water":
			s += _r(30, t - 7, 140, 8, mid, 2)
			s += _p("M66 %.1fl8 -30M134 %.1fl-8 -30M100 %.1fv-30" % [t - 6, t - 6, t - 6], "none", "#5d6d86", 5) + _p("M68 %.1fL128 %.1fM132 %.1fL72 %.1f" % [t - 12, t - 30, t - 12, t - 30], "none", "#5d6d86", 2)
			s += _r(56, t - 78, 88, 44, "#e9f3fb", 5) + _r(118, t - 78, 26, 44, "#c3d8ea", 5) + _p("M52 %.1fq48 -34 96 0z" % (t - 76), "#3a78b0")
			s += _p("M100 %.1fc12 15 12 25 0 25c-12 0 -12 -10 0 -25z" % (t - 72), "#4f9bd9") + _r(56, t - 42, 88, 3, "#9fb9cf")
		"arcade":
			s += _r(30, t - 7, 140, 8, mid, 2)
			var frog := ["..11....11..", ".1331..1331.", ".1321111231.", "111111111111", "111111111111", "112222222211", ".1122222211.", "..11111111.."]
			for r in frog.size():
				for k in 12:
					var ch: String = frog[r][k]
					if ch != ".":
						s += _r(58 + k * 7, t - 63 + r * 7, 7.3, 7.3, {"1": "#4fbf67", "2": "#d9f7b8", "3": "#2d1639"}[ch] if not closed else "#8d8794")
		"factory":
			for i in 3:
				s += _p("M%.1f %.1fv-30l46 30z" % [30 + i * 47.0, t + 1], mid) + _p("M%.1f %.1fv-18l28 18z" % [34 + i * 47.0, t - 2], LIT if not closed else DARK)
			s += _r(136, t - 74, 18, 76, "#a05a4a", 1) + _r(148, t - 74, 6, 76, "#7f4438", 1) + _r(133, t - 78, 24, 7, "#7f4438", 1)
			if not closed:
				s += _c(150, t - 92, 10, "#ffffff", 'opacity="0.8"') + _c(162, t - 106, 13, "#ffffff", 'opacity="0.6"') + _c(178, t - 118, 10, "#ffffff", 'opacity="0.4"')
		"cinema":
			s += _r(44, t - 14, 112, 15, mid, 1) + _r(60, t - 27, 80, 14, _hex(color), 1) + _r(76, t - 39, 48, 13, mid, 1)
			s += _c(100, t - 58, 24, "#f3f0f7") + _c(100, t - 58, 5, "#2d1639")
			for i in 5:
				var a := TAU * i / 5.0 - PI / 2
				s += _c(100 + cos(a) * 14, t - 58 + sin(a) * 14, 5.4, "#6d5a7a")
			s += _p("M121 %.1fq14 8 30 4v-9q-12 3 -22 -6z" % (t - 46), "#4a3a5e")
		"cafe":
			s += _r(30, t - 7, 140, 8, mid, 2)
			s += _p("M150 %.1fq26 -4 16 -40l-8 2q6 24 -12 24z" % (t - 22), "#aab3bd")
			s += _p("M58 %.1fc-10 -52 14 -62 44 -62s54 10 44 62z" % (t - 7), "#d5dce3") + _p("M112 %.1fc24 4 42 18 34 60h-22c8 -26 4 -48 -12 -60z" % (t - 68), "#aab3bd")
			s += _p("M60 %.1fl-26 -22l-9 6l28 36z" % (t - 32), "#bcc6cf") + _r(80, t - 76, 44, 8, "#8894a0", 3) + _c(102, t - 81, 6, "#2d1639")
			s += _p("M80 %.1fl14 6M124 %.1fl-14 6" % [t - 52, t - 52], "none", "#2d1639", 4) + _c(89, t - 39, 4, "#2d1639") + _c(115, t - 39, 4, "#2d1639") + _p("M91 %.1fq11 -10 22 0" % (t - 19), "none", "#2d1639", 3.5)
			if not closed:
				s += _p("M26 %.1fq-9 -10 0 -19t0 -18" % (t - 60), "none", "#ffffff", 5, 'opacity="0.85"')
		"tech":
			s += _r(30, t - 6, 140, 7, mid, 1) + _r(97, t - 24, 5, 20, deep)
			s += _c(72, t - 38, 20, "#ffffff") + _c(100, t - 50, 27, "#ffffff") + _c(130, t - 38, 21, "#ffffff") + _r(70, t - 42, 62, 24, "#ffffff", 8) + _p("M60 %.1fh80q10 -1 11 -9q-50 8 -99 -2q0 8 8 11z" % (t - 18), "#cfd6fb")
			s += _r(88, t - 56, 24, 28, deep, 12) + _p("M100 %.1fc9 0 12 6 12 12h-14z" % (t - 50), "#ff8a5c") + _c(110, t - 45, 6, "#ffd23f") + _p("M115 %.1fl9 3l-9 3z" % (t - 47), "#e76f51") + _c(111, t - 46, 1.6, "#2d1639")
		"shop":
			s += _r(30, t - 7, 140, 8, mid, 2) + _r(40, t - 70, 5, 66, deep) + _r(155, t - 70, 5, 66, deep) + _p("M42 %.1fq58 10 116 0" % (t - 66), "none", "#2d1639", 2)
			s += _p("M84 %.1fh28v32l24 14q8 6 2 14t-16 5l-38 -20z" % (t - 64), "#e76f51") + _r(84, t - 64, 28, 8, "#ffffff") + _r(84, t - 49, 28, 6, "#fff0b8") + _r(84, t - 37, 28, 6, "#fff0b8") + _p("M136 %.1fq8 6 2 14t-16 5l-6 -3z" % (t - 18), "#ffffff")
			s += _r(90, t - 69, 4, 11, "#b08968", 1) + _r(103, t - 68, 4, 11, "#b08968", 1)
		"harbor":
			s += _r(30, t - 7, 140, 8, mid, 2) + _r(56, t - 44, 70, 38, "#ffffff", 3) + _r(108, t - 44, 18, 38, "#d6e4ec", 3) + _r(62, t - 36, 40, 14, "#8ed1e8", 1) + _r(50, t - 49, 82, 7, "#e76f51", 2)
			s += _r(132, t - 62, 20, 56, "#e76f51", 2) + _r(132, t - 52, 20, 9, "#ffffff") + _r(145, t - 62, 7, 56, "#2f1b3c", 0, 'opacity="0.15"') + _r(86, t - 74, 3, 26, "#2d1639") + _p("M89 %.1fl20 6l-20 7z" % (t - 74), "#ffd23f")
		"solar":
			s += _p("M22 %.1fL100 %.1fL178 %.1fz" % [t + 1, t - 54, t + 1], mid) + _p("M34 %.1fL96 %.1fv40L62 %.1fz" % [t - 4, t - 47, t - 4], "#2b4c7e")
			s += _p("M108 %.1fL166 %.1fh-30L108 %.1fz" % [t - 45, t - 4, t - 24], "#24406b")
			s += _p("M54 %.1fL96 %.1fM74 %.1fL96 %.1fM68 %.1fL80 %.1f" % [t - 18, t - 18, t - 32, t - 32, t - 27, t - 4], "none", "#8ed1e8", 1.8)
			s += _p("M150 %.1fv-34" % (t - 18), "none", "#3f7a1d", 4)
			for i in 9:
				var a := TAU * i / 9.0
				s += '<ellipse cx="%.1f" cy="%.1f" rx="8" ry="5" fill="#ffd23f" transform="rotate(%.0f %.1f %.1f)"/>' % [150 + cos(a) * 12, t - 58 + sin(a) * 12, rad_to_deg(a), 150 + cos(a) * 12, t - 58 + sin(a) * 12]
			s += _c(150, t - 58, 8, "#7a4a21")
		"hall":
			s += _p("M14 %.1fL100 %.1fL186 %.1fz" % [t + 1, t - 38, t + 1], mid) + _p("M34 %.1fL100 %.1fL166 %.1fz" % [t - 4, t - 30, t - 4], _hex(color.lightened(0.3)))
			s += _r(78, t - 76, 44, 46, _hex(color)) + _r(108, t - 76, 14, 46, _hex(color.darkened(0.14))) + _p("M72 %.1fL100 %.1fL128 %.1fz" % [t - 75, t - 104, t - 75], "#1f7ea1")
			s += _c(100, t - 53, 14, "#ffffff") + _p("M100 %.1fv-9M100 %.1fl7 4" % [t - 53, t - 53], "none", "#2d1639", 2.6) + _r(99, t - 124, 2.5, 24, "#2d1639") + _p("M101 %.1fq12 -6 22 0v13q-10 -6 -22 0z" % (t - 122), "#ff6b6b")
		"bank":
			s += _p("M14 %.1fL100 %.1fL186 %.1fz" % [t + 1, t - 34, t + 1], mid)
			s += '<ellipse cx="98" cy="%.1f" rx="36" ry="24" fill="#ff9fb2"/>' % (t - 50) + _p("M98 %.1fc26 0 36 12 36 24s-12 22 -30 24q14 -24 -6 -48z" % (t - 74), "#f07f97")
			s += _r(74, t - 32, 9, 12, "#f07f97", 2) + _r(112, t - 32, 9, 12, "#e06a84", 2) + _p("M62 %.1fl-4 -14l14 5z" % (t - 62), "#f07f97") + '<ellipse cx="62" cy="%.1f" rx="8" ry="7" fill="#ffc3cf"/>' % (t - 48) + _c(60, t - 48, 1.6, "#a0435a") + _c(65, t - 48, 1.6, "#a0435a") + _c(74, t - 56, 2.6, "#2d1639") + _r(90, t - 76, 20, 4, "#a0435a", 2) + _c(100, t - 88, 9, "#ffd23f") + _c(100, t - 88, 5.5, "#f2b705")
	return s


static func _scaffold(x: float, top: float, w: float, bottom: float) -> String:
	var s := _r(x - 8, top + 4, w + 16, bottom - top - 4, "#8fd19e", 0, 'opacity="0.28"')
	for i in 5:
		s += _r(x - 10 + i * (w + 17) / 4.0, top - 12, 4, GROUND - top + 8, "#8a7a4a", 1)
	var y := top + 8
	while y < bottom + 4:
		s += _r(x - 14, y, w + 28, 6, "#d8b26e", 1) + _r(x - 14, y + 5, w + 28, 2, "#8a7a4a")
		y += 44
	s += _p("M%.1f %.1fl%.1f 44M%.1f %.1fl-%.1f 44" % [x - 8, top + 10, w / 4.0, x + w + 8, top + 10, w / 4.0], "none", "#8a7a4a", 2.5)
	return s


static func _crane(top: float) -> String:
	var y := top - 78
	var s := _p("M168 %.1fV%.1fM178 %.1fV%.1f" % [top, y, top, y], "none", "#e8a317", 3)
	for i in 4:
		s += _p("M168 %.1fl10 -18" % (top - 4 - i * 19), "none", "#e8a317", 2)
	s += _p("M112 %.1fH196M112 %.1fL173 %.1fL196 %.1f" % [y, y, y - 16, y], "none", "#e8a317", 3) + _p("M122 %.1fv16" % y, "none", "#2d1639", 1.6) + _r(114, y + 16, 16, 10, "#c0674a", 1) + _r(186, y - 2, 12, 10, "#6d5a7a", 1)
	return s


# --- the guides ---

## mood: "calm", "happy", "worried"
static func bull(mood: String = "calm") -> String:
	var s := _p("M22 160q4 -46 58 -46t58 46z", "#1f7ea1") + _p("M80 114q54 0 58 46h-34q0 -30 -24 -46z", "#17647f")
	s += _p("M66 118l14 18l14 -18z", "#ffffff") + _p("M80 132l-6 8l6 20l6 -20z", "#ffd23f")
	s += _p("M44 46C16 48 8 32 14 14c6 14 18 18 36 18z", "#f6ead2") + _p("M116 46c28 2 36 -12 30 -30c-6 14 -18 18 -36 18z", "#e0cfab")
	s += '<ellipse cx="30" cy="62" rx="17" ry="9" fill="#8f4a2b" transform="rotate(-14 30 62)"/><ellipse cx="130" cy="62" rx="17" ry="9" fill="#74381e" transform="rotate(14 130 62)"/>'
	s += _p("M40 58c0 -28 18 -38 40 -38s40 10 40 38c0 30 -14 58 -40 58s-40 -28 -40 -58z", "#a85a36") + _p("M96 23c16 5 24 16 24 35c0 30 -14 58 -40 58q26 -34 16 -93z", "#8f4a2b")
	s += _p("M62 24q18 -14 36 0q-4 14 -10 12q-6 8 -10 0q-10 6 -16 -12z", "#5d2d18")
	s += '<ellipse cx="80" cy="96" rx="30" ry="21" fill="#f2c9a5"/>' + '<ellipse cx="69" cy="91" rx="4" ry="5" fill="#8f4a2b"/><ellipse cx="91" cy="91" rx="4" ry="5" fill="#8f4a2b"/>'
	s += _p("M72 97a8 8 0 0 0 16 0", "none", "#ffd23f", 3.5)
	s += _eyes(80, 62, 17, mood)
	if mood == "happy":
		s += _p("M66 106q14 12 28 0z", "#5d2d18")
	elif mood == "worried":
		s += _p("M71 111q9 -6 18 0", "none", "#5d2d18", 3)
	else:
		s += _p("M69 107q11 7 22 0", "none", "#5d2d18", 3)
	return _svg(160, 160, s)


static func bear(mood: String = "calm") -> String:
	var s := _p("M20 160q4 -48 60 -48t60 48z", "#c8323c") + _p("M80 112q56 0 60 48h-36q0 -30 -24 -48z", "#a3242e")
	s += _p("M52 118q28 24 56 0l-6 16q-22 12 -44 0z", "#fff1c2") + _p("M96 130l10 26l8 -4l-8 -26z", "#fff1c2")
	s += _c(40, 32, 18, "#5b4a68") + _c(120, 32, 18, "#4a3a56") + _c(40, 33, 9, "#a58bb5") + _c(120, 33, 9, "#8d739e")
	s += _p("M30 64c0 -32 22 -46 50 -46s50 14 50 46c0 34 -20 52 -50 52s-50 -18 -50 -52z", "#6b587a") + _p("M100 21c20 7 30 21 30 43c0 34 -20 52 -50 52q36 -36 20 -95z", "#5b4a68")
	s += '<ellipse cx="80" cy="88" rx="25" ry="20" fill="#d9c7e2"/><ellipse cx="80" cy="77" rx="9" ry="6.5" fill="#2d1639"/>'
	s += _eyes(80, 60, 20, mood)
	s += _c(60, 60, 15, "none", 'stroke="#ffd23f" stroke-width="3.5"') + _c(100, 60, 15, "none", 'stroke="#ffd23f" stroke-width="3.5"') + _p("M75 58q5 -4 10 0", "none", "#ffd23f", 3.5)
	if mood == "happy":
		s += _p("M68 91q12 13 24 0z", "#2d1639")
	elif mood == "worried":
		s += _p("M70 98q10 -8 20 0", "none", "#2d1639", 3)
	else:
		s += _p("M80 83v7M71 93q9 6 18 0", "none", "#2d1639", 3)
	return _svg(160, 160, s)


static func _eyes(cx: float, cy: float, dx: float, mood: String) -> String:
	var s := ""
	for k in [-1, 1]:
		var x: float = cx + k * dx
		if mood == "happy":
			s += _p("M%.1f %.1fq6 -9 12 0" % [x - 6, cy + 2], "none", "#2d1639", 4)
		else:
			s += '<ellipse cx="%.1f" cy="%.1f" rx="7" ry="8.5" fill="#ffffff"/>' % [x, cy] + _c(x + 1, cy + 1, 4.4, "#2d1639") + _c(x + 2.6, cy - 1, 1.5, "#ffffff")
			if mood == "worried":
				s += _p("M%.1f %.1fl%.1f -5" % [x - 7 * k, cy - 14, -0.1 + 0.0], "none", "#2d1639", 0.1) + _p("M%.1f %.1fL%.1f %.1f" % [x - 7 * k, cy - 17, x + 7 * k, cy - 11], "none", "#2d1639", 3.6)
			else:
				s += _p("M%.1f %.1fq7 -5 14 0" % [x - 7, cy - 12], "none", "#2d1639", 3.2)
	return s


# --- street life ---

static func person(i: int) -> String:
	var coat: String = ["#e76f51", "#2a9d8f", "#ffd23f", "#7f8cf0", "#d85a9e", "#1f7ea1"][i % 6]
	var skin: String = ["#f2c9a5", "#8d5a3b", "#c98d63", "#5f3a26", "#e8b48c"][i % 5]
	var hair: String = ["#2d1639", "#6b3f22", "#d9a441", "#2d1639", "#a8a0ad"][(i * 3) % 5]
	var s := _p("M15 44l-3 15M21 44l3 15", "none", "#3f2350", 5)
	s += _p("M9 47q-1 -25 9 -26t9 26z", coat) + _p("M20 21q8 2 7 26h-7z", "#2f1b3c", "none", 0, 'opacity="0.12"') + _c(18, 14, 7.5, skin) + _p("M10.500 13q0 -9 7.500 -9t7.500 9q-7 -5 -15 0z", hair)
	if i % 3 == 0:
		s += _r(25, 36, 9, 11, "#fff1c2", 1) + _p("M27 36q2.500 -6 5 0", "none", "#6d5a7a", 1.5)
	if i % 4 == 1:
		s += _p("M8 11q10 -12 20 0l4 2h-26z", coat)
	return _svg(36, 62, s)


static func cloud(dark: bool) -> String:
	var a := "#8a86a6" if dark else "#ffffff"
	var b := "#6f6a8c" if dark else "#d9eef7"
	return _svg(170, 80, _c(48, 48, 24, a) + _c(84, 36, 32, a) + _c(122, 48, 24, a) + _r(30, 46, 112, 27, a, 13) + _p("M32 64q52 10 108 -2q-3 11 -14 11h-82q-9 0 -12 -9z", b))


static func tree() -> String:
	return _svg(70, 120, '<ellipse cx="38" cy="116" rx="26" ry="4" fill="#2f1b3c" opacity="0.15"/>' + _r(31, 66, 8, 50, "#7a4a2b", 2) + _c(35, 42, 30, "#4aa86a") + _c(22, 54, 18, "#4aa86a") + _p("M44 14q24 10 21 32t-26 27q18 -26 5 -59z", "#36865a"))


static func lamp() -> String:
	return _svg(40, 130, _r(17, 34, 6, 92, "#3f2350", 1) + _r(12, 120, 16, 7, "#2d1639", 2) + _p("M9 12h22l-4 22h-14z", "#ffe9a3") + _p("M6 13q14 -14 28 0z", "#2d1639"))
