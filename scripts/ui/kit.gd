class_name Kit
## Colours, type and small building blocks. Every screen is made from these.

const INK := Color("2f1b3c")
const INK_SOFT := Color("6d5a7a")
const PLUM := Color("3f2350")
const PLUM_DEEP := Color("2d1639")
const PLUM_LIGHT := Color("5b3a70")
const PAPER := Color("f1ebf5")
const CARD := Color("ffffff")
const LINE := Color("dccfe4")
const SUN := Color("ffd23f")
const SUN_DEEP := Color("dba400")
const SKY := Color("8ed1e8")
const SKY_DEEP := Color("1f7ea1")
const MINT := Color("d5f3e3")
const ROSE := Color("fde0e0")
const BUTTER := Color("fff1c2")
const UP := Color("12804f")
const DOWN := Color("c8323c")
const UP_ALT := Color("1b66c9")    ## colour-blind friendly pair
const DOWN_ALT := Color("c25700")

static var color_blind := false
static var _fonts := {}
static var _icons := {}


static func up() -> Color:
	return UP_ALT if color_blind else UP


static func down() -> Color:
	return DOWN_ALT if color_blind else DOWN


static func tone(v: float) -> Color:
	return up() if v >= 0.0 else down()


## "sign" is the shop-sign face; "num" has figures that line up in columns.
static func font(name: String) -> Font:
	if _fonts.has(name):
		return _fonts[name]
	var files := {"sign": "Bungee-Regular", "body": "Barlow-Medium", "light": "Barlow-Regular", "semi": "Barlow-SemiBold", "bold": "Barlow-Bold", "italic": "Barlow-Italic", "num": "Barlow-SemiBold"}
	var f: Font = load("res://assets/fonts/%s.ttf" % files[name])
	var rupee := "Bold" if name == "bold" else ("SemiBold" if name in ["semi", "num"] else "Medium")
	f.fallbacks = [load("res://assets/fonts/Rupee-%s.ttf" % rupee), load("res://assets/fonts/Symbols.ttf")]  # arrows, for the web build
	if name == "num":
		var v := FontVariation.new()
		v.base_font = f
		v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
		f = v
	_fonts[name] = f
	return f


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 16
	t.set_color("font_color", "Label", INK)
	for side in ["VScrollBar", "HScrollBar"]:
		var none := StyleBoxEmpty.new()
		none.set_content_margin_all(2.0)
		t.set_stylebox("scroll", side, none)
		for st in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(st, side, box(Color(INK, 0.22), 3))
	t.set_stylebox("slider", "HSlider", _track(LINE))
	t.set_stylebox("grabber_area", "HSlider", _track(PLUM_LIGHT))
	t.set_stylebox("grabber_area_highlight", "HSlider", _track(PLUM_LIGHT))
	var knob := Art.texture('<svg xmlns="http://www.w3.org/2000/svg" width="30" height="30"><circle cx="15" cy="15.5" r="13.5" fill="#2d1639"/><circle cx="15" cy="14" r="13" fill="#ffd23f"/><circle cx="15" cy="14" r="5" fill="#3f2350"/></svg>', 1.0)
	for g in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(g, "HSlider", knob)
	return t


static func _track(c: Color) -> StyleBoxFlat:
	var b := box(c, 5)
	b.content_margin_top = 5
	b.content_margin_bottom = 5
	return b


static func box(c: Color, radius: int = 14, pad: float = 0.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(radius)
	b.corner_detail = 6
	b.set_content_margin_all(pad)
	return b


static func label(text: String, size: int = 16, color: Color = INK, face: String = "body", wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = Fmt.local(text)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if face != "body":
		l.add_theme_font_override("font", font(face))
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 10
	l.add_theme_constant_override("line_spacing", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Shop-sign heading.
static func sign_text(text: String, size: int = 22, color: Color = INK) -> Label:
	var l := label(text, size, color, "sign", true)
	l.add_theme_constant_override("line_spacing", -4)
	return l


static func icon(name: String, size: int = 24, color: Color = INK) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon_tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.self_modulate = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func icon_tex(name: String) -> Texture2D:
	if not _icons.has(name):
		_icons[name] = load("res://assets/icons/%s.svg" % name)
	return _icons[name]


static func picture(tex: Texture2D, w: float, h: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func vbox(gap: int = 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


static func hbox(gap: int = 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


static func flow(gap: int = 8) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.mouse_filter = Control.MOUSE_FILTER_PASS
	return f


static func pad(child: Control, l: float, t: float = -1.0, r: float = -1.0, b: float = -1.0) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(l))
	m.add_theme_constant_override("margin_top", int(l if t < 0 else t))
	m.add_theme_constant_override("margin_right", int(l if r < 0 else r))
	m.add_theme_constant_override("margin_bottom", int((l if t < 0 else t) if b < 0 else b))
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	if child:
		m.add_child(child)
	return m


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func rule(color: Color = LINE) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 1.5)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## White card holding a column. Returns [panel, column].
static func card(bg: Color = CARD, padding: float = 16.0, gap_px: int = 10, radius: int = 16) -> Array:
	var p := PanelContainer.new()
	var b := box(bg, radius, padding)
	p.add_theme_stylebox_override("panel", b)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := vbox(gap_px)
	p.add_child(v)
	return [p, v]


## Phones have no hovering; there the last thing touched would stay tinted.
static func finger() -> bool:
	return OS.has_feature("mobile")


## Shows a press at once, and long enough to see even when the tap was over within one frame.
static func react(b: BaseButton, what: CanvasItem = null) -> void:
	var on := what if what else b as CanvasItem
	var tw: Array[Tween] = [null]
	b.button_down.connect(func():
		if tw[0]:
			tw[0].kill()
		on.modulate = Color(0.8, 0.77, 0.84))
	b.button_up.connect(func():
		if on.is_inside_tree():
			tw[0] = on.create_tween()
			tw[0].tween_property(on, "modulate", Color.WHITE, 0.2)
		else:
			on.modulate = Color.WHITE)


## Number in shop-sign letters that gets smaller rather than wider than its place.
class Big extends Label:
	var most := 40

	func _init(size_px: int, color: Color) -> void:
		most = size_px
		clip_text = true  # so it never asks for more width than there is
		horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_font_override("font", Kit.font("sign"))
		add_theme_font_size_override("font_size", most)
		add_theme_color_override("font_color", color)
		custom_minimum_size.y = Kit.font("sign").get_height(most)
		resized.connect(_fit)

	func say(t: String) -> void:
		text = t
		_fit()

	func _fit() -> void:
		var px := most
		if size.x > 1.0:
			while px > 12 and get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 2.0:
				px -= 1
		if px != get_theme_font_size("font_size"):
			add_theme_font_size_override("font_size", px)


## Chunky button. Kinds: primary, dark, plain, quiet, good, bad.
static func button(text: String, kind: String = "primary", icon_name: String = "", on_press: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = Fmt.local(text)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font("bold"))
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(44, 48)
	b.set_meta("kind", kind)
	if icon_name != "":
		b.icon = icon_tex(icon_name)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_constant_override("h_separation", 8)
	paint_button(b, kind)
	react(b)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	b.pressed.connect(func(): Sfx.play("tap"))
	return b


static func paint_button(b: Button, kind: String) -> void:
	var looks := {
		"primary": [SUN, SUN_DEEP, PLUM_DEEP],
		"dark": [PLUM, PLUM_DEEP, Color.WHITE],
		"plain": [CARD, LINE, INK],
		"quiet": [Color(PLUM, 0.08), Color(PLUM, 0.0), INK],
		"good": [up(), up().darkened(0.3), Color.WHITE],
		"bad": [down(), down().darkened(0.3), Color.WHITE],
		"chrome": [PLUM_LIGHT, PLUM_DEEP, Color.WHITE],
	}
	var l: Array = looks[kind]
	var lip := 0 if kind == "quiet" else 4
	for st in ["normal", "hover", "pressed", "disabled"]:
		var c: Color = l[0]
		if st == "hover" and not finger():
			c = c.lightened(0.12) if c.get_luminance() < 0.8 else c.darkened(0.03)
		var s := box(c, 13, 0)
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 9
		s.content_margin_bottom = 9 + lip
		s.border_color = l[1]
		s.border_width_bottom = lip
		if kind == "plain":
			s.border_width_left = 2
			s.border_width_right = 2
			s.border_width_top = 2
		if st == "pressed" and lip > 0:
			s.border_width_bottom = 1
			s.content_margin_top = 12
			s.content_margin_bottom = 10
			s.expand_margin_top = -3
		if st == "disabled":
			s.bg_color = Color("e3dae9")
			s.border_color = Color("d2c5da")
		b.add_theme_stylebox_override(st, s)
	b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed"))
	var ring := box(Color.TRANSPARENT, 15)
	ring.draw_center = false
	ring.border_color = SKY_DEEP
	ring.set_border_width_all(3)
	ring.set_expand_margin_all(2)
	b.add_theme_stylebox_override("focus", ring)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(k, l[2])
	b.add_theme_color_override("font_disabled_color", Color("9a88a6"))
	b.add_theme_color_override("icon_disabled_color", Color("9a88a6"))


static func icon_button(icon_name: String, kind: String, tip: String, on_press: Callable) -> Button:
	var b := button("", kind, icon_name, on_press)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = tip
	b.accessibility_name = tip
	b.custom_minimum_size = Vector2(48, 48)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(st)
		s.content_margin_left = 11
		s.content_margin_right = 11
	return b


## Row of choices where one is active. `on_pick` receives the key.
static func tabs(items: Array, active: String, on_pick: Callable, small: bool = false, dark: bool = false) -> HBoxContainer:
	var row := hbox(6)
	for it in items:
		var key: String = it[0]
		var b := Button.new()
		b.text = it[1]
		b.set_meta("key", key)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = false
		b.custom_minimum_size = Vector2(0, 44 if not small else 40)
		b.add_theme_font_override("font", font("semi"))
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func():
			Sfx.play("tap")
			mark_tab(row, key, dark)
			on_pick.call(key))
		react(b)
		row.add_child(b)
	mark_tab(row, active, dark)
	return row


static func mark_tab(row: Control, key: String, dark: bool = false) -> void:
	for b in row.get_children():
		var on: bool = b.get_meta("key") == key
		var bg := (SUN if dark else PLUM) if on else (Color(1, 1, 1, 0.12) if dark else Color(PLUM, 0.08))
		var fg := (PLUM_DEEP if dark else Color.WHITE) if on else (Color.WHITE if dark else INK)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := box(bg if st == "normal" or on else bg.lerp(PLUM, 0.12), 11)
			s.content_margin_left = 6
			s.content_margin_right = 6
			b.add_theme_stylebox_override(st, s)
		var ring := box(Color.TRANSPARENT, 12)
		ring.draw_center = false
		ring.border_color = SKY_DEEP
		ring.set_border_width_all(3)
		b.add_theme_stylebox_override("focus", ring)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(k, fg)


## Whole-surface tappable card. Returns [button, content column].
static func tap_card(on_press: Callable, bg: Color = CARD, padding: float = 14.0) -> Array:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := box(bg if st == "normal" or finger() else bg.darkened(0.05), 16)
		s.border_color = Color(INK, 0.10)
		s.border_width_bottom = 3
		b.add_theme_stylebox_override(st, s)
	var ring := box(Color.TRANSPARENT, 17)
	ring.draw_center = false
	ring.border_color = SKY_DEEP
	ring.set_border_width_all(3)
	b.add_theme_stylebox_override("focus", ring)
	b.pressed.connect(func():
		Sfx.play("tap")
		on_press.call())
	holder.add_child(b)
	react(b, holder)
	var v := vbox(6)
	var m := pad(v, padding, padding, padding, padding + 2)
	m.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED  # it lies over the button, so everything in it must let taps through
	holder.add_child(m)
	return [holder, v, b]


## Tappable row that grows with its content. Returns [holder, button].
static func row_button(content: Control, min_height: float) -> Array:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.custom_minimum_size.y = min_height
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	holder.add_child(b)
	react(b, holder)
	content.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	holder.add_child(content)
	return [holder, b]


static func scroll(child: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.scroll_deadzone = 14
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func chip(text: String, bg: Color, fg: Color, icon_name: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	var b := box(bg, 9)
	b.content_margin_left = 9
	b.content_margin_right = 9
	b.content_margin_top = 3
	b.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := hbox(5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		row.add_child(icon(icon_name, 15, fg))
	row.add_child(label(text, 14, fg, "semi"))
	p.add_child(row)
	return p


static func clear(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


## Bo or Bea with a line to say.
static func speech(who: String, mood: String, text: String, px: int = 17) -> HBoxContainer:
	var row := hbox(12)
	row.add_child(face(who, mood, 74))
	var v := vbox(1)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(label("Bo" if who == "bull" else "Bea", 14, SKY_DEEP if who == "bull" else DOWN, "bold"))
	v.add_child(label(text, px, INK, "body", true))
	row.add_child(v)
	return row


static func face(who: String, mood: String, px: float) -> TextureRect:
	var r := picture(Art.texture(Art.bull(mood) if who == "bull" else Art.bear(mood), px / 160.0 * 3.0), px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## Round swatch with a company's roof on it, used in lists.
## Practice games pass their own invented company in `who`.
static func badge(id: int, px: float, who: Dictionary = {}) -> Control:
	var info: Dictionary = who if not who.is_empty() else ({"shape": "hall", "color": "e9dcc3"} if id < 0 else Companies.now[id])
	var look := {"floors": 1, "lit": 1.0, "closed": who.is_empty() and id >= 0 and App.market != null and App.market.s.companies[id].bust}
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box(Color(info.color).lerp(Color.WHITE, 0.72), int(px * 0.28)))
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := picture(Art.texture(Art.building(info.shape, Color(info.color), look), px / 200.0 * 3.4), px * 1.12, px * 1.12 * 1.8)
	t.position = Vector2(-px * 0.06, -px * 0.72)
	t.size = t.custom_minimum_size
	p.add_child(t)
	return p


static func bullet(icon_name: String, color: Color, text: String, px: int = 16) -> HBoxContainer:
	var row := hbox(9)
	var i := icon(icon_name, 20, color)
	i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(i)
	row.add_child(label(text, px, INK, "body", true))
	return row
