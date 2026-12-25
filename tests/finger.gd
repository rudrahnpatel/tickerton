class_name Finger
## Touches the game the way a finger does: through the same input path as a phone, with wobble.

const KINDS := {
	"steady": [6, 0.0, 0.0],   # frames held, wobble, drift; in the game's own pixels (400 across a phone)
	"quick": [0, 0.0, 0.0],    # down and up between two frames
	"shaky": [9, 2.5, 0.0],    # a held finger is never quite still
	"rolling": [6, 0.5, 8.0],  # the fingertip rolls while it lifts
}

static var _n := 0


static func start() -> void:
	Input.emulate_touch_from_mouse = true  # makes the engine believe there is a touch screen
	Input.use_accumulated_input = false


static func _at(view: Viewport, p: Vector2) -> Vector2:
	return view.get_screen_transform() * p


static func down(view: Viewport, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = _at(view, p)
	e.pressed = on
	Input.parse_input_event(e)


static func move(view: Viewport, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = _at(view, to)
	e.relative = _at(view, to) - _at(view, from)
	e.velocity = e.relative * 60.0
	Input.parse_input_event(e)


static func tap(view: Viewport, p: Vector2, kind: String) -> void:
	var k: Array = KINDS[kind]
	var tree := view.get_tree()
	down(view, p, true)
	var was := p
	for i in k[0]:
		await tree.process_frame
		_n += 1
		var to: Vector2 = p + Vector2(sin(_n * 2.1), cos(_n * 1.7)) * k[1] + Vector2(0.55, 0.83) * k[2] * (i + 1.0) / k[0]
		if to != was:
			move(view, was, to)
		was = to
	down(view, was, false)
	await tree.process_frame
	await tree.process_frame


## Drag from one place to another over some frames, as when scrolling.
static func drag(view: Viewport, a: Vector2, b: Vector2, frames: int = 8) -> void:
	down(view, a, true)
	var was := a
	for i in frames:
		await view.get_tree().process_frame
		var to := a.lerp(b, (i + 1.0) / frames)
		move(view, was, to)
		was = to
	down(view, b, false)
	await view.get_tree().process_frame
