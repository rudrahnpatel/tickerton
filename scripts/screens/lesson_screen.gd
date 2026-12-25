class_name LessonScreen
extends Screen
## Plays one lesson. Questions you miss come back at the end.

var id := ""
var _queue: Array = []
var _total := 0
var _right := 0
var _slips := 0
var _bar: Control
var _body: VBoxContainer
var _foot: VBoxContainer
var _step := {}
var _over := false


func build() -> void:
	id = args.id
	if args.has("queue"):
		_queue = args.queue
		_total = args.total
		_slips = args.slips
		_right = args.right
	else:
		_queue = Fmt.local_all(Lessons.ALL[id].steps)
		_total = _queue.size()
	var bg := ColorRect.new()
	bg.color = Kit.PAPER
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(bg)
	var col := Kit.vbox(0)
	var head := Kit.hbox(12)
	head.add_child(Kit.icon_button("x", "quiet", "Leave the lesson", func(): main.show_screen("academy")))
	_bar = AcademyScreen.Progress.make(0.0, Kit.SUN_DEEP, Kit.LINE, 14)
	head.add_child(_bar)
	col.add_child(Kit.pad(head, 12, 12, 20, 6))
	_body = Kit.vbox(16)
	var c := Centered.new()
	c.max_width = 640
	c.add_child(Kit.pad(_body, 20, 14, 20, 20))
	col.add_child(Kit.scroll(c))
	_foot = Kit.vbox(0)
	col.add_child(_foot)
	fill(col)
	_next()


func _next() -> void:
	args.queue = _queue
	args.total = _total
	args.slips = _slips
	args.right = _right
	_bar.part = clampf(_right / float(_total), 0.0, 1.0)
	_bar.queue_redraw()
	Kit.clear(_body)
	Kit.clear(_foot)
	if _queue.is_empty():
		_finish()
		return
	_step = _queue[0]
	match _step.t:
		"say":
			_body.add_child(Kit.gap(30))
			_body.add_child(_big_face(_step.who, _step.mood))
			var l := Kit.label(_step.text, 21, Kit.INK, "semi", true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_body.add_child(l)
			_continue_button()
		"play":
			_question(_step.text)
			_body.add_child(Demos.make(_step.demo))
			_continue_button()
		"pick": _pick()
		"tap": _tap()
		"order": _order()
		"match": _match()
		"slide": _slide()


func _big_face(who: String, mood: String) -> Control:
	var f := Kit.face(who, mood, 170)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return f


func _question(q: String) -> void:
	_body.add_child(Kit.label(q, 20, Kit.INK, "bold", true))


func _continue_button(text: String = "Continue") -> void:
	var b := Kit.button(text, "primary", "", _advance)
	_put_foot(b, Color.TRANSPARENT)


func _put_foot(b: Control, bg: Color, extra: Control = null) -> void:
	Kit.clear(_foot)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(bg, 0))
	var v := Kit.vbox(12)
	if extra:
		v.add_child(extra)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(b)
	var c := Centered.new()
	c.max_width = 640
	c.add_child(Kit.pad(v, 20, 12, 20, 16))
	p.add_child(c)
	_foot.add_child(p)
	if b is Button and not b.disabled:
		b.grab_focus(Kit.finger())  # Enter works, without a ring nobody asked for on a phone


func _advance() -> void:
	_queue.pop_front()
	_right += 1
	_next()


func _answer(ok: bool) -> void:
	if ok:
		Sfx.play("right")
	else:
		Sfx.play("wrong")
		_slips += 1
	var note := Kit.vbox(4)
	var row := Kit.hbox(8)
	row.add_child(Kit.icon("check-circle" if ok else "x-circle", 26, Kit.up() if ok else Kit.down()))
	row.add_child(Kit.label(["Right!", "Exactly.", "Yes!", "Well spotted."][randi() % 4] if ok else "Not quite.", 19, Kit.INK, "bold", true))
	note.add_child(row)
	note.add_child(Kit.label(_step.get("why", ""), 16, Kit.INK, "body", true))
	var b := Kit.button("Continue", "good" if ok else "bad", "", func():
		if ok:
			_advance()
		else:
			_queue.push_back(_queue.pop_front())  # see it again at the end
			_next())
	_put_foot(b, Kit.MINT if ok else Kit.ROSE, note)


func _option(text: String) -> Button:
	var b := Kit.button("", "plain")
	b.custom_minimum_size.y = 56
	var l := Kit.label(text, 17, Kit.INK, "semi", true)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 16
	l.offset_right = -16
	l.offset_bottom = -4
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.accessibility_name = text
	b.set_meta("label", l)
	l.resized.connect(func():
		if l.size.x > 40.0:
			b.custom_minimum_size.y = maxf(56.0, Kit.font("semi").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, 17).y + 30.0))
	return b


func _paint_option(b: Button, kind: String) -> void:
	Kit.paint_button(b, kind)
	b.get_meta("label").add_theme_color_override("font_color", Kit.INK if kind == "plain" else Color.WHITE)


func _pick() -> void:
	_question(_step.q)
	if _step.has("table"):
		_body.add_child(Table.make(_step.table.cols, _step.table.rows))
	if _step.has("chart"):
		var ch := Charts.Price.new()
		ch.own = Tape.shape(_step.chart)
		ch.warm = 20
		ch.custom_minimum_size.y = 230
		var card := Kit.card(Kit.CARD, 10)
		card[1].add_child(ch)
		_body.add_child(card[0])
	var all := []
	for i in _step.opts.size():
		var b := _option(_step.opts[i])
		all.append(b)
		b.pressed.connect(func():
			if all[0].has_meta("done"):
				return
			all[0].set_meta("done", true)
			_paint_option(b, "good" if i == _step.a else "bad")
			_answer(i == _step.a))
		_body.add_child(b)


func _tap() -> void:
	_question(_step.q)
	var state := {"done": false}
	_body.add_child(Table.make(_step.cols, _step.rows, func(i: int, b: Button):
		if state.done:
			return
		state.done = true
		var ok: bool = i == _step.a
		Table.paint(b, Kit.MINT if ok else Kit.ROSE)
		_answer(ok)))


func _order() -> void:
	_question(_step.q)
	_body.add_child(Kit.label("Tap them one after the other.", 16, Kit.INK_SOFT, "body", true))
	var mixed: Array = _step.items.duplicate()
	while mixed == _step.items:
		mixed.shuffle()
	var state := {"n": 0, "bad": false}
	for it in mixed:
		var b := _option(it)
		b.pressed.connect(func():
			if b.has_meta("done"):
				return
			if it == _step.items[state.n]:
				state.n += 1
				b.set_meta("done", true)
				_paint_option(b, "good")
				b.get_meta("label").text = "%d. %s" % [state.n, it]
				if state.n == mixed.size():
					_answer(true)
			else:
				Sfx.play("wrong")
				if not state.bad:
					state.bad = true
					_slips += 1
				_paint_option(b, "bad")
				var tw := b.create_tween()
				tw.tween_interval(0.45)
				tw.tween_callback(func():
					if not b.has_meta("done"):
						_paint_option(b, "plain")))
		_body.add_child(b)


func _match() -> void:
	_question(_step.q)
	var left := Kit.vbox(8)
	var right := Kit.vbox(8)
	var row := Kit.hbox(10)
	left.size_flags_stretch_ratio = 0.8
	row.add_child(left)
	row.add_child(right)
	_body.add_child(row)
	var state := {"l": null, "r": null, "n": 0, "bad": false}
	var order := range(_step.pairs.size())
	order.shuffle()
	var test := func():
		if state.l == null or state.r == null:
			return
		var l: Button = state.l
		var r: Button = state.r
		state.l = null
		state.r = null
		if l.get_meta("i") == r.get_meta("i"):
			for b in [l, r]:
				_paint_option(b, "good")
				b.set_meta("done", true)
			state.n += 1
			if state.n == _step.pairs.size():
				_step = _step.merged({"why": "All matched."})
				_answer(true)
			else:
				Sfx.play("tap")
		else:
			Sfx.play("wrong")
			if not state.bad:
				state.bad = true
				_slips += 1
			for b in [l, r]:
				_paint_option(b, "bad")
				var tw: Tween = b.create_tween()
				tw.tween_interval(0.45)
				tw.tween_callback(func():
					if not b.has_meta("done"):
						_paint_option(b, "plain"))
	for side in [[left, "l", range(_step.pairs.size()), 0], [right, "r", order, 1]]:
		for i in side[2]:
			var b := _option(_step.pairs[i][side[3]])
			b.set_meta("i", i)
			b.pressed.connect(func():
				if b.has_meta("done"):
					return
				if state[side[1]] != null:
					_paint_option(state[side[1]], "plain")
				state[side[1]] = b
				_paint_option(b, "dark")
				test.call())
			side[0].add_child(b)


func _slide() -> void:
	_question(_step.q)
	var show := func(v: float) -> String:
		var sign_text := Fmt.MINUS if v < 0 else ""
		var n := ("%.1f" % absf(v)) if _step.step < 1.0 else Fmt.commas(roundi(absf(v)))
		return sign_text + _step.pre + n + _step.post
	var l := Kit.Big.new(40, Kit.INK)
	var s := HSlider.new()
	s.min_value = _step.min
	s.max_value = _step.max
	s.step = _step.step
	var mid: float = snappedf((_step.min + _step.max) / 2.0, _step.step)
	s.value = mid if absf(mid - _step.a) > _step.step * 0.5 else mid + _step.step * 2.0
	s.custom_minimum_size.y = 44
	s.accessibility_name = _step.q
	l.say(show.call(s.value))
	s.value_changed.connect(func(v): l.say(show.call(v)))
	var c := Kit.card(Kit.CARD, 18, 14)
	c[1].add_child(l)
	c[1].add_child(s)
	var ends := Kit.hbox()
	ends.add_child(Kit.label(show.call(_step.min), 14, Kit.INK_SOFT, "num"))
	ends.add_child(Kit.spacer())
	ends.add_child(Kit.label(show.call(_step.max), 14, Kit.INK_SOFT, "num"))
	c[1].add_child(ends)
	_body.add_child(c[0])
	_put_foot(Kit.button("Check", "primary", "", func():
		s.editable = false
		_answer(absf(s.value - _step.a) <= _step.tol)), Color.TRANSPARENT)


func _finish() -> void:
	if _over:
		return
	_over = true
	_bar.part = 1.0
	_bar.queue_redraw()
	Sfx.play("win")
	var stars := 3 if _slips == 0 else (2 if _slips <= 2 else 1)
	var first: bool = not App.profile.lessons.has(id)
	var xp: int = args.get("paid", 30 if first else 5)
	if not args.has("paid"):  # not when the window was only resized
		args.paid = xp
		App.profile.lessons[id] = maxi(App.profile.lessons.get(id, 0), stars)
		App.add_xp(xp)
		App.quest("lesson")
		App.save_game()
	_body.add_child(Kit.gap(24))
	_body.add_child(_big_face("bear" if randi() % 2 else "bull", "happy"))
	var t := Kit.sign_text("Lesson done", 30)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(t)
	var row := Kit.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		row.add_child(Kit.icon("star", 44, Kit.SUN_DEEP if i < stars else Kit.LINE))
	_body.add_child(row)
	var l := Kit.label("+%d XP. %s" % [xp, "No slips at all!" if _slips == 0 else "%d slip%s, all corrected." % [_slips, "" if _slips == 1 else "s"]], 18, Kit.INK, "semi", true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(l)
	var next := AcademyScreen.next_lesson()
	var v := Kit.vbox(10)
	if next != "":
		v.add_child(Kit.button("Next: %s" % Lessons.ALL[next].name, "primary", "", func(): main.show_screen("lesson", {"id": next})))
	v.add_child(Kit.button("Back to the town", "plain" if next != "" else "primary", "buildings", func(): main.show_screen("town")))
	for b in v.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_put_foot(v, Color.TRANSPARENT)
