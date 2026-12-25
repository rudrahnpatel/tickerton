class_name TownScreen
extends Screen
## Home: the street, something to try next, the news, and every company in one list.

const SORTS := [["move", "Movers"], ["pe", "Low P/E"], ["growth", "Growth"], ["yield", "Dividend"]]

var _view: TownView
var _list: VBoxContainer
var _news: VBoxContainer
var _quests: VBoxContainer
var _rows := {}
var _seen_news := -1
var _quarter := -1


func build() -> void:
	_view = TownView.new()
	_view.picked.connect(_pick)
	var where := Kit.button("Practice town" if not App.market.is_live() else "%s live" % Exchange.now.name, "plain", "caret-down", func(): MarketPick.open(main))
	where.tooltip_text = "Choose a market"
	where.position = Vector2(10, 10)
	where.add_theme_font_size_override("font_size", 15)
	where.add_theme_constant_override("icon_max_width", 16)
	_view.ready.connect(func():
		_view.add_child(_on_the_way())
		_view.add_child(where)  # after the sky, so it is drawn on top
		if not wide:  # the side bar has it on wide screens
			var gear := Kit.icon_button("gear-six", "plain", "Settings", func(): Settings.open(main))
			_view.add_child(gear)
			gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10))
	var bg := ColorRect.new()
	bg.color = Kit.PAPER
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(bg)
	_quests = Kit.vbox(8)
	_news = Kit.vbox(8)
	_list = Kit.vbox(6)
	var board := Kit.vbox(10)
	var head := Kit.hbox(8)
	head.add_child(Kit.sign_text("The street", 20))
	head.add_child(Kit.icon_button("question", "quiet", "How to read the buildings", _help))
	board.add_child(head)
	board.add_child(Kit.tabs(SORTS, args.get("sort", "move"), func(k):
		args.sort = k
		_fill_list(), true))
	board.add_child(_list)
	if wide:
		var side := Kit.vbox(18)
		side.add_child(_quests)
		side.add_child(_news)
		var row := Kit.hbox(0)
		var left := Kit.vbox(0)
		left.size_flags_stretch_ratio = 2.1
		_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_view.size_flags_stretch_ratio = 1.25
		left.add_child(_view)
		left.add_child(Kit.scroll(Kit.pad(board, 20, 12, 20, 24)))
		row.add_child(left)
		row.add_child(Kit.scroll(Kit.pad(side, 18, 18, 18, 24)))
		fill(row)
	else:
		var col := Kit.vbox(0)
		_view.custom_minimum_size.y = clampf(get_viewport_rect().size.y * 0.42, 250.0, 400.0)
		col.add_child(_view)
		var inner := Kit.vbox(20)
		inner.add_child(_quests)
		inner.add_child(board)
		inner.add_child(_news)
		col.add_child(Kit.scroll(Kit.pad(inner, 14, 14, 14, 24)))
		fill(col)
	_view.focus_on(args.get("at", 0))
	_quarter = App.market.quarter()
	_fill_quests()
	_fill_news()
	_fill_list()


## Markets being fetched in the background. Tap one to see how far it is.
func _on_the_way() -> Control:
	var col := Kit.vbox(4)
	col.position = Vector2(10, 64)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in Exchange.IDS:
		if App.places.has(key):
			continue
		var b := Kit.button("", "dark", "", func(): MarketPick.show_opening(main, key))
		b.add_theme_font_size_override("font_size", 14)
		b.set_meta("opening", key)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(b)
		b.ready.connect(func(): MarketPick.follow(b, key, func():
			b.visible = App.openings.has(key) and App.openings[key].going
			b.text = "%s: %s" % [Exchange.rules(key).name, MarketPick.progress(key).to_lower()]))
	return col


func _pick(id: int) -> void:
	if id == TownView.BANK:
		_savings()
	else:
		main.show_screen("company", {"id": id})


func tick() -> void:
	_view.update_prices()
	if App.market.quarter() != _quarter:
		_quarter = App.market.quarter()
		if _rows.size() != App.market.s.companies.size() + 1:
			main.show_screen("town")  # another company has moved in
			return
		_view.update_buildings()
		_fill_list()
	else:
		for id in _rows:
			_paint_row(id)
	if App.market.s.news.size() != _seen_news:
		_fill_news()


func refresh() -> void:
	_view.update_prices()
	_fill_quests()


# --- things to try ---

func _fill_quests() -> void:
	Kit.clear(_quests)
	var open := App.open_quests()
	if open.is_empty():
		return
	var q: Dictionary = open[0]
	var c := Kit.card(Kit.BUTTER, 14, 8)
	var row := Kit.hbox(10)
	var v := Kit.vbox(2)
	v.add_child(Kit.label(q.title, 18, Kit.INK, "bold", true))
	v.add_child(Kit.label(q.body, 15, Kit.INK, "body", true))
	row.add_child(v)
	row.add_child(Kit.chip("%d XP" % q.xp, Kit.SUN, Kit.PLUM_DEEP, "star"))
	c[1].add_child(row)
	if q.to != "town":
		c[1].add_child(Kit.button("Go to %s" % ("the Academy" if q.to == "academy" else "Practice"), "primary", "", func(): main.show_screen(q.to)))
	elif q.id in ["report", "season"] and App.speed == 0:
		c[1].add_child(Kit.button("Start the clock", "primary", "play", App.toggle_play))
	_quests.add_child(c[0])


# --- news ---

func _fill_news() -> void:
	var all: Array = App.market.s.news
	_seen_news = all.size()
	Kit.clear(_news)
	_news.add_child(Kit.sign_text("Tickerton Times" if not App.market.is_live() else "New accounts", 20))
	if all.is_empty() and App.market.is_live():
		_news.add_child(Kit.label("When a company publishes its yearly accounts, you will be told here.", 15, Kit.INK_SOFT, "body", true))
		return
	if all.is_empty():
		_news.add_child(Kit.label("No news yet. Press play to start the clock.", 15, Kit.INK_SOFT, "body", true))
		return
	for i in mini(6, all.size()):
		_news.add_child(news_card(all[all.size() - 1 - i], main))


static func news_card(n: Dictionary, m: Main, link: bool = true) -> Control:
	var t := Kit.tap_card(func():
		if link and n.id >= 0:
			m.show_screen("company", {"id": n.id}))
	var row := Kit.hbox(11)
	if n.id >= 0:
		row.add_child(Kit.badge(n.id, 40))
	else:
		row.add_child(Kit.icon("cloud-sun", 34, Kit.SKY_DEEP))
	var v := Kit.vbox(2)
	v.add_child(Kit.label(n.title, 16, Kit.INK, "bold", true))
	v.add_child(Kit.label(n.body, 15, Kit.INK_SOFT, "body", true))
	var ago: int = App.market.day() - n.day
	if ago > 45 and NewsItems.VERDICT[n.verdict] != "":
		v.add_child(Kit.label(NewsItems.VERDICT[n.verdict], 15, Kit.SKY_DEEP, "semi", true))
	row.add_child(v)
	t[1].add_child(row)
	return t[0]


# --- the list ---

func _fill_list() -> void:
	Kit.clear(_list)
	_rows.clear()
	var sort: String = args.get("sort", "move")
	var ids := range(Companies.now.size())
	var stats := {}
	for id in ids:
		stats[id] = Analysis.measure(App.market.s.companies[id], App.market.price(id))
	var rank := {}
	for id in ids:
		rank[id] = {"pe": -stats[id].pe, "growth": stats[id].growth, "yield": stats[id].yield}.get(sort, absf(App.market.change(id, 5)))
	ids.sort_custom(func(a, b): return rank[a] > rank[b])
	ids.push_front(Market.FUND)
	for id in ids:
		_list.add_child(_row(id, stats.get(id, {}), sort))
		_paint_row(id)


func _row(id: int, m: Dictionary, sort: String) -> Control:
	var t := Kit.tap_card(func(): main.show_screen("company", {"id": id}), Kit.CARD, 10)
	var row := Kit.hbox(11)
	row.add_child(Kit.badge(id, 46))
	var v := Kit.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name := Kit.label(App.book.title(id), 17, Kit.INK, "bold")
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name)
	var sub := ("A slice of every company" if not App.market.is_live() else "A slice of the whole index") if id < 0 else String(Companies.now[id].trade)
	if id >= 0 and not wide:
		match sort:
			"pe": sub = "P/E %s" % Fmt.ratio(m.pe) if is_finite(m.pe) else "Loss-making"
			"growth": sub = "Sales %s in a year" % Fmt.signed_pct(m.growth)
			"yield": sub = "Dividend %s" % Fmt.pct(m.yield, 1)
	var s := Kit.label(sub, 14, Kit.INK_SOFT, "num")
	s.clip_text = true
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(s)
	row.add_child(v)
	if wide and id >= 0:
		for x in [["P/E", Fmt.ratio(m.pe)], ["Growth", Fmt.signed_pct(m.growth)], ["Dividend", Fmt.pct(m.yield, 1)]]:
			var cell := Kit.vbox(0)
			cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cell.custom_minimum_size.x = 66
			cell.add_child(Kit.label(x[0], 13, Kit.INK_SOFT))
			cell.add_child(Kit.label(x[1], 16, Kit.INK, "num"))
			row.add_child(cell)
	var spark := Charts.Spark.new()
	if get_viewport_rect().size.x < 380.0:
		spark.custom_minimum_size.x = 40
	row.add_child(spark)
	var p := Kit.vbox(0)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size.x = 74
	var price := Kit.label("", 17, Kit.INK, "num")
	var ch := Kit.label("", 14, Kit.INK, "num")
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.add_child(price)
	p.add_child(ch)
	row.add_child(p)
	t[1].add_child(row)
	_rows[id] = {"price": price, "ch": ch, "spark": spark}
	return t[0]


func _paint_row(id: int) -> void:
	var r: Dictionary = _rows[id]
	var c := App.market.change(id, 5)
	var a: PackedFloat32Array = App.market.s.fund if id < 0 else App.market.s.companies[id].c
	r.price.text = Fmt.price(App.market.price(id))
	r.ch.text = "%s %s" % ["\u25b2" if c >= 0.0 else "\u25bc", Fmt.pct(absf(c), 1)]
	r.ch.add_theme_color_override("font_color", Kit.tone(c))
	if id >= 0 and App.market.s.companies[id].bust:
		r.ch.text = "Closed"
	r.spark.values = a.slice(-60)
	r.spark.color = Kit.PLUM_LIGHT
	r.spark.queue_redraw()


func _help() -> void:
	var col := main.open_sheet("Read the street")
	col.add_child(Kit.label("Buildings are redrawn from each company's reports. They show the business. The tag on the pavement shows the price. Those are different things.", 16, Kit.INK, "body", true))
	for x in [
		[{"floors": 3, "lit": 1.0}, "More floors", "Sales have grown fast for three years."],
		[{"floors": 2, "lit": 0.25}, "Dark windows", "Thin profit margins. The more lights, the more profit it keeps from each sale."],
		[{"floors": 2, "lit": 0.7, "scaffold": true}, "Scaffolding", "Propped up by debt: more than four years of operating profit is owed."],
		[{"floors": 2, "lit": 0.4, "shabby": true}, "Faded and boarded", "Sales shrank over the last year."],
		[{"floors": 2, "lit": 0.8, "crane": true}, "A crane on the roof", "Sales grew more than 14% last year."],
	]:
		var row := Kit.hbox(14)
		row.add_child(Kit.picture(Art.texture(Art.building("bakery", Color("e8894a"), x[0]), 1.0), 62, 110))
		var v := Kit.vbox(2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(Kit.label(x[1], 18, Kit.INK, "bold"))
		v.add_child(Kit.label(x[2], 16, Kit.INK, "body", true))
		row.add_child(v)
		col.add_child(row)
	if App.market.is_live():
		col.add_child(Kit.label("The weather follows the real index: sunny after a good month, rain after a bad one.", 16, Kit.INK, "body", true))
		col.add_child(Kit.button("How this market works", "plain", "info", func(): MarketPick.rules(main)))
		return
	col.add_child(Kit.label("Sunshine means the whole market is cheerful. Rain means it is afraid. The weather moves every price a little, whatever the business is doing.", 16, Kit.INK, "body", true))


func _savings() -> void:
	var col := main.open_sheet("Savings")
	col.add_child(Leader.make("Your cash", Fmt.price(App.book.s.cash), Kit.INK, true, 18))
	col.add_child(Leader.make("Interest rate", "%s a year" % Fmt.pct(Exchange.now.savings, 1)))
	col.add_child(Leader.make("Interest earned so far", Fmt.price(App.book.s.interest)))
	col.add_child(Kit.speech("bear", "calm", "Cash you have not invested earns a little, safely. It also gives you something to buy with on a rainy day."))
