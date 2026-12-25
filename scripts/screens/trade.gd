class_name Trade
## Buy and sell tickets. Buying asks for a reason and checks it on the spot.

static func buy(main: Main, id: int) -> void:
	App.set_speed(0)
	var market := App.market
	var book := App.book
	var price := market.price(id)
	var top := book.max_shares(id)
	var name: String = App.book.title(id)
	if top < 1:
		var c0 := main.open_sheet("Not enough cash")
		c0.add_child(Kit.speech("bear", "calm", "One share costs %s and you have %s. Sell something first, or wait for a dividend." % [Fmt.price(price), Fmt.price(book.s.cash)]))
		return
	if book.locked(id) > 0:
		main.open_sheet("Nobody is selling").add_child(Kit.speech("bear", "calm", "%s has risen as far as the exchange allows in one day. At this price nobody wants to sell. Try again tomorrow." % name))
		return
	var live := market is LiveMarket
	var shut: bool = live and not market.is_trading(id, App.clock())
	var m := {} if id < 0 else Analysis.measure(market.s.companies[id], price)
	var st := {"n": clampi(int(book.worth() * 0.12 / price), 1, top), "reason": "", "stop": 0.0, "checks": []}
	var go := Kit.button("Buy", "primary")
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := main.open_sheet("Buy %s" % name, true, go)

	# how many
	var a := Kit.card(Kit.CARD, 14, 6)
	var count := Kit.label("", 24, Kit.INK, "num")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider := HSlider.new()
	slider.min_value = 1
	slider.max_value = maxi(top, 2)
	slider.value = st.n
	slider.custom_minimum_size.y = 34
	slider.accessibility_name = "Number of shares"
	slider.editable = top > 1
	var row := Kit.hbox(8)
	row.add_child(Kit.icon_button("minus", "plain", "One fewer", func(): slider.value -= 1))
	row.add_child(count)
	row.add_child(Kit.icon_button("plus", "plain", "One more", func(): slider.value += 1))
	a[1].add_child(row)
	a[1].add_child(slider)
	var cost := Leader.make("Cost", "")
	var fee := Leader.make("Taxes and charges", "")
	var split := Kit.label("", 14, Kit.INK_SOFT, "num", true)
	var part := Leader.make("Share of all your money", "")
	var warn := Kit.label("", 15, Kit.down(), "semi", true)
	for x in [cost, fee, split, part, warn]:
		a[1].add_child(x)
	col.add_child(a[0])
	if shut:
		col.add_child(Kit.speech("bear", "calm", "The exchange is shut. Your order will wait and fill at the next opening price, which may be higher or lower than this."))

	# reason
	var why := Kit.vbox(8)
	var facts := Kit.vbox(8)
	var stops := Kit.vbox(8)
	var stop_text := Kit.label("", 15, Kit.INK, "body", true)

	var check := func():
		if id >= 0 and st.reason != "":
			st.checks = Analysis.check_reason(st.reason, m, market, id, st.stop > 0.0)
			Kit.clear(facts)
			var ok: int = st.checks.filter(func(x): return x.ok).size()
			var f := Kit.card(Kit.MINT if ok >= 2 else Kit.ROSE, 14, 9)
			var head: String = "Just a hunch" if st.reason == "hunch" else "%d of %d facts back you up" % [ok, st.checks.size()]
			f[1].add_child(Kit.label(head, 18, Kit.INK, "bold", true))
			for x in st.checks:
				var v := Kit.vbox(0)
				v.add_child(Kit.label(x.text, 16, Kit.INK, "semi", true))
				if not x.ok:
					v.add_child(Kit.label(x.why, 15, Kit.INK, "body", true))
				var r := Kit.hbox(9)
				var i := Kit.icon("check-circle" if x.ok else "x-circle", 21, Kit.up() if x.ok else Kit.down())
				i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				r.add_child(i)
				r.add_child(v)
				f[1].add_child(r)
			facts.add_child(f[0])
	var paint := func():
		var total: float = st.n * price
		count.text = "%d share%s" % [st.n, "" if st.n == 1 else "s"]
		cost.set_right(Fmt.price(total))
		fee.set_right(Fmt.price(App.book.fee(id, st.n, false)))
		split.text = _parts(total, st.n, false, id < 0)
		split.visible = split.text != ""
		var w: float = (book.shares(id) * price + total) / book.worth()
		part.set_right(Fmt.pct(w), Kit.down() if w > 0.25 and id >= 0 else Kit.INK)
		warn.visible = w > 0.25 and id >= 0
		warn.text = "More than a quarter of your money in one company. If you are wrong, it will hurt."
		go.text = ("Order %d for about %s" if shut else "Buy %d for %s") % [st.n, Fmt.price(total + App.book.fee(id, st.n, false))]
		go.disabled = id >= 0 and st.reason == ""
		if go.disabled:
			go.text = "Pick a reason to buy"
		if st.stop > 0.0:
			var at: float = price * (1.0 - st.stop)
			stop_text.text = "Sells everything if the price touches %s. Your loss would be about %s, or %s of all your money." % [Fmt.price(at), Fmt.cash(total * st.stop), Fmt.pct(total * st.stop / book.worth(), 1)]
		else:
			stop_text.text = "No automatic exit. Fine for a long-term owner, risky for a trader."
	slider.value_changed.connect(func(v):
		st.n = clampi(int(v), 1, top)
		paint.call())

	if id >= 0:
		why.add_child(Kit.label("Why are you buying?", 18, Kit.INK, "bold", true))
		var chips := GridContainer.new()
		chips.columns = 2
		chips.add_theme_constant_override("h_separation", 8)
		chips.add_theme_constant_override("v_separation", 8)
		for k in Analysis.REASONS:
			var info: Dictionary = Analysis.REASONS[k]
			var b := Kit.button(info.short, "plain", info.icon)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.tooltip_text = info.name
			b.set_meta("key", k)
			b.add_theme_font_size_override("font_size", 15)
			b.add_theme_constant_override("icon_max_width", 18)
			b.pressed.connect(func():
				st.reason = k
				for o in chips.get_children():
					Kit.paint_button(o, "dark" if o.get_meta("key") == k else "plain")
				check.call()
				paint.call())
			chips.add_child(b)
		why.add_child(chips)
		col.add_child(why)
		col.add_child(facts)
		stops.add_child(Kit.label("Stop-loss", 18, Kit.INK, "bold"))
		stops.add_child(Kit.tabs([["0", "None"], ["0.1", "%s10%%" % Fmt.MINUS], ["0.15", "%s15%%" % Fmt.MINUS], ["0.25", "%s25%%" % Fmt.MINUS]], "0", func(k):
			st.stop = float(k)
			check.call()
			paint.call(), true))
		stops.add_child(stop_text)
		col.add_child(stops)
	paint.call()
	go.pressed.connect(func():
		if live:
			_tell(main, App.order({"id": id, "side": "buy", "n": st.n, "reason": "fund" if id < 0 else st.reason, "checks": st.checks, "stop": st.stop}), "Bought %d %s" % [st.n, name])
			return
		var stop: float = price * (1.0 - st.stop) if st.stop > 0.0 else 0.0
		if App.buy(id, st.n, "fund" if id < 0 else st.reason, st.checks, stop, 0.0):
			main.close_sheet()
			main.toast("Bought %d %s at %s" % [st.n, name, Fmt.price(price)], "good"))


## What became of an order on a live market.
static func _tell(main: Main, got: String, done: String) -> void:
	main.close_sheet()
	match got:
		"filled": main.toast(done, "good")
		"waiting": main.toast("Order placed. It fills when the exchange opens.", "good")
		_: main.toast("The order was refused. The price may have moved past your cash.", "bad")


static func _parts(total: float, n: int, selling: bool, fund: bool) -> String:
	return ", ".join(Exchange.costs(total, n, selling, fund).filter(func(x): return x[1] >= 0.005).map(func(x): return "%s %s" % [x[0], Fmt.price(x[1])]))


static func sell(main: Main, id: int) -> void:
	App.set_speed(0)
	var book := App.book
	if book.locked(id) < 0:
		main.open_sheet("Nobody is buying").add_child(Kit.speech("bear", "worried", "%s has fallen as far as the exchange allows in one day. At this price nobody wants to buy. You are stuck until it opens up." % book.title(id)))
		return
	var live := App.market is LiveMarket
	var shut: bool = live and not App.market.is_trading(id, App.clock())
	var price := App.market.price(id)
	var have: int = book.shares(id) - (book.promised(id) if live else 0)
	if have < 1:
		main.toast("All your shares are already in waiting sell orders.", "bad")
		return
	var name: String = App.book.title(id)
	var h: Dictionary = book.s.holdings[id]
	var st := {"n": have}
	var go := Kit.button("Sell", "primary")
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := main.open_sheet("Sell %s" % name, true, go)
	var a := Kit.card(Kit.CARD, 14, 6)
	var count := Kit.label("", 24, Kit.INK, "num")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider := HSlider.new()
	slider.min_value = 1
	slider.max_value = maxi(have, 2)
	slider.value = have
	slider.editable = have > 1
	slider.custom_minimum_size.y = 34
	slider.accessibility_name = "Number of shares"
	var row := Kit.hbox(8)
	row.add_child(Kit.icon_button("minus", "plain", "One fewer", func(): slider.value -= 1))
	row.add_child(count)
	row.add_child(Kit.icon_button("plus", "plain", "One more", func(): slider.value += 1))
	a[1].add_child(row)
	a[1].add_child(slider)
	var get_line := Leader.make("You get, after charges", "")
	var gain_line := Leader.make("Gain or loss", "")
	a[1].add_child(Leader.make("You paid, on average", Fmt.price(h.cost)))
	a[1].add_child(Leader.make("Price now", Fmt.price(price)))
	a[1].add_child(get_line)
	a[1].add_child(gain_line)
	var split := Kit.label("", 14, Kit.INK_SOFT, "num", true)
	a[1].add_child(split)
	col.add_child(a[0])
	if shut:
		col.add_child(Kit.speech("bear", "calm", "The exchange is shut. Your order will wait and fill at the next opening price, which may be higher or lower than this."))
	var paint := func():
		var total: float = st.n * price
		var f := minf(book.fee(id, st.n, true), total)
		var gain: float = st.n * (price - h.cost) - f
		count.text = "%d of %d" % [st.n, have]
		get_line.set_right(Fmt.price(total - f))
		split.text = _parts(total, st.n, true, id < 0)
		gain_line.set_right("%s (%s)" % [Fmt.signed_cash(gain), Fmt.signed_pct(price / h.cost - 1.0, 1)], Kit.tone(gain))
		go.text = ("Order: sell %d for about %s" if shut else "Sell %d for %s") % [st.n, Fmt.price(total - f)]
	slider.value_changed.connect(func(v):
		st.n = clampi(int(v), 1, have)
		paint.call())
	paint.call()
	if id >= 0 and not App.market.s.companies[id].bust:
		var last := {}
		for j in book.s.journal:
			if j.id == id:
				last = j
		if not last.is_empty() and last.reason != "hunch":
			var m := Analysis.measure(App.market.s.companies[id], price)
			var now := Analysis.check_reason(last.reason, m, App.market, id, h.stop > 0.0)
			var ok := now.filter(func(x): return x.ok).size()
			var c := Kit.card(Kit.MINT if ok >= 2 else Kit.ROSE, 14, 8)
			c[1].add_child(Kit.label("You bought because: %s" % String(Analysis.REASONS[last.reason].name).to_lower(), 17, Kit.INK, "bold", true))
			c[1].add_child(Kit.label("Then, %d of %d facts agreed. Today, %d do." % [last.passed, last.checks.size(), ok], 16, Kit.INK, "body", true))
			for x in now:
				c[1].add_child(Kit.bullet("check-circle" if x.ok else "x-circle", Kit.up() if x.ok else Kit.down(), x.text))
			c[1].add_child(Kit.label("If the reason still holds, a falling price alone is no reason to sell." if ok >= 2 else "The reason you bought has gone. That is a good reason to sell, at a gain or a loss.", 16, Kit.INK, "semi", true))
			col.add_child(c[0])
	go.pressed.connect(func():
		if live:
			_tell(main, App.order({"id": id, "side": "sell", "n": st.n, "reason": "", "checks": [], "stop": 0.0}), "Sold %d %s" % [st.n, name])
			return
		if App.sell(id, st.n):
			main.close_sheet()
			main.toast("Sold %d %s at %s" % [st.n, name, Fmt.price(price)], "good"))
