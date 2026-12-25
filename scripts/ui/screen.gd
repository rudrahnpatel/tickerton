class_name Screen
extends Control
## Base for everything shown in the main area. Rebuilt when the layout flips
## between narrow and wide; `args` carries what must survive that.

var args := {}
var wide := false
var main: Main


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS


## Fill the screen. Called once after `args`, `wide` and `main` are set.
func build() -> void:
	pass


## A market day went by.
func tick() -> void:
	pass


## Money or holdings changed.
func refresh() -> void:
	pass


## Return true if the back button was used up here.
func back() -> bool:
	return false


func fill(child: Control) -> void:
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(child)


## Paper-coloured scrolling page with a centred column. Returns the column.
func page(max_width: float = 720.0, bg: Color = Kit.PAPER) -> VBoxContainer:
	var back_rect := ColorRect.new()
	back_rect.color = bg
	back_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(back_rect)
	var col := Kit.vbox(14)
	var c := Centered.new()
	c.max_width = max_width
	c.add_child(Kit.pad(col, 16, 16, 16, 28))
	fill(Kit.scroll(c))
	return col


## Container that keeps its single child centred and no wider than max_width.
class Centered extends Container:
	var max_width := 720.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
	func _get_minimum_size() -> Vector2:
		var h := 0.0
		for c in get_children():
			if c is Control and c.visible:
				h = maxf(h, c.get_combined_minimum_size().y)
		return Vector2(0, h)
	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			var w := minf(size.x, max_width)
			for c in get_children():
				if c is Control:
					fit_child_in_rect(c, Rect2((size.x - w) / 2.0, 0, w, maxf(size.y, c.get_combined_minimum_size().y)))
