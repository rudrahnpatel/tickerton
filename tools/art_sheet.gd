extends SceneTree
## Contact sheet of all artwork. godot --headless -s tools/art_sheet.gd -- out.png
func _init() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var sheet := Image.create(1500, 1330, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("a9dcec"))
	var x := 0
	var y := 0
	var i := 0
	for c in Companies.LIST + [{"shape": "hall", "color": "e9dcc3"}, {"shape": "bank", "color": "d6c9e6"}]:
		var look := {"floors": 1 + i % 3, "lit": 0.3 + 0.1 * (i % 7), "scaffold": i == 3 or i == 6, "shabby": i == 9, "closed": i == 10, "crane": i == 1}
		_put(sheet, Art.building(c.shape, Color(c.color), look), 1.0, x, y)
		x += 205
		i += 1
		if x > 1300:
			x = 0
			y += 370
	x = 0
	y = 760
	for s in [Art.bull(), Art.bull("happy"), Art.bull("worried"), Art.bear(), Art.bear("happy"), Art.bear("worried")]:
		_put(sheet, s, 1.4, x, y)
		x += 235
	x = 10
	for k in 8:
		_put(sheet, Art.person(k), 2.0, x, 1010)
		x += 80
	for s in [Art.cloud(false), Art.cloud(true), Art.tree(), Art.lamp()]:
		_put(sheet, s, 1.5, x, 1000)
		x += 200
	sheet.save_png(out)
	quit()

func _put(sheet: Image, svg: String, k: float, x: int, y: int) -> void:
	var im := Image.new()
	var e := im.load_svg_from_string(svg, k)
	if e != OK:
		print("svg error ", e, " ", svg.left(200))
		return
	im.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
