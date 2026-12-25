class_name CompanyScreen
extends Screen
## Everything about one company, from "what does it do" to "what would I pay".

const TABS := [["about", "Business"], ["reports", "Reports"], ["checkup", "Checkup"], ["chart", "Chart"], ["worth", "Worth"]]

var id := 0
var c := {}
var info := {}
var _body: VBoxContainer
var _price: Label
var _move: Label
var _own: Label
var _sell: Button
var _chart: Charts.Price
var _scroll: ScrollContainer
var _quarter := 0


func build() -> void:
	id = args.id
	_quarter = App.market.quarter()
	if id == Market.FUND:
		info = {"name": "Town Fund", "ticker": "FUND", "trade": "Owns every company", "color": "c9b68c", "shape": "hall"}
		if App.market.is_live():
			var f: Dictionary = Roster.FUNDS[App.market.s.exchange]
			info.merge({"name": f.name, "ticker": f.symbol.get_slice(".", 0), "trade": f.full, "symbol": f.symbol}, true)
	else:
		c = App.market.s.companies[id]
		info = Companies.now[id]
	App.watching = info.get("symbol", "")
	var bg := ColorRect.new()
	bg.color = Kit.PAPER
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(bg)
	var col := Kit.vbox(0)
	col.add_child(_header())
	_body = Kit.vbox(14)
	if id != Market.FUND:
		var bar := PanelContainer.new()
		bar.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 0, 0))
		var mid := Centered.new()
		mid.max_width = 860
		mid.add_child(Kit.pad(Kit.tabs(TABS, args.get("tab", "about"), _tab, true), 12, 8, 12, 8))
		bar.add_child(mid)
		col.add_child(bar)
	var centre := Centered.new()
	centre.max_width = 860
	centre.add_child(Kit.pad(_body, 14, 14, 14, 24))
	_scroll = Kit.scroll(centre)
	col.add_child(_scroll)
	col.add_child(_footer())
	fill(col)
	_fill()
	tick()
	if id != Market.FUND:
		App.looked_at(id)  # may finish a quest, which refreshes this screen


func _exit_tree() -> void:
	App.watching = ""


func _header() -> Control:
	var p := PanelContainer.new()
	var base := Color(info.color)
	var b := Kit.box(base.lerp(Color.WHITE, 0.62), 0, 0)
	p.add_theme_stylebox_override("panel", b)
	var row := Kit.hbox(12)
	var back_button := Kit.icon_button("caret-left", "quiet", "Back to town", func(): main.show_screen("town", {"at": id}))
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(back_button)
	var v := Kit.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name := Kit.sign_text(info.name, 21 if not wide else 26)
	v.add_child(name)
	var sub := Kit.label("%s  %s" % [info.ticker, info.trade] if wide or not App.market.is_live() else info.trade, 14, Kit.INK, "semi")
	for l in [name, sub]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(sub)
	row.add_child(v)
	var r := Kit.vbox(-2)
	r.size_flags_horizontal = Control.SIZE_SHRINK_END
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_price = Kit.label("", 24, Kit.INK, "num")
	_move = Kit.label("", 15, Kit.INK, "num")
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_move.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(_price)
	r.add_child(_move)
	row.add_child(r)
	p.add_child(Kit.pad(row, 8, 10, 16, 10))
	return p


func _footer() -> Control:
	var p := PanelContainer.new()
	var b := Kit.box(Kit.CARD, 0, 0)
	b.border_color = Kit.LINE
	b.border_width_top = 2
	p.add_theme_stylebox_override("panel", b)
	var row := Kit.hbox(10)
	_own = Kit.label("", 15, Kit.INK, "num", true)
	_own.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_own)
	_sell = Kit.button("Sell", "plain", "", func(): Trade.sell(main, id))
	var buy := Kit.button("Buy", "primary", "", func(): Trade.buy(main, id))
	buy.custom_minimum_size.x = 110
	buy.disabled = id >= 0 and c.bust
	row.add_child(_sell)
	row.add_child(buy)
	var mid := Centered.new()
	mid.max_width = 860
	mid.add_child(Kit.pad(row, 16, 9, 16, 9))
	p.add_child(mid)
	return p


func tick() -> void:
	var p := App.market.price(id)
	var w := App.market.change(id, 5)
	_price.text = Fmt.price(p)
	_move.text = "%s %s this week" % ["\u25b2" if w >= 0.0 else "\u25bc", Fmt.pct(absf(w), 1)]
	_move.add_theme_color_override("font_color", Kit.tone(w).darkened(0.12))
	var n := App.book.shares(id)
	_sell.visible = n > 0
	if n > 0:
		var h: Dictionary = App.book.s.holdings[id]
		_own.text = "You own %d\n%s since you bought" % [n, Fmt.signed_pct(p / h.cost - 1.0, 1)]
	else:
		_own.text = "%s cash" % Fmt.cash(App.book.s.cash)
	if is_instance_valid(_chart):
		_set_marks()
		_chart.queue_redraw()
	if App.market.quarter() != _quarter:
		_quarter = App.market.quarter()
		_fill()


func refresh() -> void:
	tick()


func _tab(k: String) -> void:
	args.tab = k
	_fill()
	_scroll.scroll_vertical = 0


func _fill() -> void:
	Kit.clear(_body)
	_chart = null
	if id == Market.FUND:
		_fund()
		return
	match args.get("tab", "about"):
		"about": _about()
		"reports": _reports()
		"checkup": _checkup()
		"chart": _chart_tab()
		"worth": _worth()


func _m() -> Dictionary:
	return Analysis.measure(c, App.market.price(id))


# --- fund ---

func _fund() -> void:
	var a := Kit.card()
	if App.market.is_live():
		var f: Dictionary = Roster.FUNDS[App.market.s.exchange]
		a[1].add_child(Kit.label("%s is a real fund. One share owns a little of every company in the %s, in proportion to its size." % [f.full, f.index], 17, Kit.INK, "body", true))
	else: a[1].add_child(Kit.label("One share of the Town Fund owns a little of all twelve companies. It was split evenly at the start of the season and dividends are kept inside.", 17, Kit.INK, "body", true))
	a[1].add_child(Kit.speech("bear", "happy", "You don't have to pick winners. Most professionals fail to beat a fund like this one over many years."))
	a[1].add_child(Kit.speech("bull", "calm", "And it's the score to beat! If your picks can't outrun the fund, the fund was the better pick."))
	_body.add_child(a[0])
	_chart_card(false)


# --- business ---

func _about() -> void:
	if c.bust:
		var b := Kit.card(Kit.ROSE)
		b[1].add_child(Kit.speech("bear", "worried", "%s ran out of money. Lenders were paid first and shareholders got nothing. This is why the debt lines matter." % info.name))
		_body.add_child(b[0])
		return
	var m := _m()
	var a := Kit.card()
	var row := Kit.hbox(14)
	var pic := Kit.picture(Art.texture(Art.building(info.shape, Color(info.color), TownView.look_of(c)), 1.7), 96, 172)
	row.add_child(pic)
	var v := Kit.vbox(8)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Kit.label(info.about, 17, Kit.INK, "semi", true))
	v.add_child(Kit.label(info.earns, 16, Kit.INK, "body", true))
	row.add_child(v)
	a[1].add_child(row)
	_body.add_child(a[0])

	var s := Kit.card()
	s[1].add_child(Kit.label("Where each $1.00 of sales went last year", 18, Kit.INK, "bold", true))
	s[1].add_child(_split(m.y))
	var worth := Kit.vbox(0)
	worth.add_child(Leader.make("Sales, last 12 months" if not m.y.has("date") else "Sales, year to %s" % month(m.y.date), Fmt.money_m(m.y.sales)))
	worth.add_child(Leader.make("Net profit", Fmt.money_m(m.y.ni), Kit.INK if m.y.ni >= 0.0 else Kit.down()))
	worth.add_child(Leader.make("Price of the whole company", Fmt.money_m(m.cap)))
	worth.add_child(Leader.make("Your price per $1 of profit (P/E)", Fmt.ratio(m.pe) if is_finite(m.pe) else "no profit"))
	s[1].add_child(worth)
	_body.add_child(s[0])

	var talk := Analysis.debate(m, Analysis.street_pe(App.market))
	for side in [["bull", "Bo's case for buying", Kit.MINT], ["bear", "Bea's case against", Kit.ROSE]]:
		var d := Kit.card(side[2], 14, 9)
		var h := Kit.hbox(10)
		h.add_child(Kit.face(side[0], "happy" if talk[side[0]][0].w > 1.0 and side[0] == "bull" else ("worried" if talk[side[0]][0].w > 1.0 else "calm"), 54))
		h.add_child(Kit.label(side[1], 18, Kit.INK, "bold", true))
		d[1].add_child(h)
		for pt in talk[side[0]]:
			d[1].add_child(Kit.bullet("arrow-up" if side[0] == "bull" else "arrow-down", Kit.up() if side[0] == "bull" else Kit.down(), pt.say))
		_body.add_child(d[0])
	_company_news()


func _company_news() -> void:
	var mine: Array = App.market.s.news.filter(func(n): return n.id == id)
	if mine.is_empty():
		return
	_body.add_child(Kit.sign_text("In the news", 19))
	for i in mini(4, mine.size()):
		_body.add_child(TownScreen.news_card(mine[-1 - i], main, false))


## One bar and its key: how a dollar of sales is shared out.
static func split_parts(y: Dictionary) -> Array:
	var parts := [["Making the goods", y.cogs, Color("b7a3c4")], ["Running costs", y.opex + y.wear, Color("8d74a0")], ["Interest and tax", y.interest + y.tax + y.one_off, Color("5b3a70")]]
	if y.has("date"):
		# Gains elsewhere can outweigh interest and tax. Then they add to profit instead of eating into sales.
		parts[2][0] = "Interest, tax and other items" if parts[2][1] >= 0.0 else "Added by gains elsewhere, after tax"
	if y.ni >= 0.0:
		parts.append(["Profit", y.ni, Kit.up()])
	return parts


func _split(y: Dictionary) -> Control:
	var v := Kit.vbox(5)
	var bar := Split.new()
	bar.y = y
	v.add_child(bar)
	for p in split_parts(y):
		var row := Kit.hbox(9)
		var swatch := ColorRect.new()
		swatch.color = p[2]
		swatch.custom_minimum_size = Vector2(13, 13)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
		row.add_child(Leader.make(p[0], ("+" if p[1] < 0.0 else "") + Fmt.price(absf(p[1]) / y.sales)))
		v.add_child(row)
	if y.ni < 0.0:
		v.add_child(Kit.label("For every $1.00 it took in, it spent %s more. That is the part past the red line." % Fmt.price(-y.ni / y.sales), 15, Kit.down(), "semi", true))
	return v


class Split extends Control:
	var y := {}
	func _init() -> void:
		custom_minimum_size = Vector2(0, 40)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var parts := CompanyScreen.split_parts(y)
		var total := 0.0
		for p in parts:
			total += maxf(p[1], 0.0)
		var x := 0.0
		for p in parts:
			var w: float = maxf(p[1], 0.0) / total * size.x
			if w > 0.5:
				draw_rect(Rect2(x, 2, maxf(w - 2.0, 1.0), 34), p[2])
			x += w
		if y.ni < 0.0:
			var lx: float = y.sales / total * size.x
			draw_line(Vector2(lx, -2), Vector2(lx, 40), Kit.down(), 3.0)


# --- reports ---

func _reports() -> void:
	var which: String = args.get("sheet", "income")
	_body.add_child(Kit.tabs([["income", "Income"], ["balance", "Balance"], ["cash", "Cash flow"]], which, func(k):
		args.sheet = k
		args.erase("line")
		if k == "cash":
			App.quest("cash")
		_fill()))
	var intro: String = {"income": "What it sold, what that cost, and what was left. Tap any line.", "balance": "What it has and what it owes on the last day. Tap any line.", "cash": "Where the cash really came from and went. Tap any line."}[which]
	_body.add_child(Kit.label(intro, 16, Kit.INK, "body", true))
	var rows: Array = {"income": Explain.INCOME, "balance": Explain.BALANCE, "cash": Explain.CASHFLOW}[which]
	var years := []
	var names := []
	var n := 5 if wide else 3
	for k in range(n - 1, -1, -1):
		var y := Biz.year(c, k * 4)
		if y.is_empty():
			continue
		years.append(y)
		names.append(month(y.date) if y.has("date") else "Last 12m" if k == 0 else "%d yr%s ago" % [k, "" if k == 1 else "s"])
	var t := Kit.card(Kit.CARD, 6, 0)
	t[1].add_child(_sheet_row(["", "", 1, false], names, Fmt.unit(), true))
	for r in rows:
		if r[0] == "one_off" and years[0].has("date"):
			r = Explain.OTHER
		if r[0] in ["one_off", "wear", "rest", "owe", "cf_rest", "fin_rest"] and years.all(func(y): return absf(y[r[0]]) < 0.05):
			continue
		var cells := years.map(func(y): return Fmt.cell_m(y[r[0]] * r[2]))
		t[1].add_child(_sheet_row(r, cells, r[1], false, years))
	_body.add_child(t[0])
	_body.add_child(Kit.label(Fmt.unit_words() + " Brackets mean money going out, or a loss.", 14, Kit.INK_SOFT, "body", true))


## "2026-03-31" -> "Mar 2026"
static func month(date: String) -> String:
	return ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(date.substr(5, 2)) - 1] + " " + date.left(4)


func _sheet_row(r: Array, cells: Array, name: String, head: bool, years: Array = []) -> Control:
	var open: bool = args.get("line", "") == r[0] and not head
	var v := Kit.vbox(0)
	var row := Kit.hbox(4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inside := Kit.pad(row, 9, 5)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var made := Kit.row_button(inside, 30 if head else 40)
	var b: Button = made[1]
	b.disabled = head
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var bx := Kit.box(Kit.BUTTER if open else (Color(Kit.PLUM, 0.06) if st == "hover" and not Kit.finger() else (Color(Kit.PLUM, 0.045) if r[3] else Color.TRANSPARENT)), 8)
		b.add_theme_stylebox_override(st, bx)
	b.accessibility_name = "%s: %s" % [name, ", ".join(cells)]
	if head:
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var l := Kit.label(name, 13 if head else 15, Kit.INK_SOFT if head else Kit.INK, "bold" if r[3] else "body", true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	for x in cells:
		var cl := Kit.label(x, 13 if head else 15, Kit.INK_SOFT if head else Kit.INK, "num")
		cl.custom_minimum_size.x = 66 if not wide else 88
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(cl)
	v.add_child(made[0])
	if not head:
		b.pressed.connect(func():
			Sfx.play("tap")
			args.line = "" if open else r[0]
			var at := _scroll.scroll_vertical
			_fill()
			_scroll.set_deferred("scroll_vertical", at))
	if open:
		var box := Kit.vbox(8)
		box.add_child(Kit.label(r[4], 16, Kit.INK, "body", true))
		box.add_child(Kit.bullet("lightbulb", Kit.SUN_DEEP, r[5]))
		var bars := Charts.Bars.new()
		for k in range(4, -1, -1):
			var y := Biz.year(c, k * 4)
			if not y.is_empty():
				bars.values.append(y[r[0]] * r[2])
				bars.names.append(month(y.date) if y.has("date") else "Now" if k == 0 else "%d yr" % -k)
		box.add_child(bars)
		v.add_child(Kit.pad(box, 10, 8, 10, 14))
	return v


# --- checkup ---

func _checkup() -> void:
	var m := _m()
	var street := Analysis.street_pe(App.market)
	_body.add_child(Kit.label("Twelve quick tests. Tap one to see the sum behind it.", 16, Kit.INK, "body", true))
	var marks := {1: ["check-circle", Kit.up()], 0: ["minus", Kit.INK_SOFT], -1: ["warning", Kit.down()]}
	for g in Explain.MEASURES:
		var t := Kit.card(Kit.CARD, 14, 0)
		t[1].add_child(Kit.label(g.group, 18, Kit.INK, "bold"))
		t[1].add_child(Kit.gap(4))
		for it in g.items:
			var light := Explain.light(it, m, street)
			var open: bool = args.get("test", "") == it.k
			var b := Button.new()
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.custom_minimum_size.y = 44
			b.accessibility_name = "%s %s" % [it.name, Explain.show(it.k, m[it.k])]
			for st in ["normal", "hover", "pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(st, Kit.box(Kit.BUTTER if open else (Color(Kit.PLUM, 0.05) if st == "hover" else Color.TRANSPARENT), 8))
			var row := Kit.hbox(9)
			row.set_anchors_preset(Control.PRESET_FULL_RECT)
			row.offset_left = 4
			row.offset_right = -6
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(Kit.icon(marks[light][0], 21, marks[light][1]))
			var l := Leader.make(it.name, Explain.show(it.k, m[it.k]), Kit.INK, false, 16)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(l)
			b.add_child(row)
			b.pressed.connect(func():
				Sfx.play("tap")
				args.test = "" if open else it.k
				var at := _scroll.scroll_vertical
				_fill()
				_scroll.set_deferred("scroll_vertical", at))
			t[1].add_child(b)
			if open:
				var box := Kit.vbox(7)
				box.add_child(Kit.label(it.what, 16, Kit.INK, "body", true))
				box.add_child(Kit.label(Explain.sum(it.k, m), 16, Kit.SKY_DEEP, "num", true))
				if it.k == "pe":
					box.add_child(Kit.label("The middle company on the street has a P/E of %s." % Fmt.ratio(street), 16, Kit.INK, "body", true))
				box.add_child(Kit.bullet("lightbulb", Kit.SUN_DEEP, it.tip))
				t[1].add_child(Kit.pad(box, 8, 8, 8, 12))
		_body.add_child(t[0])


# --- chart ---

func _chart_tab() -> void:
	_chart_card(true)
	var a50 := App.market.average(id, 50)
	var p := App.market.price(id)
	var t := Kit.card(Kit.CARD, 14, 8)
	t[1].add_child(Kit.label("What the chart can tell you", 18, Kit.INK, "bold", true))
	t[1].add_child(Kit.bullet("trend-up" if p >= a50 else "trend-down", Kit.tone(p - a50), "The price is %s its 50-day average, so the medium-term trend is %s." % ["above" if p >= a50 else "below", "up" if p >= a50 else "down"]))
	var lo := INF
	var hi := 0.0
	var span := mini(120, c.c.size())  # some shares come with only a few weeks of prices
	var known := "Six-month" if span == 120 else "%d-day" % span
	for i in range(c.c.size() - span, c.c.size()):
		lo = minf(lo, c.l[i])
		hi = maxf(hi, c.h[i])
	t[1].add_child(Kit.bullet("arrow-down", Kit.INK_SOFT, "%s low %s. Buyers turned up around there before (support)." % [known, Fmt.price(lo)]))
	t[1].add_child(Kit.bullet("arrow-up", Kit.INK_SOFT, "%s high %s. Sellers turned up around there before (resistance)." % [known, Fmt.price(hi)]))
	if c.get("grafted", false):
		t[1].add_child(Kit.label("Older prices on this chart are from the NSE, because few were available for the BSE. The two are nearly always within a fraction of a percent.", 15, Kit.INK_SOFT, "body", true))
	t[1].add_child(Kit.label("A chart shows what people did with the shares. It says nothing about whether the business is any good.", 15, Kit.INK_SOFT, "body", true))
	_body.add_child(t[0])


func _chart_card(full: bool) -> void:
	var t := Kit.card(Kit.CARD, 12, 8)
	_chart = Charts.Price.new()
	_chart.id = id
	_chart.days = args.get("days", 120)
	_chart.candles = args.get("candles", true) and full
	_chart.averages = args.get("avg", true)
	_chart.custom_minimum_size.y = 330 if wide else 290
	_set_marks()
	var spans := [["60", "3 months"], ["120", "6 months"], ["240", "1 year"], ["2000", "All" if not App.market.is_live() else "2 years"]]
	t[1].add_child(Kit.tabs(spans, str(_chart.days), func(k):
		args.days = int(k)
		_chart.days = args.days
		_chart.queue_redraw(), true))
	t[1].add_child(_chart)
	var row := Kit.flow(8)
	if full:
		row.add_child(_toggle("Candles", _chart.candles, func(on):
			args.candles = on
			_chart.candles = on
			_chart.queue_redraw()))
	row.add_child(_toggle("Averages", _chart.averages, func(on):
		args.avg = on
		_chart.averages = on
		_chart.queue_redraw()))
	row.add_child(_key(Charts.C_FAST, "20 days"))
	row.add_child(_key(Charts.C_SLOW, "50 days"))
	t[1].add_child(row)
	_body.add_child(t[0])


func _set_marks() -> void:
	_chart.marks = []
	for j in App.book.s.journal:
		if j.id == id:
			_chart.marks.append({"day": j.day, "price": j.price, "buy": true})
	for x in App.book.s.sales:
		if x.id == id:
			_chart.marks.append({"day": x.day, "price": x.price, "buy": false})
	var h: Dictionary = App.book.s.holdings.get(id, {})
	_chart.stop = h.get("stop", 0.0)
	_chart.goal = h.get("goal", 0.0)


func _toggle(text: String, on: bool, act: Callable) -> Button:
	var b := Kit.button(text, "dark" if on else "plain")
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size", 15)
	b.set_meta("on", on)
	b.pressed.connect(func():
		b.set_meta("on", not b.get_meta("on"))
		Kit.paint_button(b, "dark" if b.get_meta("on") else "plain")
		act.call(b.get_meta("on")))
	return b


func _key(color: Color, text: String) -> Control:
	var r := Kit.hbox(6)
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := ColorRect.new()
	l.color = color
	l.custom_minimum_size = Vector2(16, 3)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	r.add_child(Kit.label(text, 14, Kit.INK))
	r.custom_minimum_size.y = 42
	return r


# --- worth ---

func _worth() -> void:
	var m := _m()
	var a := Kit.card()
	a[1].add_child(Kit.label("What would you pay?", 20, Kit.INK, "bold", true))
	a[1].add_child(Kit.label("Imagine the company five years from now. Slide until the story sounds sensible to you, then see what a share is worth today.", 16, Kit.INK, "body", true))
	var guess: Dictionary = args.get("guess", {"g": clampf(snappedf(m.growth, 0.01), -0.1, 0.4), "m": clampf(snappedf(maxf(m.net_margin, 0.03), 0.01), 0.01, 0.3), "x": 15.0})
	args.guess = guess
	var out := Kit.vbox(8)
	var calc := func():
		Kit.clear(out)
		var fair := worth_today(m, guess.g, guess.m, guess.x)
		var gap: float = fair / m.price - 1.0
		out.add_child(Leader.make("Your fair price today", Fmt.price(fair), Kit.INK, true, 20))
		out.add_child(Leader.make("Market price", Fmt.price(m.price), Kit.INK, false, 18))
		var g := Gauge.new()
		g.fair = fair
		g.price = m.price
		out.add_child(g)
		var say := ""
		if gap > 0.25:
			say = "By your numbers it sells %s below what it's worth. That gap is your margin of safety. How sure are you about the numbers?" % Fmt.pct(1.0 - m.price / fair)
		elif gap > 0.0:
			say = "Slightly cheap by your numbers, but not much room for being wrong."
		else:
			say = "By your numbers you'd be overpaying by %s. Pass, or explain what the market sees that you don't." % Fmt.pct(m.price / fair - 1.0)
		out.add_child(Kit.speech("bull" if gap > 0.25 else "bear", "happy" if gap > 0.25 else "calm", say, 16))
	for s in [["g", "Sales growth each year", -0.15, 0.45, 0.01, "Last year: %s" % Fmt.signed_pct(m.growth, 1)], ["m", "Net profit margin in year five", 0.01, 0.35, 0.01, "Last year: %s" % Fmt.pct(m.net_margin, 1)], ["x", "P/E others will pay in year five", 5.0, 35.0, 1.0, "The street's middle today: %s" % Fmt.ratio(Analysis.street_pe(App.market))]]:
		var line := Leader.make(s[1], "", Kit.INK, true, 16)
		var sl := HSlider.new()
		sl.min_value = s[2]
		sl.max_value = s[3]
		sl.step = s[4]
		sl.value = guess[s[0]]
		sl.custom_minimum_size.y = 34
		sl.accessibility_name = s[1]
		var put := func(v: float):
			guess[s[0]] = v
			line.set_right(Fmt.signed_pct(v) if s[0] == "g" else (Fmt.pct(v) if s[0] == "m" else "%d" % roundi(v)))
		put.call(sl.value)
		sl.value_changed.connect(func(v):
			put.call(v)
			App.quest("worth")
			calc.call())
		var box := Kit.vbox(0)
		box.add_child(line)
		box.add_child(sl)
		box.add_child(Kit.label(s[5], 14, Kit.INK_SOFT))
		a[1].add_child(box)
	_body.add_child(a[0])
	var o := Kit.card()
	o[1].add_child(out)
	_body.add_child(o[0])
	calc.call()

	var h := Kit.card(Kit.BUTTER)
	var need := implied_growth(m, guess.m, 15.0)
	h[1].add_child(Kit.label("What the market is betting on", 18, Kit.INK, "bold", true))
	h[1].add_child(Kit.label("At %s, with a P/E of 15 in year five and your margin, sales would have to grow about %s a year to earn you 9%%. Last year they grew %s." % [Fmt.price(m.price), Fmt.pct(need), Fmt.signed_pct(m.growth, 1)], 16, Kit.INK, "body", true))
	h[1].add_child(Kit.label("The sum: sales per share now, grown for five years, times margin, times P/E, then shrunk by 9% a year because money later is worth less than money now.", 15, Kit.INK_SOFT, "body", true))
	_body.add_child(h[0])


static func worth_today(m: Dictionary, growth: float, margin: float, multiple: float) -> float:
	var sales_ps: float = m.y.sales / m.y.shares
	return maxf(sales_ps * pow(1.0 + growth, 5) * margin * multiple / pow(1.0 + Biz.REQUIRED_RETURN, 5), 0.01)


static func implied_growth(m: Dictionary, margin: float, multiple: float) -> float:
	var sales_ps: float = m.y.sales / m.y.shares
	return pow(m.price * pow(1.0 + Biz.REQUIRED_RETURN, 5) / (sales_ps * margin * multiple), 0.2) - 1.0


class Gauge extends Control:
	## Two bars on one scale: your price and the market's.
	var fair := 1.0
	var price := 1.0
	func _init() -> void:
		custom_minimum_size = Vector2(0, 46)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var top := maxf(fair, price) * 1.02
		draw_style_box(Kit.box(Kit.up() if fair > price else Kit.down(), 4), Rect2(0, 4, maxf(fair / top * size.x, 4.0), 16))
		draw_style_box(Kit.box(Kit.PLUM_LIGHT, 4), Rect2(0, 26, maxf(price / top * size.x, 4.0), 16))
