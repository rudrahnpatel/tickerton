class_name PortfolioScreen
extends Screen

var _lines: Charts.Lines
var _col: VBoxContainer
var _n := -1
var _at := 0


func build() -> void:
	_col = page(860)
	_fill()


func tick() -> void:
	if App.book.s.holdings.size() != _n:
		_fill()
		return
	_series()
	if App.market.is_live():
		if Time.get_ticks_msec() - _at > 20000:  # prices arrive one by one
			_fill()
	elif App.market.day() % 5 == 0:
		_fill()


func refresh() -> void:
	_fill()


func _series() -> void:
	if not is_instance_valid(_lines):
		return
	var fund := App.book.fund_track()
	var scaled := PackedFloat32Array()
	for v in fund:
		scaled.append(v / fund[0] * Exchange.now.start)
	_lines.series = [{"name": "You", "color": Charts.C_YOU, "values": App.book.s.worth}, {"name": App.book.title(-1), "color": Charts.C_SLOW, "values": scaled}]
	_lines.queue_redraw()


func _fill() -> void:
	Kit.clear(_col)
	var book := App.book
	_n = book.s.holdings.size()
	_at = Time.get_ticks_msec()
	_col.add_child(Kit.sign_text("Portfolio", 26))
	var a := Kit.card(Kit.CARD, 14, 8)
	_lines = Charts.Lines.new()
	_lines.baseline = Exchange.now.start
	_lines.custom_minimum_size.y = 210
	a[1].add_child(_lines)
	a[1].add_child(Kit.label("What %s has become %s, against the same money in the fund." % [Fmt.cash(Exchange.now.start), "this season" if not App.market.is_live() else App.market.date_text()], 14, Kit.INK_SOFT, "body", true))
	_col.add_child(a[0])
	_series()

	var worth := book.worth()
	var ids: Array = book.s.holdings.keys()
	ids.sort_custom(func(x, y): return book.weight(x) > book.weight(y))
	_col.add_child(Kit.sign_text("What you own", 20))
	if ids.is_empty():
		var e := Kit.card()
		e[1].add_child(Kit.speech("bull", "happy", "Nothing yet! Walk down the street, find a business you understand, and check its numbers."))
		e[1].add_child(Kit.button("Go to town", "primary", "buildings", func(): main.show_screen("town")))
		_col.add_child(e[0])
	for id in ids:
		_col.add_child(_holding(id, worth))
	if App.market.is_live() and not book.s.orders.is_empty():
		_col.add_child(Kit.sign_text("Waiting for the opening bell", 20))
		for i in book.s.orders.size():
			_col.add_child(_waiting(i))
	var c := Kit.card(Kit.CARD, 14, 2)
	c[1].add_child(Leader.make("Cash", "%s (%s)" % [Fmt.cash(book.s.cash), Fmt.pct(book.s.cash / worth)], Kit.INK, true, 17))
	c[1].add_child(Leader.make("Dividends received", Fmt.price(book.s.dividends)))
	c[1].add_child(Leader.make("Interest received", Fmt.price(book.s.interest)))
	c[1].add_child(Leader.make("Fees and charges paid", Fmt.price(book.s.fees)))
	var tax: float = Exchange.tax(book.s.sales).tax
	if tax > 0.0:
		c[1].add_child(Leader.make("Tax due if this were real, roughly", Fmt.cash(tax)))
	_col.add_child(c[0])
	if App.market.is_live() and not book.s.journal.is_empty():
		_col.add_child(Kit.button("Report card so far", "plain", "notebook", func(): main.show_screen("review")))

	if not book.s.journal.is_empty():
		_col.add_child(Kit.sign_text("Decision journal", 20))
		_col.add_child(Kit.label("Why you bought, what the facts said, and how it is going.", 16, Kit.INK, "body", true))
		var js: Array = book.s.journal.duplicate()
		js.reverse()
		for j in js.slice(0, 12):
			_col.add_child(entry(j, main))


func _waiting(i: int) -> Control:
	var o: Dictionary = App.book.s.orders[i]
	var c := Kit.card(Kit.BUTTER, 12, 4)
	var row := Kit.hbox(10)
	row.add_child(Kit.badge(o.id, 40))
	row.add_child(Kit.label("%s %d %s at the next opening price" % ["Buy" if o.side == "buy" else "Sell", o.n, App.book.title(o.id)], 16, Kit.INK, "semi", true))
	row.add_child(Kit.button("Cancel", "plain", "", func():
		App.book.cancel(i)
		App.touch()
		App.save_game()
		_fill()))
	c[1].add_child(row)
	return c[0]


func _holding(id: int, worth: float) -> Control:
	var h: Dictionary = App.book.s.holdings[id]
	var p := App.market.price(id)
	var r: float = p / h.cost - 1.0
	var t := Kit.tap_card(func(): main.show_screen("company", {"id": id, "tab": "chart"}), Kit.CARD, 12)
	var row := Kit.hbox(11)
	row.add_child(Kit.badge(id, 50))
	var v := Kit.vbox(4)
	var top := Kit.hbox(6)
	top.add_child(Kit.label(App.book.title(id), 17, Kit.INK, "bold", true))
	top.add_child(Kit.label(Fmt.cash(h.shares * p), 17, Kit.INK, "num"))
	v.add_child(top)
	v.add_child(AcademyScreen.Progress.make(h.shares * p / worth, Kit.PLUM_LIGHT, Kit.PAPER, 9))
	var low := Kit.hbox(6)
	low.add_child(Kit.label("%d shares, %s of your money" % [h.shares, Fmt.pct(h.shares * p / worth)], 14, Kit.INK_SOFT, "num", true))
	low.add_child(Kit.label("%s %s" % ["\u25b2" if r >= 0.0 else "\u25bc", Fmt.signed_pct(r, 1)], 15, Kit.tone(r), "num"))
	v.add_child(low)
	if h.stop > 0.0:
		v.add_child(Kit.label("Stop-loss at %s" % Fmt.price(h.stop), 14, Kit.down(), "semi"))
	row.add_child(v)
	t[1].add_child(row)
	return t[0]


static func entry(j: Dictionary, _main: Main, tag: String = "") -> Control:
	var r := App.book.entry_return(j)
	var c := Kit.card(Kit.CARD, 13, 4)
	var top := Kit.hbox(8)
	top.add_child(Kit.badge(j.id, 38))
	var v := Kit.vbox(0)
	v.add_child(Kit.label(App.book.title(j.id), 17, Kit.INK, "bold", true))
	var why: String = "A bit of everything" if j.reason == "fund" else Analysis.REASONS[j.reason].name
	v.add_child(Kit.label(why, 15, Kit.INK, "body", true))
	top.add_child(v)
	var e := Kit.vbox(0)
	e.size_flags_horizontal = Control.SIZE_SHRINK_END
	var rl := Kit.label(Fmt.signed_pct(r, 1), 17, Kit.tone(r), "num")
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	e.add_child(rl)
	if tag != "":
		var good := tag in ["Earned it", "Unlucky"]
		e.add_child(Kit.chip(tag, Kit.MINT if good else Kit.ROSE, Kit.INK))
	else:
		var s := Kit.label("sold" if j.sold >= j.n else "held", 14, Kit.INK_SOFT)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		e.add_child(s)
	top.add_child(e)
	c[1].add_child(top)
	if not j.checks.is_empty() and j.reason != "hunch":
		c[1].add_child(Kit.label("%d of %d facts backed this up when you bought." % [j.passed, j.checks.size()], 14, Kit.INK_SOFT, "body", true))
	elif j.reason == "hunch":
		c[1].add_child(Kit.label("No evidence recorded.", 14, Kit.INK_SOFT, "body", true))
	return c[0]
