class_name Main
extends Control
## Window shell: top bar with money and time, navigation, sheets and toasts.

const WIDE_AT := 820.0
const NAV := [["town", "Town", "buildings"], ["portfolio", "Portfolio", "briefcase"], ["academy", "Academy", "graduation-cap"], ["practice", "Practice", "game-controller"]]

var wide := false
var current: Screen
var screen_name := ""
var screen_args := {}
var _frame: MarginContainer
var _holder: Control
var _top: PanelContainer
var _nav: Control
var _sheets: Control
var _toasts: VBoxContainer
var _waiting := []
var _update_was := ""
var _worth: Label
var _sub: Label
var _play: Button
var _fast: Button
var _skip: Button
var _pips: Pips
var _live: Control
var _state: Label
var _age: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Kit.theme()
	App.go.connect(show_screen)
	App.ticked.connect(func(): App.when_free(_on_tick))
	App.changed.connect(func(): App.when_free(_on_changed))
	App.toast.connect(toast)
	App.reported.connect(func(q): App.when_free(_on_report.bind(q)))
	App.linked.connect(_fill_top)
	App.adopted.connect(func(): App.when_free(_on_adopted))
	App.opened.connect(_on_opened)
	App.opening.connect(_on_opening)
	App.updater.changed.connect(func(): App.when_free(_on_update))
	var beat := Timer.new()  # keeps the age of live prices honest
	beat.wait_time = 5.0
	beat.autostart = true
	beat.timeout.connect(func():
		if App.market is LiveMarket:
			_fill_top())
	add_child(beat)
	App.season_ended.connect(func(): show_screen("review", {}))
	get_viewport().size_changed.connect(_on_resize)
	wide = size.x >= WIDE_AT or get_viewport_rect().size.x >= WIDE_AT
	_build()
	if App.market == null or not App.profile.intro:
		show_screen("title", {})
	elif App.market.is_over():
		show_screen("review", {})
	else:
		show_screen("town", {})


func _on_resize() -> void:
	var now := get_viewport_rect().size.x >= WIDE_AT
	Art.forget()
	if now != wide:
		wide = now
		_build()
		show_screen(screen_name, screen_args)
	else:
		_safe_area()


func _build() -> void:
	for x in get_children():
		if not x is Timer:
			remove_child(x)
			x.queue_free()
	current = null
	var bg := ColorRect.new()
	bg.color = Kit.PLUM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_frame = MarginContainer.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	_holder = Control.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.clip_contents = true
	_top = _build_top()
	_nav = _build_nav()
	var col := Kit.vbox(0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_top)
	col.add_child(_holder)
	if wide:
		var row := Kit.hbox(0)
		row.add_child(_nav)
		row.add_child(col)
		_frame.add_child(row)
	else:
		col.add_child(_nav)
		_frame.add_child(col)
	_sheets = Control.new()
	_sheets.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheets)
	_toasts = Kit.vbox(8)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_safe_area()


func _safe_area() -> void:
	var l := 0.0
	var t := 0.0
	var r := 0.0
	var b := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var full := DisplayServer.window_get_size()
		var k := get_viewport_rect().size.x / maxf(full.x, 1.0)
		l = maxf(safe.position.x * k, 0)
		t = maxf(safe.position.y * k, 0)
		r = maxf((full.x - safe.end.x) * k, 0)
		b = maxf((full.y - safe.end.y) * k, 0)
	for m in [["margin_left", l], ["margin_top", t], ["margin_right", r], ["margin_bottom", b]]:
		_frame.add_theme_constant_override(m[0], int(m[1]))
	var w := minf(get_viewport_rect().size.x - 24.0, 420.0)
	_toasts.position = Vector2((get_viewport_rect().size.x - w) / 2.0, t + 74.0)
	_toasts.size = Vector2(w, 0)


# --- top bar ---

func _build_top() -> PanelContainer:
	var p := PanelContainer.new()
	var b := Kit.box(Kit.PLUM, 0)
	b.content_margin_left = 16
	b.content_margin_right = 12
	b.content_margin_top = 9
	b.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", b)
	var v := Kit.vbox(7)
	var row := Kit.hbox(8)
	var left := Kit.vbox(-3)
	_worth = Kit.label("", 23, Color.WHITE, "sign")
	_sub = Kit.label("", 14, Color("d9c7e6"), "num")
	_sub.clip_text = true
	left.add_child(_worth)
	left.add_child(_sub)
	row.add_child(left)
	_play = Kit.icon_button("play", "primary", "Play or pause time", App.toggle_play)
	_fast = Kit.button("1x", "chrome", "", func():
		App.set_speed(1 if App.last_speed == 4 else 4))
	_fast.tooltip_text = "Speed"
	_fast.accessibility_name = "Speed"
	_fast.custom_minimum_size = Vector2(52, 48)
	_skip = Kit.icon_button("skip-forward", "chrome", "Skip to the next report day", App.skip_to_report)
	for x in [_play, _fast, _skip]:
		row.add_child(x)
	_live = Kit.hbox(8)
	_live.size_flags_horizontal = Control.SIZE_SHRINK_END
	var told := Kit.vbox(-2)
	told.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_state = Kit.label("", 17, Color.WHITE, "bold")
	_age = Kit.label("", 13, Color("d9c7e6"), "num")
	for l in [_state, _age]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		told.add_child(l)
	_live.add_child(told)
	_live.add_child(Kit.icon_button("arrows-clockwise", "chrome", "Fetch prices now", App.poll_now))
	row.add_child(_live)
	v.add_child(row)
	_pips = Pips.new()
	v.add_child(_pips)
	p.add_child(v)
	return p


func _on_tick() -> void:
	_fill_top()
	if current:
		current.tick()


## Another device's progress has been joined in. Lessons and games in play are left alone.
func _on_adopted() -> void:
	if App.market == null or not App.profile.intro:
		show_screen("title")
	elif screen_name in ["title", "town", "company", "portfolio", "review", "academy", "practice"]:
		var open_settings := sheet_open() and screen_name != "title"
		show_screen(screen_name if screen_name in ["portfolio", "academy", "practice"] else "town")
		if open_settings:
			Settings.open(self)
	toast("Your progress is up to date with your other devices.", "good")


## A live market has finished opening in the background.
func _on_opened(key: String) -> void:
	if MarketPick.Joining.seen != key:  # its own sheet takes the player there
		toast("%s is open." % Exchange.rules(key).full, "good", "Go there", func():
			while sheet_open():
				close_sheet()
			if App.enter(key):
				show_screen("town"))


func _on_opening(key: String) -> void:
	var o: Opening = App.openings.get(key)
	if o and not o.going and o.why != "" and MarketPick.Joining.seen != key:
		toast("%s could not be opened. %s" % [Exchange.rules(key).full, o.why], "bad")


## A new version: ask once, at a moment when nothing else is going on.
func _on_update() -> void:
	var u := App.updater
	if sheet_open() or not App.profile.intro:
		return
	if u.ask and u.state == "found" and screen_name in ["town", "company", "portfolio", "academy", "practice"]:
		UpdateSheet.open(self)
	elif _update_was == "fetching" and u.state in ["ready", "failed"]:
		toast("The update is ready." if u.state == "ready" else "The update did not arrive.", "good" if u.state == "ready" else "bad", "Show", func(): UpdateSheet.open(self))
	_update_was = u.state


func _on_changed() -> void:
	_fill_top()
	if current:
		current.refresh()


func _fill_top() -> void:
	if App.book == null:
		return
	var w := App.book.worth()
	var gain: float = w / Exchange.now.start - 1.0
	_worth.text = Fmt.cash(w)
	_sub.text = "%s  %s   %s" % ["\u25b2" if gain > 0.0005 else ("\u25bc" if gain < -0.0005 else ""), Fmt.signed_pct(gain, 1), App.market.date_text()]
	_sub.text = _sub.text.strip_edges()
	var live := App.market is LiveMarket
	_live.visible = live
	for x in [_play, _fast, _skip, _pips]:
		x.visible = not live
	if live:
		var st: Array = App.market.status(App.clock(), App.trouble)
		_state.text = st[0]
		_state.add_theme_color_override("font_color", Kit.SUN if st[0] == "Open" else Color.WHITE)
		_age.text = st[1]
	_play.icon = Kit.icon_tex("pause" if App.speed > 0 else "play")
	_fast.text = "%dx" % App.last_speed
	_pips.day = App.market.day()
	_pips.queue_redraw()


class Pips extends Control:
	var day := 0
	func _init() -> void:
		custom_minimum_size = Vector2(0, 5)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var n := Market.SEASON_Q
		var w := (size.x - (n - 1) * 3.0) / n
		for i in n:
			var r := Rect2(i * (w + 3), 0, w, 5)
			draw_rect(r, Color(1, 1, 1, 0.16))
			var part := clampf(day / float(Biz.DAYS_Q) - i, 0.0, 1.0)
			if part > 0.0:
				r.size.x *= part
				draw_rect(r, Kit.SUN)


# --- navigation ---

func _build_nav() -> Control:
	var p := PanelContainer.new()
	var b := Kit.box(Kit.PLUM_DEEP, 0, 6)
	p.add_theme_stylebox_override("panel", b)
	var box: BoxContainer = Kit.vbox(6) if wide else Kit.hbox(4)
	p.add_child(box)
	if wide:
		p.custom_minimum_size.x = 104
		box.add_child(Kit.gap(4))
	var items := NAV.duplicate()
	if wide:
		items.append(["words", "Glossary", "book-open"])
		items.append(["settings", "Settings", "gear-six"])
	for n in items:
		var btn := Button.new()
		btn.set_meta("key", n[0])
		btn.text = n[1]
		btn.icon = Kit.icon_tex(n[2])
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_constant_override("icon_max_width", 25)
		btn.add_theme_constant_override("h_separation", 2)
		btn.add_theme_font_override("font", Kit.font("semi"))
		btn.add_theme_font_size_override("font_size", 14)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 54 if not wide else 66)
		btn.pressed.connect(func():
			Sfx.play("tap")
			show_screen(n[0], {}))
		Kit.react(btn)
		box.add_child(btn)
	return p


## Redraw in place after a setting changed, keeping open sheets.
func refresh_screen() -> void:
	show_screen(screen_name, screen_args)


func _mark_nav() -> void:
	var box := _nav.get_child(0)
	var under := {"company": "town", "lesson": "academy", "duel": "practice", "flags": "practice", "runner": "practice", "guess": "practice"}
	var key: String = under.get(screen_name, screen_name)
	for btn in box.get_children():
		if not btn is Button:
			continue
		var on: bool = btn.get_meta("key") == key
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			btn.add_theme_stylebox_override(st, Kit.box(Kit.PLUM_LIGHT if on else (Color(1, 1, 1, 0.07) if st != "normal" else Color.TRANSPARENT), 12, 4))
		var ring := Kit.box(Color.TRANSPARENT, 12)
		ring.draw_center = false
		ring.border_color = Kit.SKY
		ring.set_border_width_all(3)
		btn.add_theme_stylebox_override("focus", ring)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			btn.add_theme_color_override(k, Kit.SUN if on else Color("d9c7e6"))


func show_screen(name: String, args: Dictionary = {}) -> void:
	if name == "settings":
		Settings.open(self)
		return
	if name in ["town", "company", "portfolio"] and App.market and App.market.is_over():
		name = "review"  # the season is done; the next one starts from there
		args = {}
	var s: Screen
	match name:
		"title": s = TitleScreen.new()
		"town": s = TownScreen.new()
		"company": s = CompanyScreen.new()
		"portfolio": s = PortfolioScreen.new()
		"academy": s = AcademyScreen.new()
		"lesson": s = LessonScreen.new()
		"practice": s = PracticeScreen.new()
		"duel": s = DuelGame.new()
		"flags": s = FlagsGame.new()
		"runner": s = RunnerGame.new()
		"guess": s = GuessGame.new()
		"words": s = WordsScreen.new()
		"review": s = ReviewScreen.new()
		_: return
	while sheet_open():
		close_sheet()
	screen_name = name
	screen_args = args
	if current:
		_holder.remove_child(current)
		current.queue_free()
	var bare := name in ["title", "lesson", "review"] or App.market == null
	var timed := name in ["town", "company", "portfolio"]
	App.time_allowed = timed
	if not timed and App.speed > 0:
		App.set_speed(0)
	_top.visible = timed
	_nav.visible = not bare
	current = s
	s.args = args
	s.wide = wide
	s.main = self
	_holder.add_child(s)
	s.build()
	_mark_nav()
	_fill_top()
	_on_update.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	if e.is_action("ui_cancel"):
		go_back()
	elif App.time_allowed and App.market and _sheets.get_child_count() == 0:
		match (e as InputEventKey).keycode:
			KEY_SPACE: App.toggle_play()
			KEY_1: App.set_speed(1)
			KEY_2: App.set_speed(4)
			KEY_3: App.skip_to_report()


func go_back() -> void:
	if _sheets.get_child_count() > 0:
		var top := _sheets.get_child(-1)
		if top.get_meta("closable", true):
			close_sheet()
		return
	if current and current.back():
		return
	match screen_name:
		"review" when App.market is LiveMarket: show_screen("portfolio")
		"company", "portfolio", "academy", "practice", "words": show_screen("town")
		"lesson": show_screen("academy")
		"duel", "flags", "runner", "guess": show_screen("practice")
		"town", "title":
			if OS.has_feature("android"):
				App.save_game()
				get_tree().quit()


# --- sheets ---

## Slide a panel over the screen: from the bottom on phones, centred on desktop.
## Returns the column to fill. `foot` buttons stay visible under the scroll.
func open_sheet(title: String, closable: bool = true, foot: Control = null, width: float = 520.0) -> VBoxContainer:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.set_meta("closable", closable)
	var dim := ColorRect.new()
	dim.color = Color(Kit.PLUM_DEEP, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var from := [false]
	dim.gui_input.connect(func(e):
		if closable and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if from[0] and not e.pressed:  # on the way up, or the same tap would press what lies behind
				close_sheet()
			from[0] = e.pressed)
	layer.add_child(dim)
	var panel := PanelContainer.new()
	var b := Kit.box(Kit.PAPER, 22)
	if not wide:
		b.corner_radius_bottom_left = 0
		b.corner_radius_bottom_right = 0
	panel.add_theme_stylebox_override("panel", b)
	var outer := Kit.vbox(0)
	var head := Kit.hbox(8)
	head.add_child(Kit.sign_text(title, 20))
	if closable:
		head.add_child(Kit.icon_button("x", "quiet", "Close", close_sheet))
	outer.add_child(Kit.pad(head, 18, 14, 12, 6))
	var col := Kit.vbox(12)
	var sc := Kit.scroll(Kit.pad(col, 18, 4, 18, 18))
	outer.add_child(sc)
	if foot:
		outer.add_child(Kit.pad(foot, 18, 10, 18, 14 + _frame.get_theme_constant("margin_bottom")))
	panel.add_child(outer)
	layer.add_child(panel)
	_sheets.add_child(layer)
	var fit := func():
		if not is_instance_valid(panel) or not panel.is_inside_tree():
			return
		var view := get_viewport_rect().size
		var top_gap: float = _frame.get_theme_constant("margin_top") + 24.0
		var need: float = col.get_combined_minimum_size().y + 22.0 + head.get_combined_minimum_size().y + 20.0 + (foot.get_combined_minimum_size().y + 26.0 + _frame.get_theme_constant("margin_bottom") if foot else 0.0)
		var h := minf(need, view.y - top_gap - (24.0 if wide else 0.0))
		var w := minf(width, view.x - 40.0) if wide else view.x
		panel.size = Vector2(w, h)
		panel.position = Vector2((view.x - w) / 2.0, (view.y - h) / 2.0 if wide else view.y - h)
	col.minimum_size_changed.connect(func(): fit.call_deferred())
	get_viewport().size_changed.connect(fit)
	layer.tree_exiting.connect(func(): get_viewport().size_changed.disconnect(fit))
	panel.size.x = minf(width, get_viewport_rect().size.x - 40.0) if wide else get_viewport_rect().size.x
	fit.call_deferred()
	if not App.profile.settings.calm:
		layer.modulate.a = 0.0
		layer.create_tween().tween_property(layer, "modulate:a", 1.0, 0.14)
	return col


func close_sheet() -> void:
	if _sheets.get_child_count() > 0:
		var top := _sheets.get_child(-1)
		_sheets.remove_child(top)
		top.queue_free()
	if not sheet_open():
		var due := _waiting.slice(-2)
		_waiting = []
		for w in due:
			toast.callv(w)
		_on_update.call_deferred()


func sheet_open() -> bool:
	return _sheets.get_child_count() > 0


# --- toasts ---

## Messages that arrive while a sheet is open are shown once it closes.
func toast(text: String, kind: String, act: String = "", fn: Callable = Callable()) -> void:
	if sheet_open():
		_waiting.append([text, kind, act, fn])
		return
	var looks := {"good": [Kit.up(), Color.WHITE, "check-circle"], "bad": [Kit.down(), Color.WHITE, "warning"], "news": [Kit.CARD, Kit.INK, "newspaper"], "quest": [Kit.SUN, Kit.PLUM_DEEP, "star"]}
	var l: Array = looks.get(kind, looks.news)
	var p := PanelContainer.new()
	var b := Kit.box(l[0], 13, 11)
	b.shadow_color = Color(Kit.PLUM_DEEP, 0.35)
	b.shadow_size = 7
	b.shadow_offset = Vector2(0, 3)
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_STOP  # a tap puts it away instead of pressing what it covers
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			p.queue_free())
	var row := Kit.hbox(9)
	row.add_child(Kit.icon(l[2], 21, l[1]))
	row.add_child(Kit.label(text, 15, l[1], "semi", true))
	if act != "":
		row.add_child(Kit.button(act, "plain", "", func():
			p.queue_free()
			fn.call()))
	p.add_child(row)
	_toasts.add_child(p)
	while _toasts.get_child_count() > 2:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	if kind == "news":
		Sfx.play("news")
	var tw := p.create_tween()
	tw.tween_interval(3.6 if act == "" else 9.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


func _on_report(q: int) -> void:
	_on_changed()
	ReportDay.open(self, q)
