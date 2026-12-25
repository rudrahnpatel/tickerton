class_name Leader
extends Control
## One line of a deed card: name, dotted leader, figure.

var left := ""
var right := ""
var right_color := Kit.INK
var left_color := Kit.INK
var bold := false
var size_px := 16


static func make(l: String, r: String, color: Color = Kit.INK, is_bold: bool = false, px: int = 16) -> Leader:
	var x := Leader.new()
	x.left = Fmt.local(l)
	x.right = r
	x.right_color = color
	x.bold = is_bold
	x.size_px = px
	x.custom_minimum_size = Vector2(0, px * 1.55)
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return x


func set_right(r: String, color: Color = Kit.INK) -> void:
	right = r
	right_color = color
	queue_redraw()


func _draw() -> void:
	var fl := Kit.font("bold" if bold else "body")
	var fr := Kit.font("num")
	var base := size.y * 0.5 + size_px * 0.36
	var rw := fr.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var lw := minf(fl.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x, size.x - rw - 12.0)
	draw_string(fl, Vector2(0, base), left, HORIZONTAL_ALIGNMENT_LEFT, size.x - rw - 10.0, size_px, left_color)
	draw_string(fr, Vector2(size.x - rw, base), right, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, right_color)
	var x := lw + 7.0
	while x < size.x - rw - 6.0:
		draw_circle(Vector2(x, base - 1.5), 1.0, Color(Kit.INK, 0.35))
		x += 6.0
