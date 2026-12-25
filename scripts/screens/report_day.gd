class_name ReportDay
## The pop-up at the end of each quarter: what the companies you own just said.

static func open(main: Main, q: int) -> void:
	Sfx.play("bell")
	var foot := Kit.hbox(10)
	var go := Kit.button("Carry on", "primary", "play", func():
		main.close_sheet()
		if App.time_allowed:
			App.set_speed(App.last_speed))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(Kit.button("Stay paused", "plain", "", main.close_sheet))
	foot.add_child(go)
	var col := main.open_sheet("Report day: %s" % App.market.quarter_name(q), true, foot)
	var held: Array = App.book.s.holdings.keys().filter(func(k): return k >= 0)
	var w: PackedFloat32Array = App.book.s.worth
	var was: float = w[maxi(w.size() - 1 - Biz.DAYS_Q, 0)]
	var fund := App.market.change(Market.FUND, Biz.DAYS_Q)
	col.add_child(Leader.make("You, this quarter", Fmt.signed_pct(w[-1] / was - 1.0, 1), Kit.tone(w[-1] - was), true, 18))
	col.add_child(Leader.make("Town fund", Fmt.signed_pct(fund, 1), Kit.tone(fund), true, 18))
	if held.is_empty():
		col.add_child(Kit.speech("bull", "calm", "All twelve companies just published results. You own none of them yet, so today is a good day to go and read a few."))
		var big := _surprises()
		if not big.is_empty():
			col.add_child(Kit.label("Biggest price moves this quarter", 17, Kit.INK, "bold"))
			for id in big:
				col.add_child(_line(main, id))
		return
	col.add_child(Kit.label("Your companies", 17, Kit.INK, "bold"))
	for id in held:
		col.add_child(_line(main, id))
	col.add_child(Kit.speech("bear", "calm", "Did anything change the reason you bought? If not, a price wobble is just weather."))


static func _surprises() -> Array:
	var ids := range(Companies.LIST.size())
	ids.sort_custom(func(a, b): return absf(App.market.change(a, 60)) > absf(App.market.change(b, 60)))
	return ids.slice(0, 3)


static func _line(main: Main, id: int) -> Control:
	var c: Dictionary = App.market.s.companies[id]
	var t := Kit.tap_card(func():
		main.close_sheet()
		main.show_screen("company", {"id": id, "tab": "reports"}))
	var row := Kit.hbox(11)
	row.add_child(Kit.badge(id, 46))
	var v := Kit.vbox(3)
	v.add_child(Kit.label(Companies.LIST[id].name, 17, Kit.INK, "bold"))
	if c.bust:
		v.add_child(Kit.label("Closed down. The shares are worthless.", 15, Kit.down(), "semi", true))
		row.add_child(v)
		t[1].add_child(row)
		return t[0]
	var now: Dictionary = c.reports[-1]
	var then: Dictionary = c.reports[-5]
	var sg: float = now.sales / then.sales - 1.0
	v.add_child(Leader.make("Sales, on a year ago", Fmt.signed_pct(sg, 1), Kit.tone(sg), false, 15))
	v.add_child(Leader.make("Profit", "%s, was %s" % [Fmt.money_m(now.ni), Fmt.money_m(then.ni)], Kit.tone(now.ni - then.ni), false, 15))
	v.add_child(Leader.make("Free cash", Fmt.money_m(now.fcf), Kit.INK if now.fcf >= 0.0 else Kit.down(), false, 15))
	var held := App.book.shares(id)
	if held > 0 and c.last_div > 0.0:
		v.add_child(Leader.make("Dividend to you", "+" + Fmt.price(c.last_div * held), Kit.up(), false, 15))
	row.add_child(v)
	t[1].add_child(row)
	return t[0]
