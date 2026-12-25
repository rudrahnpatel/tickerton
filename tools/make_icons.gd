extends SceneTree
## Draws the app icons from the game's own art. godot --headless -s tools/make_icons.gd
## then tools/make_ico.py packs the Windows .ico.
const BG := Color("63c0e0")

func _init() -> void:
	_face(512, 0.80, true).save_png("res://assets/icon/icon.png")
	_face(192, 0.80, true).save_png("res://assets/icon/icon_192.png")
	# Android crops the adaptive icon to the middle 66%, so the face stays inside it.
	_face(432, 0.58, false).save_png("res://assets/icon/adaptive_fg.png")
	var bg := Image.create(432, 432, false, Image.FORMAT_RGB8)
	bg.fill(BG)
	bg.save_png("res://assets/icon/adaptive_bg.png")
	quit()

func _face(px: int, part: float, tile: bool) -> Image:
	var back := '<rect width="512" height="512" rx="112" fill="#%s"/><circle cx="256" cy="262" r="190" fill="#ffd23f"/>' % BG.to_html(false) if tile else '<circle cx="256" cy="256" r="150" fill="#ffd23f"/>'
	var img := _svg('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512">%s</svg>' % back, px / 512.0)
	var face := _svg(Art.bull("happy"), px * part / 160.0)
	var at := Vector2i((px - face.get_width()) / 2, roundi(px * (1.0 if tile else 0.85)) - face.get_height())
	img.blend_rect(face, Rect2i(Vector2i.ZERO, face.get_size()), at)
	if tile:  # trim anything that spills over the rounded corners
		var mask := _svg('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><rect width="512" height="512" rx="112" fill="#fff"/></svg>', px / 512.0)
		for y in px:
			for x in px:
				var c := img.get_pixel(x, y)
				c.a = minf(c.a, mask.get_pixel(x, y).a)
				img.set_pixel(x, y, c)
	return img

func _svg(s: String, k: float) -> Image:
	var i := Image.new()
	i.load_svg_from_string(s, k)
	i.convert(Image.FORMAT_RGBA8)
	return i
