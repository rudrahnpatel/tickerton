extends Node
## Plays the real game through its real screens and checks the rules hold.
## godot --headless res://tests/play.tscn -- lessons|games|season <from> <to>|screens <0-2>|live <nse|bse|us>|real <nse|bse|us>
var main: Main
var fails := 0
var checks := 0

func _ready() -> void:
	OS.low_processor_usage_mode = false
	seed(11)
	App.erase_everything()
	App.set_season(Market.start(99, 1), null)
	App.profile.intro = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var what: String = OS.get_cmdline_user_args()[0]
	await call(what)
	print("%s: %d checks, %d failed" % [what, checks, fails])
	get_tree().quit()

func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)

func buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b): return not b.disabled)

func frames(n: int = 1) -> void:
	for i in n:
		await get_tree().process_frame

func press_foot(s: Node) -> void:
	buttons(s)[-1 if buttons(s).size() == 1 else 0].pressed.emit()

# --- every lesson: one wrong answer to each question first, then all correct

func lessons() -> void:
	for id in Lessons.ALL:
		main.show_screen("lesson", {"id": id})
		var s: LessonScreen = main.current
		var missed := {}
		var guard := 0
		while not s._over and guard < 80:
			guard += 1
			var st: Dictionary = s._step
			var wrong: bool = st.t in ["pick", "tap", "slide"] and not missed.has(st)
			missed[st] = true
			match st.t:
				"pick":
					ok(st.a >= 0 and st.a < st.opts.size(), "%s: answer index" % id)
					ok(st.get("why", "") != "", "%s: missing why" % id)
					var opts := s._body.get_children().filter(func(c): return c is Button)
					opts[(st.a + 1) % st.opts.size() if wrong else st.a].pressed.emit()
				"tap":
					ok(st.a < st.rows.size(), "%s: tap index" % id)
					buttons(s._body)[(st.a + 1) % st.rows.size() if wrong else st.a].pressed.emit()
				"slide":
					var sl: HSlider = s._body.find_children("*", "HSlider", true, false)[0]
					ok(absf(sl.value - st.a) > st.tol, "%s: slider starts on the answer" % id)
					if not wrong:
						sl.value = st.a
						ok(absf(sl.value - st.a) <= st.tol, "%s: slider can't reach %s" % [id, st.a])
					buttons(s._foot)[0].pressed.emit()
				"order":
					for it in st.items:
						for b in s._body.get_children():
							if b is Button and b.accessibility_name == it:
								b.pressed.emit()
				"match":
					var cols: Node = s._body.get_child(1)
					for i in st.pairs.size():
						for side in 2:
							for b in cols.get_child(side).get_children():
								if b.get_meta("i") == i:
									b.pressed.emit()
			ok(buttons(s._foot).size() > 0, "%s: no way forward after %s" % [id, st.t])
			buttons(s._foot)[0].pressed.emit()
			await frames()
		ok(s._over, "%s did not finish" % id)
		ok(App.profile.lessons.has(id), "%s not recorded" % id)
	ok(AcademyScreen.next_lesson() == "", "all lessons done")

# --- mini games

func games() -> void:
	for round_no in 6:
		main.show_screen("duel")
		var d: DuelGame = main.current
		var n := 0
		while d.lives > 0 and n < 25:
			var best := 0 if d._pair[0].deal > d._pair[1].deal else 1
			ok(d._pair[best].type in DuelGame.GOOD, "duel: better deal is a %s" % d._pair[best].type)
			d._choose(best if n < 6 else 1 - best)
			buttons(d.foot)[0].pressed.emit()
			await frames()
			n += 1
		ok(d.score == 6, "duel score %d" % d.score)
		main.show_screen("flags")
		var f: FlagsGame = main.current
		n = 0
		while f.lives > 0 and n < 30:
			var want: String = "" if f._bad == "" else FlagsGame.CASES[f._bad].line
			if n >= 8:
				want = "Sales"
			var hit: Array = buttons(f.body).filter(func(b): return b.accessibility_name.begins_with(want + ",")) if want != "" else buttons(f.foot)
			ok(hit.size() == 1, "flags: line '%s' shown %d times" % [want, hit.size()])
			hit[0].pressed.emit()
			buttons(f.foot)[0].pressed.emit()
			await frames()
			n += 1
		ok(f.score == 8, "flags score %d" % f.score)
		main.show_screen("guess")
		var g: GuessGame = main.current
		for i in 5:
			var sl: HSlider = g.body.find_children("*", "HSlider", true, false)[0]
			sl.value = g._fair
			buttons(g.foot)[0].pressed.emit()
			buttons(g.foot)[0].pressed.emit()
			await frames()
		ok(g.score == 500, "guess score %d" % g.score)
		main.show_screen("runner")
		var r: RunnerGame = main.current
		while not r._done:
			if randf() < 0.2:
				r._trade()
			ok(r._cash >= -0.01, "runner cash %f" % r._cash)
			r._step()
		await frames(2)
	ok(App.profile.quests.has("duel") and App.profile.quests.has("flags"), "practice quests")

# --- seasons with random trading, a reload half way, and the report card

func season() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[1])
	var to := int(a[2])
	for sd in range(from, to + 1):
		App.new_season(sd * 31)
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var reload_at := rng.randi_range(100, 600)
		while not App.market.is_over():
			App.advance()
			while main.sheet_open():
				main.close_sheet()
			var b := App.book
			if rng.randf() < 0.05:
				var id := rng.randi_range(-1, 11)
				var top := b.max_shares(id)
				if b.locked(id) > 0:
					ok(not App.buy(id, 1, "hunch", [], 0.0, 0.0), "bought at the upper limit")
				elif top > 0 and (id < 0 or not App.market.s.companies[id].bust):
					var why: String = Analysis.REASONS.keys()[rng.randi() % 7]
					var ch := [] if id < 0 else Analysis.check_reason(why, Analysis.measure(App.market.s.companies[id], App.market.price(id)), App.market, id, false)
					var before := b.worth()
					ok(App.buy(id, rng.randi_range(1, top), "fund" if id < 0 else why, ch, App.market.price(id) * 0.85 if rng.randf() < 0.4 else 0.0, 0.0), "buy refused")
					ok(b.worth() <= before and b.worth() > before * 0.99 - 1.0, "buying changed worth by more than the fee")
			if rng.randf() < 0.04 and not b.s.holdings.is_empty():
				var id: int = b.s.holdings.keys()[rng.randi() % b.s.holdings.size()]
				ok(App.sell(id, rng.randi_range(1, b.shares(id))) == (b.locked(id) >= 0), "sell refused, or sold at the lower limit")
			ok(b.s.cash >= -0.01 and is_finite(b.worth()), "cash %f" % b.s.cash)
			for j in b.s.journal:
				if j.sold > j.n:
					ok(false, "sold more than bought")
			if App.market.day() == reload_at:
				_check_reload()
		main.show_screen("review")
		await frames(2)
		ok(main.current is ReviewScreen, "review opens")
		var g := Review.grade(App.market, App.book)
		ok(is_finite(g.total) and g.total >= 0.0 and g.total <= 100.0, "grade %s" % g.total)
		main.show_screen("town")
		ok(main.current is ReviewScreen, "a finished season stays on the report card")
	ok(App.profile.seasons.size() == to - from + 1, "%d seasons recorded" % App.profile.seasons.size())

## Save, load, and make sure the same future follows.
func _check_reload() -> void:
	App.save_game()
	var f := FileAccess.open(App.SAVE_PATH, FileAccess.READ)
	var d: Dictionary = f.get_var()
	var twin := Market.restore(d.places.town.market, d.places.town.rng)
	var other := Market.restore(App.market.s.duplicate(true), App.market.rng.state)
	for i in mini(100, Market.SEASON_DAYS - App.market.day()):
		twin.step_day()
		other.step_day()
	var same := true
	for id in 12:
		same = same and is_equal_approx(twin.price(id), other.price(id))
	ok(same, "prices differ after a reload")
	var worth := App.book.worth()
	var xp: int = App.profile.xp
	App.load_game()
	ok(is_equal_approx(App.book.worth(), worth) and App.profile.xp == xp, "money or XP changed after a reload")

# --- the live markets, on made-up answers

func texts(n: Node, out: Array) -> Array:
	if n is Label or n is Button:
		out.append(n.text)
	for c in n.get_children():
		texts(c, out)
	return out

func plain(what: String, india: bool) -> void:
	for t in texts(main, []):
		if t.begins_with("Crores of rupees"):
			continue  # the one place that explains a crore in millions
		if india and (t.contains("$") or t.contains("dollar") or t.contains("million") or t.contains(" cents")):
			ok(false, "%s says: %s" % [what, t])
		if t.to_lower().contains("nan") and not t.to_lower().contains("finan") or t.contains("inf ") or t.contains("%s") or t.contains("%d"):
			ok(false, "%s shows a broken number: %s" % [what, t])
	checks += 1

func live() -> void:
	for key in [OS.get_cmdline_user_args()[1]]:
		var india: bool = key != "us"
		FakeWorld.join(key, true)
		ok(App.place == key and App.market.is_live() and App.market.s.companies.size() == Roster.companies(key).size(), key + " opened")
		for w in [false, true]:
			main.wide = w
			main._build()
			main.show_screen("town")
			await frames(2)
			var switcher: Array = buttons(main.current).filter(func(b): return b.tooltip_text == "Choose a market")
			ok(switcher.size() == 1 and switcher[0].get_index() == switcher[0].get_parent().get_child_count() - 1, key + " market button is on top")
			for id in 2:
				main.show_screen("company", {"id": id})
				await frames(2)
				var head: Array = main.current.find_children("*", "Label", true, false).filter(func(l): return l.text == Companies.now[id].name)
				ok(head.size() > 0 and head[0].size.x > 60.0 and head[0].size.y > 14.0, "%s name of %d is visible" % [key, id])
				ok(main.current._price.get_global_rect().end.x <= main.current.get_global_rect().end.x + 1.0, "%s price of %d fits the screen" % [key, id])
			for n in ["town", "portfolio", "academy", "practice", "duel", "guess", "runner"]:
				main.show_screen(n)
				await frames(2)
				plain("%s %s" % [key, n], india)
			for id in range(-1, App.market.s.companies.size()):
				for tab in CompanyScreen.TABS:
					main.show_screen("company", {"id": id, "tab": tab[0]})
					await frames()
					plain("%s company %d %s" % [key, id, tab[0]], india)
				for sheet in ["balance", "cash"]:
					main.show_screen("company", {"id": id, "tab": "reports", "sheet": sheet, "line": "equity"})
					plain("%s company %d %s" % [key, id, sheet], india)
			main.current._exit_tree()
			MarketPick.open(main)
			await frames()
			main.close_sheet()
			MarketPick.rules(main)
			await frames()
			plain(key + " rules", india)
			main.close_sheet()
		# through the tickets, first open, then shut
		for id in [-1, 0, 3]:
			await _ticket(id, "Buy ")
			ok(App.book.shares(id) > 0, "%s bought %d" % [key, id])
		FakeWorld.prices(key, false)
		var had: int = App.book.shares(0)
		await _ticket(4, "Order ")
		ok(App.book.shares(4) == 0 and App.book.s.orders.size() == 1, key + " buy waits while shut")
		Trade.sell(main, 0)
		await frames()
		for b in buttons(main._sheets):
			if b.text.begins_with("Order: sell"):
				b.pressed.emit()
		ok(App.book.shares(0) == had and App.book.s.orders.size() == 2, key + " sale waits while shut")
		for n in ["portfolio", "review"]:
			main.show_screen(n)
			await frames(2)
			plain("%s %s" % [key, n], india)
			ok(main.screen_name == n, "%s shows %s" % [key, n])
		App.toggle_play()
		ok(App.speed == 0, "real time cannot be hurried")
		var worth := App.book.worth()
		App.save_game()
		App.load_game()
		ok(App.place == key and is_equal_approx(App.book.worth(), worth), key + " survives a restart")
	ok(App.places.size() == 2, "town and live account side by side")
	ok(App.enter("town") and App.market.s.companies.size() == 12 and Companies.now == Companies.LIST, "back to the town")
	main.show_screen("town")
	App.advance()
	App.feed._queue.clear()

func _ticket(id: int, starts: String) -> void:
	Trade.buy(main, id)
	for b in buttons(main._sheets):
		if b.has_meta("key"):
			b.pressed.emit()
	await frames()
	var go: Array = buttons(main._sheets).filter(func(b): return b.text.begins_with(starts))
	ok(go.size() == 1, "%s button for %d" % [starts, id])
	if go.size() == 1:
		go[0].pressed.emit()
	ok(not main.sheet_open(), "ticket closed")

# --- the real thing: opens a market over the network. Not part of tools/test.sh.

func real() -> void:
	var a := OS.get_cmdline_user_args()
	var key := a[1]
	var env := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
	App.feed.prepare = func(r: HTTPRequest):
		if env != "":
			r.set_https_proxy(env.get_slice(":", 0), int(env.get_slice(":", 1)))
		var ca := OS.get_environment("SSL_CERT_FILE")
		if ca != "":
			var chain := X509Certificate.new()
			chain.load(ca)
			r.set_tls_options(TLSOptions.client(chain))
	var t := Time.get_ticks_msec()
	var end := [""]
	App.joined.connect(func(_k): end[0] = "opened")
	App.join_failed.connect(func(why): end[0] = "failed: " + why)
	App.join(key)
	while end[0] == "" and Time.get_ticks_msec() - t < 100000:
		await frames()
	print("%s: %s after %.0f s" % [key, end[0], (Time.get_ticks_msec() - t) / 1000.0])
	if end[0] != "opened":
		return
	var m: LiveMarket = App.market
	print("companies %d, still missing %s, status %s" % [m.s.companies.size(), m.missing().map(func(x): return x.ticker), m.status(App.clock(), "")])
	print("fund %s, %d days" % [Fmt.price(m.price(-1)), m.s.fund.size()])
	for c in m.s.companies:
		var x := Analysis.measure(c, m.price(c.id))
		var last: Dictionary = c.years[-1].get("ttm", c.years[-1])
		print("  %-14s %10s  days %d%s  profit to %s  P/E %s  cap %s" % [Companies.now[c.id].name, Fmt.price(x.price), c.c.size(), " (older from NSE)" if c.get("grafted", false) else "", last.date, Fmt.ratio(x.pe), Fmt.money_m(x.cap)])
	print("order: ", App.order({"id": 0, "side": "buy", "n": 2, "reason": "hunch", "checks": [], "stop": 0.0}))

# --- open everything everywhere

func screens() -> void:
	for wide_size in [[Vector2i(400, 860), Vector2i(360, 640), Vector2i(1280, 800)][int(OS.get_cmdline_user_args()[1])]]:
		main.wide = wide_size.x > 820
		main._build()
		for d in 130:
			App.advance()
		for id in range(-1, 12):
			for tab in CompanyScreen.TABS:
				main.show_screen("company", {"id": id, "tab": tab[0]})
				await frames()
				if id >= 0 and tab[0] == "reports":
					for sheet in {"income": Explain.INCOME, "balance": Explain.BALANCE, "cash": Explain.CASHFLOW}:
						for line in {"income": Explain.INCOME, "balance": Explain.BALANCE, "cash": Explain.CASHFLOW}[sheet]:
							main.show_screen("company", {"id": id, "tab": "reports", "sheet": sheet, "line": line[0]})
				if id >= 0 and tab[0] == "checkup":
					for g in Explain.MEASURES:
						for it in g.items:
							main.show_screen("company", {"id": id, "tab": "checkup", "test": it.k})
			if id < 0 or not App.market.s.companies[id].bust:
				App.book.s.cash = 5000.0
				Trade.buy(main, id)
				for b in buttons(main._sheets):
					if b.has_meta("key"):
						b.pressed.emit()
				await frames()
				var go: Array = buttons(main._sheets).filter(func(b): return b.text.begins_with("Buy "))
				ok(go.size() == 1, "buy button for %d" % id)
				if go.size() == 1:
					go[0].pressed.emit()
				ok(App.book.shares(id) > 0 and not main.sheet_open(), "bought %d through the ticket" % id)
				Trade.sell(main, id)
				await frames()
				main.close_sheet()
		for n in ["portfolio", "academy", "practice", "words", "duel", "flags", "runner", "guess", "town"]:
			main.show_screen(n)
			await frames(2)
			ok(main.screen_name == n, "opened %s" % n)
			main.go_back()
		Settings.open(main)
		await frames()
		main.go_back()
		ok(not main.sheet_open(), "back closes a sheet")
	for i in range(TitleScreen.BEATS.size()):
		main.show_screen("title")
