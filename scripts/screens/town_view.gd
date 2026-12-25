class_name TownView
extends Control
## The high street. Drag to stroll, tap a building to go in. Buildings are drawn
## from each company's latest reports and the sky from the market's mood.

signal picked(id: int)

const HALL := -1
const BANK := -2
const PLOT := 212.0     ## building plus gap, in art units
const ROAD := 58.0
const SLOP := 14.0      ## how far a finger may slide and still be tapping
const TARMAC := Color("6f6480")

var scroll_x := 0.0
var headroom := 4.0     ## sky kept clear above the tallest roof
var _want := -99        ## building to centre once the size is known
var _speed := 0.0
var _grab := false
var _from := Vector2.ZERO
var _strolled := false  ## this touch is a drag, not a tap
var _held: Plot
var _scale := 0.8
var _sky: Control
var _far: Control
var _street: Control
var _crowd: Control
var _weather: Control
var _plots := {}
var _people := []
var _clouds := []
var _cloud: Texture2D
var _dark := false
var _time := 0.0
var _mood := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for n in ["_sky", "_far", "_street", "_crowd", "_weather"]:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
		set(n, c)
	_sky.draw.connect(_draw_sky)
	_far.draw.connect(_draw_far)
	_street.draw.connect(_draw_street)
	_crowd.draw.connect(_draw_crowd)
	_weather.draw.connect(_draw_weather)
	resized.connect(_layout)
	_mood = App.market.s.mood
	for i in 7:
		_clouds.append([randf(), randf_range(0.03, 0.34), randf_range(0.5, 1.0), randf_range(0.004, 0.011)])
	_layout()


func world_width() -> float:
	return (Companies.now.size() + 2) * PLOT * _scale + 60.0


func _layout() -> void:
	if size.y < 40.0:
		return
	_scale = clampf((size.y - ROAD - headroom) / 352.0, 0.45, 1.25)
	for c in _street.get_children():
		c.queue_free()
	_plots.clear()
	_held = null
	_cloud = null
	var x := 30.0
	for id in [HALL, BANK] + range(Companies.now.size()):
		var p := Plot.new()
		p.id = id
		p.k = _scale
		p.position = Vector2(x, size.y - ROAD - Art.H * _scale + 8.0)
		p.size = Vector2(Art.W * _scale, Art.H * _scale)
		_street.add_child(p)
		_plots[id] = p
		x += PLOT * _scale
	update_buildings()
	_people.clear()
	var weights := []
	for c in App.market.s.companies:
		weights.append(0.05 if c.bust else clampf(0.5 + Analysis.measure(c, 1.0).growth * 3.0, 0.12, 2.0))
	for i in 20:
		var id := _weighted(weights)
		var home: float = 30.0 + (id + 2.5) * PLOT * _scale
		_people.append({"x": home + randf_range(-110, 110) * _scale, "home": home, "dir": 1.0 if randf() < 0.5 else -1.0, "v": randf_range(14, 30), "i": i, "ph": randf() * TAU, "row": randf_range(0.0, 13.0), "tex": null})
	_people.sort_custom(func(a, b): return a.row < b.row)
	if _want > -99:
		focus_on(_want)
	scroll_x = clampf(scroll_x, 0.0, maxf(world_width() - size.x, 0.0))
	_place()


func _weighted(w: Array) -> int:
	var t := 0.0
	for v in w:
		t += v
	var r := randf() * t
	for i in w.size():
		r -= w[i]
		if r <= 0.0:
			return i
	return 0


## What a building should look like, given the accounts.
static func look_of(c: Dictionary) -> Dictionary:
	var m := Analysis.measure(c, 1.0)
	var floors := 3 if m.growth3 > 0.13 else (2 if m.growth3 > 0.015 else 1)
	return {
		"floors": floors, "lit": clampf(m.op_margin / 0.2, 0.0, 1.0), "scaffold": not is_finite(m.debt_years) and m.y.debt > m.y.sales * 0.25 or (is_finite(m.debt_years) and m.debt_years > 3.8),
		"shabby": m.growth < -0.02, "crane": m.growth > 0.14, "closed": c.bust,
	}


func update_buildings() -> void:
	for id in _plots:
		_plots[id].paint()


func update_prices() -> void:
	for id in _plots:
		_plots[id].price()


func focus_on(id: int) -> void:
	_want = id
	if _street == null or size.x < 40.0:
		return
	var x: float = 30.0 + ((id + 2) if id >= 0 else (0 if id == HALL else 1)) * PLOT * _scale
	scroll_x = clampf(x - size.x / 2.0 + PLOT * _scale / 2.0, 0.0, maxf(world_width() - size.x, 0.0))
	_place()


func _place() -> void:
	_street.position.x = -scroll_x
	_far.queue_redraw()
	_crowd.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or App.market == null:
		return
	var calm: bool = App.profile.settings.calm
	if not calm:
		_time += delta
	_mood = lerpf(_mood, App.market.s.mood, minf(delta * 1.5, 1.0))
	if not _grab and absf(_speed) > 4.0:
		scroll_x += _speed * delta
		_speed *= pow(0.04, delta)
		var top := maxf(world_width() - size.x, 0.0)
		if scroll_x < 0.0 or scroll_x > top:
			_speed = 0.0
		scroll_x = clampf(scroll_x, 0.0, top)
		_place()
	if calm:
		return
	for p in _people:
		p.x += p.dir * p.v * _scale * delta
		if absf(p.x - p.home) > 150.0 * _scale:
			p.dir = signf(p.home - p.x)
	_sky.queue_redraw()
	_crowd.queue_redraw()
	_weather.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_grab = true
				_want = -99
				_from = e.position
				_strolled = absf(_speed) > 250.0  # a touch that stops a fast street only stops it
				_speed = 0.0
				if not _strolled:
					_hold(_at(e.position))
			elif _grab:
				_grab = false
				_hold(null)
				if not _strolled:
					_tap(_from)
			accept_event()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			_speed -= 420.0
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			_speed += 420.0
	elif e is InputEventMouseMotion:
		if _grab:
			if not _strolled and e.position.distance_to(_from) > SLOP:  # fingers wobble; only distance counts
				_strolled = true
				_hold(null)
			if _strolled:
				scroll_x = clampf(scroll_x - e.relative.x, 0.0, maxf(world_width() - size.x, 0.0))
				_speed = -e.velocity.x
				_place()
			accept_event()
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _at(e.position) != null else Control.CURSOR_DRAG
	elif e is InputEventPanGesture:
		_speed += e.delta.x * 60.0
	elif e.is_action_pressed("ui_left", true):
		_speed = -700.0
		accept_event()
	elif e.is_action_pressed("ui_right", true):
		_speed = 700.0
		accept_event()


func _hold(b: Plot) -> void:
	if is_instance_valid(_held):
		_held.modulate = Color.WHITE
	_held = b
	if b:
		b.modulate = Color(0.8, 0.77, 0.84)


func _at(p: Vector2) -> Plot:
	for id in _plots:
		var b: Plot = _plots[id]
		if Rect2(b.position.x + 16 * _scale - scroll_x, b.position.y + 60 * _scale, 170 * _scale, size.y - b.position.y - 60 * _scale).has_point(p):
			return b
	return null


func _tap(p: Vector2) -> void:
	var b := _at(p)
	if b:
		Sfx.play("tap")
		picked.emit(b.id)


# --- painting ---

func _art(svg: String, k: float) -> Texture2D:
	return Art.texture(svg, k * Plot.pixel_scale(self))


func _draw_sky() -> void:
	var storm := clampf(-_mood / 0.22, 0.0, 1.0)
	var gold := clampf(_mood / 0.2, 0.0, 1.0)
	var top := Color("63c0e0").lerp(Color("57507a"), storm).lerp(Color("4fb4ee"), gold)
	var low := Color("d8f1f6").lerp(Color("a79fbd"), storm).lerp(Color("ffe7a8"), gold)
	_sky.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([top, top, low, low]))
	if storm < 0.75:
		var c := Vector2(size.x * 0.84, size.y * lerpf(0.24, 0.17, gold))
		var a := (1.0 - storm * 1.3)
		_sky.draw_circle(c, 46.0 + 10.0 * gold + sin(_time * 0.8) * 2.0, Color(1, 0.95, 0.7, 0.28 * a))
		_sky.draw_circle(c, 29.0 + 5.0 * gold, Color(Kit.SUN, a))
	if _cloud == null or _dark != (storm > 0.45):
		_dark = storm > 0.45
		_cloud = _art(Art.cloud(_dark), 1.0)
	var t := _cloud
	var many := roundi(lerpf(lerpf(3.0, 1.0, gold), 7.0, storm))
	for i in many:
		var cl: Array = _clouds[i]
		var w: float = 170.0 * cl[2]
		var x := fposmod(cl[0] * (size.x + 340.0) + _time * cl[3] * 900.0, size.x + 340.0) - 170.0
		_sky.draw_texture_rect(t, Rect2(x, cl[1] * size.y, w, 80.0 * cl[2]), false, Color(1, 1, 1, 0.92))


func _draw_far() -> void:
	var storm := clampf(-_mood / 0.22, 0.0, 1.0)
	var base := size.y - ROAD
	var hill := Color("9fd8c4").lerp(Color("8a86a6"), storm)
	var near := Color("7cc7ad").lerp(Color("757094"), storm)
	for layer in [[0.12, hill, 0.42, 260.0, 0.0], [0.24, near, 0.27, 190.0, 1.7]]:
		var pts := PackedVector2Array([Vector2(0, base)])
		var x := 0.0
		while x <= size.x + 12.0:
			var wx: float = (x + scroll_x * layer[0]) / layer[3]
			pts.append(Vector2(x, base - size.y * layer[2] * (0.72 + 0.28 * sin(wx + layer[4]) + 0.12 * sin(wx * 2.3))))
			x += 12.0
		pts.append(Vector2(size.x, base))
		_far.draw_colored_polygon(pts, layer[1])
	# a paler back row of roofs
	var roof := Color("b9cfe0").lerp(Color("8c86a8"), storm)
	for i in 44:
		var w := 58.0 + (i * 37 % 40)
		var h: float = size.y * (0.20 + 0.013 * (i * 53 % 13))
		var x := i * 78.0 - scroll_x * 0.5
		if x > size.x or x + w < 0:
			continue
		_far.draw_rect(Rect2(x, base - h, w, h), roof)
		if i % 3 == 0:
			_far.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, base - h), Vector2(x + w / 2, base - h - 20), Vector2(x + w + 4, base - h)]), roof.darkened(0.07))
		for k in 6:
			_far.draw_rect(Rect2(x + 9 + (k % 3) * (w - 14) / 3.0, base - h + 12 + (k / 3) * 22, 7, 11), roof.lightened(0.35))


func _draw_street() -> void:
	# It is wider than its own rect; without this Godot culls it once scrolled.
	RenderingServer.canvas_item_set_custom_rect(_street.get_canvas_item(), false)
	var w := world_width() + 400.0
	var y := size.y - ROAD
	_street.draw_rect(Rect2(-200, y, w, 20), Color("e4dbe9"))
	_street.draw_rect(Rect2(-200, y + 18, w, 5), Color("bfb0c9"))
	_street.draw_rect(Rect2(-200, y + 23, w, ROAD), TARMAC)
	var x := -200.0
	while x < w:
		_street.draw_rect(Rect2(x, y + ROAD - 4, 34, 3), Color("ffe9a3", 0.8))
		x += 62.0
	var n := Companies.now.size() + 2
	for i in n + 1:
		var px := 30.0 + i * PLOT * _scale - 8.0 * _scale
		var tex := _art(Art.tree() if i % 2 == 0 else Art.lamp(), _scale)
		var s := Vector2(70, 120) if i % 2 == 0 else Vector2(40, 130)
		_street.draw_texture_rect(tex, Rect2(px - s.x * _scale / 2, y + 8 - s.y * _scale, s.x * _scale, s.y * _scale), false)


func _draw_crowd() -> void:
	var y := size.y - ROAD + 14.0
	var k := _scale * 1.02
	for p in _people:
		var x: float = p.x - scroll_x
		if x < -30.0 or x > size.x + 30.0:
			continue
		var bob := absf(sin(_time * p.v * 0.28 + p.ph)) * 2.4 * k
		if p.tex == null:
			p.tex = _art(Art.person(p.i), k)
		var tex: Texture2D = p.tex
		var r := Rect2(x - 18 * k, y - 62 * k + p.row * 0.45 - bob, 36 * k, 62 * k)
		if p.dir < 0.0:
			_crowd.draw_set_transform(Vector2(r.position.x * 2 + r.size.x, 0), 0.0, Vector2(-1, 1))
		_crowd.draw_texture_rect(tex, r, false)
		_crowd.draw_set_transform(Vector2.ZERO)


func _draw_weather() -> void:
	var storm := clampf((-_mood - 0.09) / 0.16, 0.0, 1.0)
	if storm <= 0.02:
		return
	for i in int(90 * storm):
		var sx := fposmod(i * 97.3 + _time * 90.0, size.x + 40.0) - 20.0
		var sy := fposmod(i * 57.7 + _time * (560.0 + i % 5 * 60.0), size.y)
		_weather.draw_line(Vector2(sx, sy), Vector2(sx - 3, sy + 13), Color(0.9, 0.95, 1.0, 0.45), 1.4)


class Plot extends Control:
	## One building with its name on the sign and its price on the pavement.
	var id := 0
	var k := 1.0
	var _tex: Texture2D
	var _look := {}
	var _tag: Label
	var _own: PanelContainer

	static func pixel_scale(n: Control) -> float:
		return clampf(n.get_viewport().get_final_transform().get_scale().x, 1.0, 3.5)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func title() -> String:
		return "Savings" if id == TownView.BANK else App.book.title(id)

	func paint() -> void:
		var shape: String = "hall" if id == TownView.HALL else ("bank" if id == TownView.BANK else Companies.now[id].shape)
		var color: Color = Color("e9dcc3") if id == TownView.HALL else (Color("d6c9e6") if id == TownView.BANK else Color(Companies.now[id].color))
		_look = {"floors": 1, "lit": 1.0} if id < 0 else TownView.look_of(App.market.s.companies[id])
		_tex = Art.texture(Art.building(shape, color, _look), k * pixel_scale(self))
		Kit.clear(self)
		var sign_label := Kit.label(title(), 20, Color.WHITE, "sign")
		var room := 140.0 * k
		var px := int(15.0 * k)
		while px > 7 and Kit.font("sign").get_string_size(title(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		sign_label.add_theme_font_size_override("font_size", px)
		sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sign_label.position = Vector2(26 * k, 258 * k)
		sign_label.size = Vector2(148 * k, 24 * k)
		add_child(sign_label)
		var tag := PanelContainer.new()
		var b := Kit.box(Kit.CARD, 8)
		b.content_margin_left = 8
		b.content_margin_right = 8
		b.content_margin_top = 1
		b.content_margin_bottom = 2
		tag.add_theme_stylebox_override("panel", b)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag = Kit.label("", 15, Kit.INK, "num")
		tag.add_child(_tag)
		add_child(tag)
		_own = Kit.chip("", Kit.SUN, Kit.PLUM_DEEP)
		add_child(_own)
		price()
		queue_redraw()

	func price() -> void:
		var text := ""
		var color := Kit.INK
		var owned := 0
		if id == TownView.BANK:
			text = "%s at %s" % [Fmt.cash(App.book.s.cash), Fmt.pct(Exchange.now.savings, 1)]
		else:
			var ch := App.market.change(id, 5)
			text = "%s %s%s" % [Fmt.price(App.market.price(id)), "\u25b2" if ch >= 0.0 else "\u25bc", Fmt.pct(absf(ch), 1)]
			color = Kit.tone(ch)
			owned = App.book.shares(id)
			if id >= 0 and App.market.s.companies[id].bust:
				text = "Closed down"
				color = Kit.INK_SOFT
		_tag.text = text
		_tag.add_theme_color_override("font_color", color)
		var tag: Control = _tag.get_parent()
		tag.reset_size()
		tag.position = Vector2((size.x - tag.get_combined_minimum_size().x) / 2.0, size.y + 17.0)
		_own.visible = owned > 0
		if owned > 0:
			(_own.get_child(0).get_child(0) as Label).text = "You own %d" % owned
			_own.reset_size()
			_own.position = Vector2((size.x - _own.get_combined_minimum_size().x) / 2.0, 226.0 * k)

	func _draw() -> void:
		if _tex:
			draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
