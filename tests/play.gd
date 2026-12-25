extends Node
## Plays the real game through its real screens and checks the rules hold.
## godot --headless res://tests/play.tscn -- lessons|games|season <from> <to>|screens <0-2>|live <nse|bse|us>|real <nse|bse|us>|cloud|opening|update|touch <a|b|rest>|layout <town|nse|bse|us> <lessons|screens>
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
	if what in ["touch", "layout"]:  # these need a real phone-sized window
		var size := Vector2i(400, 860) if OS.get_cmdline_user_args()[-1] != "small" else Vector2i(360, 640)
		get_window().size = size
		get_window().content_scale_size = size
		await frames(3)
		main._on_resize()
		ok(Vector2i(get_viewport().get_visible_rect().size) == size and not main.wide, "the window is a phone: %s" % get_viewport().get_visible_rect().size)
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
			ok(switcher.size() == 1 and switcher[0].get_index() > switcher[0].get_parent().get_child_count() - 3, key + " market button is on top")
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

# --- two devices and a stand-in for Google

var _google := ""

func _ask(path: String, body := PackedByteArray()) -> Dictionary:
	var r := HTTPRequest.new()
	add_child(r)
	r.request_raw(_google + path, [], HTTPClient.METHOD_POST if body.size() > 0 else HTTPClient.METHOD_GET, body)
	var got: Array = await r.request_completed
	r.queue_free()
	var d := JSON.new()  # quiet about pages that are not JSON
	return d.data if got[0] == OK and d.parse(got[3].get_string_from_utf8()) == OK and d.data is Dictionary else {}

func _until(what: Callable, secs: float = 6.0) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await get_tree().process_frame
	return what.call()

## Put this device away and pick up another, brand new one.
func _other_device(name: String) -> Dictionary:
	var kept := {"data": App.snapshot(), "device": App.device}
	App.cloud._forget()
	App.device = name
	App.profile = App._fresh_profile()
	App.places = {}
	App.market = null
	App.book = null
	main.show_screen("title")
	return kept

func _back_to(kept: Dictionary) -> void:
	App.cloud._forget()
	App.device = kept.device
	App.adopt(kept.data)

func _sign_in() -> bool:
	App.cloud.sign_in()
	return await _until(func(): return App.cloud.signed_in() and not App.cloud.busy)

func cloud() -> void:
	var port := randi_range(20000, 50000) + OS.get_process_id() % 999
	var pid := OS.create_process("python3", [ProjectSettings.globalize_path("res://tests/fake_google.py"), str(port)])
	_google = "http://127.0.0.1:%d" % port
	for i in 40:
		if (await _ask("/test/hello")).has("files"):
			break
		await get_tree().create_timer(0.1).timeout
	var c := App.cloud
	c.auth_url = _google + "/auth"
	c.token_url = _google + "/token"
	c.api = _google
	c.client_id = "desk"
	c.client_secret = "shh"
	c.open_browser = func(url: String):
		var r := HTTPRequest.new()
		add_child(r)
		r.request(url)
		await r.request_completed
		r.queue_free()

	# the phone: some lessons, XP and a season under way
	App.device = "phone"
	App.new_season(31)
	App.add_xp(100)
	App.profile.lessons = {"share": 3, "price": 1}
	App.profile.settings.calm = true
	for i in 30:
		App.advance()
	App.buy(-1, 3, "fund", [], 0.0, 0.0)
	var xp_phone: int = App.profile.xp
	var worth := App.book.worth()
	Settings.open(main)
	ok(await _sign_in(), "signs in: %s" % c.note)
	ok(c.who == "player@example.com" and c.synced_at > 0, "shows the account")
	await frames(3)
	plain("settings signed in", false)
	main.close_sheet()
	var st := await _ask("/test/stats")
	ok(st.files == 1.0 and st.wrong.is_empty(), "one file in Drive, every request correct: %s" % st)
	print("  save in Drive: %d bytes" % st.size)

	# a new computer: its untouched first season must not replace the real one
	var phone := _other_device("computer")
	App.add_xp(40)
	App.profile.lessons = {"price": 3, "cash": 2}
	App.profile.settings.sound = false
	ok(App.market.day() == 0 and App.places.town[2] == 1, "a fresh install starts untouched")
	ok(await _sign_in(), "computer signs in: %s" % c.note)
	ok(App.market.day() == 30 and App.book.shares(-1) == 3 and is_equal_approx(App.book.worth(), worth), "the phone's season arrived")
	ok(App.profile.xp == xp_phone + 40, "XP adds up: %d" % App.profile.xp)
	ok(App.profile.lessons == {"share": 3, "price": 3, "cash": 2}, "lessons join: %s" % App.profile.lessons)
	ok(not App.profile.settings.sound and not App.profile.settings.calm, "settings stay with the device")
	ok(main.screen_name == "town", "leaves the title screen")

	# play on at the computer, then pick up the phone again
	App.advance()
	App.places.town[2] += 5
	FakeWorld.join("nse", true)
	App.order({"id": 0, "side": "buy", "n": 4, "reason": "hunch", "checks": [], "stop": 0.0})
	ok(await c.sync(), "computer syncs")
	var both: int = App.profile.xp
	var pc := {"data": App.snapshot(), "device": App.device}
	_back_to(phone)
	ok(App.market.day() == 30, "phone is behind")
	ok(await _sign_in(), "phone signs in again")
	ok(App.profile.xp == both and App.places.town[0].day() == 31 and App.places.has("nse") and App.places.nse[1].shares(0) == 4, "phone catches up")
	ok(App.profile.settings.calm and App.place == "town", "phone keeps its settings and place")
	var before := Merge.essence(App.snapshot())
	ok(await c.sync() and await c.sync() and Merge.essence(App.snapshot()) == before and App.profile.xp == both, "syncing again changes nothing")

	# things that go wrong
	await _ask("/test/expire")
	App.add_xp(1)
	ok(await c.sync(), "an expired pass is renewed")
	await _ask("/test/twice")
	ok(await c.sync() and (await _ask("/test/stats")).files == 1.0, "two copies become one")
	await _ask("/test/put", "garbage that is not a save".to_utf8_buffer())
	ok(await c.sync() and (await _ask("/test/stats")).size > 1000.0 and App.profile.xp == both + 1, "a damaged copy is replaced")
	var future := App.snapshot()
	future.version = App.SAVE_VERSION + 1
	await _ask("/test/put", Merge.pack(future))
	ok(not await c.sync() and c.note.contains("newer version"), "a newer game's save is left alone")
	await _ask("/test/put", Merge.pack(App.snapshot()))
	ok(await c.sync(), "and works again after")

	# close a market here, and it stays closed there
	App.enter("nse")
	App.close_place("nse")
	App.profile.closed.nse += 10
	await c.sync()
	var here := {"data": App.snapshot(), "device": App.device}
	_back_to(pc)
	ok(App.places.has("nse"), "computer still has it")
	await _sign_in()
	ok(not App.places.has("nse"), "a closed account stays closed")

	# erase everywhere
	App.erase_everything()
	main.show_screen("title")
	await _until(func(): return not c.busy)
	await c.sync()
	_other_device("tablet")
	App.add_xp(9)
	await _sign_in()
	ok(App.profile.xp == 9, "erasing does not touch progress that was never synced")
	_back_to(here)
	ok(App.profile.xp > 9, "phone still has its progress")
	await _sign_in()
	ok(App.profile.xp == 9 and App.profile.lessons.is_empty() and App.places.keys() == ["town"] and App.places.town[2] == 1, "erasing reaches the other device")
	c.sign_out()
	App.erase_everything()
	main.show_screen("title")
	App.add_xp(3)
	await _sign_in()
	ok(App.profile.xp == 12, "erasing while signed out leaves the copy in Drive alone: %d" % App.profile.xp)

	# a stranger's answer, a cancelled sign-in, access withdrawn, signing out
	App.new_season(5)
	await c.sync()
	var had: int = App.profile.xp
	await _ask("/test/withdraw")
	App.add_xp(7)
	ok(not await c.sync() and not c.signed_in() and App.profile.xp == had + 7, "withdrawn access signs out and loses nothing")
	var real := c.open_browser
	c.open_browser = func(_u): pass
	c.sign_in()
	var g := _google
	_google = "http://127.0.0.1:%d" % c._server.get_local_port()
	await _ask("/?code=evil&state=guess")
	ok(c.signing_in() and not c.signed_in(), "an answer without our own state is ignored")
	await _ask("/?error=access_denied&state=" + c._state)
	ok(not c.signing_in() and c.note.contains("cancelled"), "cancelling is noticed")
	_google = g
	c.open_browser = real
	ok(await _sign_in(), "signs in once more")
	ok(await c.delete_copy() and (await _ask("/test/stats")).files == 0.0, "the copy in Drive can be deleted")
	c.sign_out()
	ok(not FileAccess.file_exists(Cloud.KEEP) and c._refresh == "" and c._access == "", "signing out forgets the login on this device")
	st = await _ask("/test/stats")
	# phones and browsers: Google's own code hands over the pass
	var asked := []
	var next := ["c"]
	c._ask_native = func(ask: bool): asked.append(ask)
	c._take_native = func() -> String: return "" if asked.is_empty() else next.pop_front() if next.size() > 1 else next[0]
	c._drop_native = func(t: String): asked.append(t)
	await c.sign_in()
	ok(not c.signed_in() and c.note.contains("cancelled") and asked == [true], "phone: cancelling the account picker")
	var pass_: String = (await _ask("/test/pass")).pass
	next.assign(["", "", "t" + pass_])
	await c.sign_in()
	ok(c.signed_in() and c.who == "player@example.com" and not c.busy, "phone: signs in: %s" % c.note)
	await _ask("/test/expire")
	var newer: String = (await _ask("/test/pass")).pass
	next.assign(["t" + newer])
	App.add_xp(1)
	ok(await c.sync() and asked.slice(-2) == [pass_, false], "phone: drops the old pass and gets a new one quietly")
	c._until = 0
	next.assign(["eno network"])
	ok(not await c.sync() and c.signed_in(), "phone: no network keeps you signed in")
	next.assign(["n"])
	ok(not await c.sync() and not c.signed_in() and c.note.contains("sign in again"), "phone: access withdrawn")
	next.assign(["t" + newer])
	await c.sign_in()
	c._web = true
	c._until = 0
	asked.clear()
	ok(not await c.sync() and asked.is_empty() and c.needs_click(), "browser: never opens a window by itself")
	Settings.open(main)
	await frames(3)
	plain("settings on the web", false)
	main.close_sheet()
	await c.sync_now()
	ok(asked == [false] and not c.needs_click() and c.signed_in(), "browser: connects again on a click")
	c.sign_out()
	st = await _ask("/test/stats")
	ok(st.wrong.is_empty(), "every request was well formed: %s" % [st.wrong])
	OS.kill(pid)

# --- opening a live market in the background, on made-up numbers

## What closing the game and starting it again does to App.
func _restart() -> void:
	App.save_game()
	App.openings = {}
	App.places = {}
	App.load_game()
	for k in Exchange.IDS:
		var o := Opening.resume(k)
		if o:
			App.openings[k] = o


func _press(n: Node, text: String) -> void:
	for b in buttons(n):
		if b.text == text and b.is_visible_in_tree():
			b.pressed.emit()
			return
	ok(false, "no button '%s'" % text)


func _says(text: String) -> bool:
	return main.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.contains(text))


func opening() -> void:
	var list := Roster.companies("nse")
	var all := list.size() * 2 + 1
	App.feed.wait_until = 1 << 60
	main.show_screen("town")
	MarketPick.open(main)
	await frames(2)
	_press(main._sheets, "Open")
	FakeWorld.fetch("nse", true, 2)
	var o: Opening = App.openings.nse
	var got := list.size() + 3
	ok(o.done() == got and o.total() == all, "%d of %d" % [o.done(), o.total()])
	await frames(2)
	ok(_says("%d of %d" % [got, all]), "the sheet counts along")
	_press(main._sheets, "Play on meanwhile")
	await frames(2)
	ok(not main.sheet_open() and App.openings.has("nse") and App.openings.nse.going, "closing the sheet does not stop it")
	var chip: Array = buttons(main.current).filter(func(b): return b.has_meta("opening") and b.is_visible_in_tree())
	ok(chip.size() == 1 and chip[0].text.contains("%d of %d" % [got, all]), "town shows how far it is")
	App.advance()
	ok(App.place == "town" and App.speed == 0, "the season can be played meanwhile")
	App._on_accounts(list[2].symbol, Feed.read_accounts(FakeWorld.books("nse", 5000.0, 0.1, 0.1)))
	ok(o.done() == got + 1 and chip[0].text.contains(str(got + 1)), "and answers keep counting")
	App._on_accounts(list[2].symbol, Feed.read_accounts(FakeWorld.books("nse", 5000.0, 0.1, 0.1)))
	ok(o.done() == got + 1, "the same answer twice counts once")
	MarketPick.open(main)
	await frames(2)
	ok(_says("%d of %d" % [got + 1, all]), "the list of markets shows it too")
	_press(main._sheets, "Look")
	ok(App.openings.nse == o and o.done() == got + 1, "looking again does not start over")
	main.close_sheet()

	_restart()
	o = App.openings.nse
	ok(o.done() == got + 1 and o.going, "closing the game loses nothing")
	ok(o.next(App.clock()) == [list[3].symbol, "accounts"], "only what is missing is asked for: %s" % [o.next(App.clock())])
	App.feed._queue.clear()
	App._carry_on()
	ok(App.feed._queue.size() == 1 and App.feed._queue[0][0] == list[3].symbol, "and it goes on by itself")
	var night := Opening.resume("nse")
	ok(night.next(App.clock() + 86400) == [Roster.FUNDS.nse.symbol, "quote"], "yesterday's prices are fetched again")
	ok(night.at.has([list[0].symbol, "accounts"]) and night._fresh([list[0].symbol, "accounts"], App.clock() + 86400), "accounts keep for longer")

	MarketPick.show_opening(main, "nse")
	await frames(2)
	App._on_failed(list[3].symbol, "accounts", "No connection to the price service.", true)
	ok(o.done() == got + 1 and o.going and _says("No connection"), "a lost connection is a pause")
	ok(o.next_try > App.clock(), "with a wait before the next try")
	_press(main._sheets, "Stop for now")
	await frames(2)
	ok(not o.going and _says("Stopped."), "it can be stopped")
	App.feed._queue.clear()
	App._carry_on()
	ok(App.feed._queue.is_empty(), "and then asks for nothing")
	_restart()
	o = App.openings.nse
	ok(not o.going and o.done() == got + 1, "it stays stopped after a restart")
	main.close_sheet()
	MarketPick.open(main)
	await frames(2)
	ok(_says("Stopped at %d of %d" % [got + 1, all]), "the list says so")
	_press(main._sheets, "Go on")
	ok(o.going, "and goes on")
	main.close_sheet()

	# one company has no accounts, the rest arrive while the player is in a lesson
	main.show_screen("lesson", {"id": "share"})
	App._on_failed(list[3].symbol, "accounts", "No usable accounts were found.", false)
	for i in range(4, list.size()):
		App._on_accounts(list[i].symbol, Feed.read_accounts(FakeWorld.books("nse", 5000.0, 0.1, 0.1)))
	ok(App.places.has("nse") and App.places.nse[0].s.companies.size() == list.size() - 1, "opened without the one that is missing")
	ok(App.openings.is_empty() and not FileAccess.file_exists(Opening.path("nse")), "nothing left over")
	ok(App.place == "town" and not App.market.is_live() and Companies.now == Companies.LIST and Exchange.id == App.market.s.exchange, "the player is not moved")
	ok(main.screen_name == "lesson" and _says("is open."), "but is told")
	_press(main._toasts, "Go there")
	ok(App.place == "nse" and main.screen_name == "town", "and can go there")

	# a second market opens while the first is being played
	FakeWorld.fetch("bse", true, 1)
	o = App.openings.bse
	var had: int = o.done()
	var before: float = App.market.price(0)
	App._on_quote(list[0].symbol, Feed.read_quote(FakeWorld.quote("nse", App.clock(), true, 999.0, 5)), true)
	ok(App.market.price(0) != before and o.done() == had, "prices still reach the market being played")
	App._on_failed(list[0].symbol, "quote", "No connection to the price service.", true)
	ok(App.trouble != "" and o.why == "", "and so does its trouble")
	MarketPick.show_opening(main, "bse")
	FakeWorld.fetch("bse", true)
	await frames(2)
	ok(App.place == "bse" and not main.sheet_open() and Exchange.id == "bse", "a player who is watching is taken there")

	# nothing usable, then opened on another device, then erased
	App.open_market("us")
	for p in App.openings.us.parts():
		App._on_failed(p[0], p[1], "The price service answered with error 404.", false)
	ok(not App.places.has("us") and not App.openings.us.going and _says("could not be opened"), "says when it cannot be done")
	App.open_market("us")
	ok(App.openings.us.done() == 0 and App.openings.us.going, "and can be tried again")
	var other := App.snapshot()
	other.places.us = other.places.bse
	App.adopt(other)
	ok(App.openings.is_empty() and not FileAccess.file_exists(Opening.path("us")), "an account from another device ends the fetching")
	App.close_place("nse")
	App.open_market("nse")
	App.erase_everything()
	ok(App.openings.is_empty() and Opening.resume("nse") == null, "erased with everything else")
	main.show_screen("title")
	App.feed._queue.clear()

# --- new versions, against a stand-in for GitHub

class FakePhone extends RefCounted:
	var allowed := false
	var asked := 0
	func canInstall() -> bool: return allowed
	func askInstall() -> void: asked += 1


func update() -> void:
	ok(Updater.newer("v1.10.0", "1.9.9") and Updater.newer("2.0", "v1.9.9") and not Updater.newer("v1.1.0", "1.1.0") and not Updater.newer("v1.2.0-beta", "1.1.0") and not Updater.newer("", "1.0.0"), "versions compare as numbers")
	ok(Updater.lines("## New\n\n- **Faster**\n* `x`\nSee it.\n---\n- how to install") == [[false, "New"], [true, "Faster"], [true, "x"], [false, "See it."]], "release notes read well")
	var u := App.updater
	ok(u.kind == "", "a copy run from the editor never updates itself")
	await u.check(true)
	ok(u.state == "", "and asks nobody")

	var at := ProjectSettings.globalize_path("user://github")
	DirAccess.make_dir_recursive_absolute(at + "/game")
	var c := Crypto.new()
	var key := c.generate_rsa(2048)
	var cert := c.generate_self_signed_certificate(key, "CN=localhost,O=Test,C=IN", "20260101000000", "20400101000000")
	key.save(at + "/key.pem")
	cert.save(at + "/cert.pem")
	Fetch.trust = cert
	var port := randi_range(20000, 50000) + OS.get_process_id() % 999
	var pid := OS.create_process("python3", [ProjectSettings.globalize_path("res://tests/fake_github.py"), str(port), at + "/cert.pem", at + "/key.pem", at])
	await get_tree().create_timer(1.0).timeout
	u.api = "https://localhost:%d" % port
	u.kind = "linux"
	u.here = "1.0.0"
	u._exe = at + "/game/My game.x86_64"
	_put(u._exe, "old program".to_utf8_buffer())
	var asks := func() -> int: return FileAccess.get_file_as_string(at + "/log").count("/releases/latest")

	main.show_screen("town")
	await u.check()
	ok(u.state == "current" and asks.call() == 1, "no release yet is no trouble: %s %s" % [u.state, u.note])
	ok(FileAccess.get_file_as_string(at + "/log").contains(" localhost:%d" % port), "the server is told the name it was asked for")
	_put(at + "/busy", PackedByteArray([1]))
	u.last = 0
	await u.check()
	ok(u.state == "" and not main.sheet_open(), "trouble stays quiet when nobody asked")
	await u.check(true)
	ok(u.state == "failed" and u.note.contains("503"), "and is told when somebody did")
	DirAccess.remove_absolute(at + "/busy")

	# a release with files for all three
	var zip := ZIPPacker.new()
	zip.open(at + "/tickerton-1.1.0-linux.zip")
	zip.start_file("Tickerton.x86_64")
	zip.write_file(c.generate_random_bytes(3000000))
	zip.close()
	DirAccess.copy_absolute(at + "/tickerton-1.1.0-linux.zip", at + "/tickerton-1.1.0.apk")
	var release := {"tag_name": "v1.1.0", "draft": false, "prerelease": false, "html_url": "https://localhost/page", "body": "## New\n- Opens markets in the background\n---\nInstall it like this", "assets": []}
	for f in ["tickerton-1.1.0-linux.zip", "tickerton-1.1.0.apk"]:
		release.assets.append({"name": f, "browser_download_url": "%s/download/v1.1.0/%s" % [u.api, f], "size": FileAccess.get_file_as_bytes(at + "/" + f).size(), "digest": "sha256:" + FileAccess.get_sha256(at + "/" + f)})
	_put(at + "/release.json", JSON.stringify(release).to_utf8_buffer())
	ok(Updater.read(release, "windows", "1.0.0").is_empty(), "nothing is offered without a file for this computer")
	ok(Updater.read(release.merged({"prerelease": true}, true), "linux", "1.0.0").is_empty() and Updater.read(release, "linux", "1.1.0").is_empty(), "nor a trial version, nor the one we have")
	ok(Updater.read(release, "android", "1.0.0").name == "tickerton-1.1.0.apk", "a phone gets the phone's file")

	var n: int = asks.call()
	u.last = App.clock() - 100
	await u.check()
	ok(asks.call() == n, "it does not look again within six hours")
	main.show_screen("lesson", {"id": "share"})
	u.last = App.clock() - Updater.EVERY - 5
	await u.check()
	await frames(3)
	ok(asks.call() == n + 1 and u.state == "found" and not main.sheet_open(), "a lesson is not interrupted")
	main.show_screen("town")
	await frames(3)
	ok(main.sheet_open() and _says("Tickerton 1.1.0 is out") and _says("Opens markets") and not _says("Install it"), "the town asks")
	_press(main._sheets, "Later")
	await frames(3)
	main.show_screen("portfolio")
	await frames(3)
	ok(not main.sheet_open(), "once")
	Settings.open(main)
	await frames(2)
	ok(_says("Version 1.1.0 is out"), "settings remember it")
	_press(main._sheets, "Show")
	await frames(2)
	_press(main._sheets, "Skip this version")
	main.close_sheet()
	u.state = ""
	u.last = 0
	await u.check()
	await frames(3)
	ok(u.state == "found" and not main.sheet_open(), "a skipped version is not brought up again")
	u.start()
	ok(u.skipped == "v1.1.0", "not even after a restart")

	# fetching: cancelled, cut off, damaged, then whole
	UpdateSheet.open(main)
	await frames(2)
	_press(main._sheets, "Update")
	await _until(func(): return u.part > 0.2)
	ok(u.state == "fetching" and _says(" of 3 MB"), "the download shows how far it is")
	_press(main._sheets, "Cancel")
	await frames(4)
	ok(u.state == "found" and DirAccess.get_files_at(Updater.DIR).is_empty(), "and can be cancelled")
	_put(at + "/cut", PackedByteArray([1]))
	u.fetch()
	await _until(func(): return u.state != "fetching")
	ok(u.state == "failed" and DirAccess.get_files_at(Updater.DIR).is_empty(), "half a download is thrown away: " + u.note)
	DirAccess.remove_absolute(at + "/cut")
	var right: String = u.offer.digest
	u.offer.digest = "sha256:" + "0".repeat(64)
	u.fetch()
	await _until(func(): return u.state != "fetching")
	ok(u.state == "failed" and u.note.contains("damaged") and _says("damaged"), "and so is a damaged one")
	u.offer.digest = right
	_press(main._sheets, "Try again")
	await frames(2)
	_press(main._sheets, "Play on meanwhile")
	await _until(func(): return u.state != "fetching")
	await frames(2)
	ok(u.state == "ready" and _says("The update is ready."), "a good one arrives while playing: " + u.note)
	n = FileAccess.get_file_as_string(at + "/log").count("/files/")
	u.state = "found"
	await u.fetch()
	ok(u.state == "ready" and FileAccess.get_file_as_string(at + "/log").count("/files/") == n, "and is not fetched twice")

	# putting it in place
	var program := ZIPReader.new()
	program.open(u.file())
	var fresh := program.read_file("Tickerton.x86_64")
	program.close()
	u.closing()
	ok(FileAccess.get_file_as_bytes(u._exe) == fresh and FileAccess.get_unix_permissions(u._exe) == 0x1ed, "the program is replaced, under the name the player gave it")
	ok(DirAccess.get_files_at(at + "/game") == PackedStringArray(["My game.x86_64"]), "nothing is left beside it")
	u.here = "1.1.0"
	u.state = ""
	u.start()
	await frames(2)
	ok(_says("now version 1.1.0") and DirAccess.get_files_at(Updater.DIR).is_empty(), "the new version says so and clears up")
	u.here = "1.0.0"
	u.state = "found"
	await u.fetch()
	u._exe = at + "/nowhere/game.x86_64"
	ok(not u.swap() and u.state == "failed" and u.note.contains("download page"), "a folder that cannot be written to is explained")

	# a phone
	var phone := FakePhone.new()
	var opened := []
	u.kind = "android"
	u._native = phone
	u._open = func(p: String) -> int:
		opened.append(p)
		return OK
	u.last = 0
	u.skipped = ""
	u.state = ""
	await u.check()
	await frames(3)
	_press(main._sheets, "Update")
	await _until(func(): return u.state != "fetching")
	await frames(2)
	_press(main._sheets, "Install")
	await frames(2)
	ok(phone.asked == 1 and opened.is_empty() and _says("Allow installs"), "Android's permission is asked for first")
	phone.allowed = true
	u.back()
	ok(opened.size() == 1 and opened[0].begins_with("/") and opened[0].ends_with("/updates/tickerton-1.1.0.apk") and FileAccess.file_exists(opened[0]), "then the file goes to Android's installer: %s" % [opened])
	u.state = ""
	u.start()
	ok(FileAccess.file_exists(opened[0]), "it is kept until it is in place")
	OS.kill(pid)
	await _until(func(): return u.state != "checking")
	Fetch._engine_way.clear()
	var r := Fetch.new()
	add_child(r)
	await r.send(u.api)
	var there: bool = Fetch._engine_way.has("localhost:%d" % port)
	await r.send(u.api)
	ok(there and not Fetch._engine_way.has("localhost:%d" % port), "a server that does not answer over IPv4 is tried the other way, and back")


func _put(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()

# --- the real thing: opens a market over the network. Not part of tools/test.sh.

func real() -> void:
	var a := OS.get_cmdline_user_args()
	var key := a[1]
	var env := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
	App.feed.prepare = func(r: Fetch):
		r.as_is = true
		if env != "":
			r.set_https_proxy(env.get_slice(":", 0), int(env.get_slice(":", 1)))
		var ca := OS.get_environment("SSL_CERT_FILE")
		if ca != "":
			var chain := X509Certificate.new()
			chain.load(ca)
			r.set_tls_options(TLSOptions.client(chain))
	var t := Time.get_ticks_msec()
	var end := [""]
	App.opened.connect(func(_k): end[0] = "opened")
	MarketPick._go(main, key)
	var acts := {15: "sheet closed", 18: "game restarted"}
	while end[0] == "" and Time.get_ticks_msec() - t < 170000:
		await frames()
		var o: Opening = App.openings.get(key)
		if o and not o.going:
			end[0] = "failed: " + o.why
		elif o and acts.has(o.done()):
			print("%.0f s, %s: %s" % [(Time.get_ticks_msec() - t) / 1000.0, MarketPick.progress(key), acts[o.done()]])
			if o.done() == 15:
				main.close_sheet()
			else:
				_restart()
				print("  after it: %s" % MarketPick.progress(key))
			acts.erase(o.done())
	print("%s: %s after %.0f s" % [key, end[0], (Time.get_ticks_msec() - t) / 1000.0])
	if end[0] != "opened":
		return
	print("still playing in: %s, messages: %s" % [App.place, main._toasts.find_children("*", "Label", true, false).map(func(l): return l.text)])
	App.enter(key)
	main.show_screen("town")
	var m: LiveMarket = App.market
	print("companies %d, still missing %s, status %s" % [m.s.companies.size(), m.missing().map(func(x): return x.ticker), m.status(App.clock(), "")])
	print("fund %s, %d days" % [Fmt.price(m.price(-1)), m.s.fund.size()])
	for c in m.s.companies:
		var x := Analysis.measure(c, m.price(c.id))
		var last: Dictionary = c.years[-1].get("ttm", c.years[-1])
		print("  %-14s %10s  days %d%s  profit to %s  P/E %s  cap %s" % [Companies.now[c.id].name, Fmt.price(x.price), c.c.size(), " (older from NSE)" if c.get("grafted", false) else "", last.date, Fmt.ratio(x.pe), Fmt.money_m(x.cap)])
	print("order: ", App.order({"id": 0, "side": "buy", "n": 2, "reason": "hunch", "checks": [], "stop": 0.0}))
	if a.size() > 2:  # pictures too: real <market> <folder>
		for x in [["town", {"at": 2}], ["company", {"id": 0}], ["company", {"id": 0, "tab": "reports", "sheet": "income"}], ["company", {"id": 4}], ["company", {"id": 0, "tab": "chart"}], ["company", {"id": 1, "tab": "worth"}], ["portfolio", {}]]:
			main.show_screen(x[0], x[1])
			Kit.clear(main._toasts)
			await frames(50)
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s%s.png" % [a[2], key, x[0], x[1].get("id", ""), x[1].get("tab", "")])

# --- nothing may run past the edge

## Everything on show whose box sticks out of the screen, and text that is cut off.
func _spills(n: Node, out: Array, room: Rect2) -> Array:
	if n is Control:
		if not n.is_visible_in_tree() or n is TownView:
			return out
		if n is Label and n.clip_text and n.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and n.get_theme_font("font").get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, n.get_theme_font_size("font_size")).x > n.size.x + 1.0:
			out.append("'%s' is cut off" % n.text.left(40))
		var r: Rect2 = n.get_global_rect()
		if r.size.x > 0.0 and (r.end.x > room.end.x + 1.0 or r.position.x < room.position.x - 1.0):
			var words := texts(n, []).filter(func(t): return t != "")
			out.append("%s '%s' by %d" % [n.get_class(), words[0].left(40) if words.size() else "", maxf(r.end.x - room.end.x, room.position.x - r.position.x)])
			if not n is Container:
				return out
	for c in n.get_children():
		_spills(c, out, room)
	return out

var _seen_spills := {}

func _fits(what: String) -> void:
	await frames(3)
	checks += 1
	var bad := _spills(main._holder, [], get_viewport().get_visible_rect()) + _spills(main._sheets, [], get_viewport().get_visible_rect()) + _spills(main._top, [], get_viewport().get_visible_rect())
	if bad.size() > 0 and not _seen_spills.has(bad[-1]):
		_seen_spills[bad[-1]] = true
		fails += 1
		print("FAIL %s: %s" % [what, bad[-1]])

func layout() -> void:
	var a := OS.get_cmdline_user_args()
	var key := a[1]
	if key == "town":
		for d in 130:
			App.advance()
	else:
		FakeWorld.join(key, true)
	App.book.s.cash = App.book.s.cash + 1e7
	for id in [0, 1, 3, 5]:
		App.buy(id, 1234, "hunch", [], App.market.price(id) * 0.9, 0.0)
	if a[2] == "lessons":
		for id in Lessons.ALL:
			for i in Lessons.ALL[id].steps.size():
				main.show_screen("lesson", {"id": id})
				var s: LessonScreen = main.current
				s._queue = s._queue.slice(i)
				s._next()
				await _fits("%s, %s step %d (%s)" % [key, id, i, s._step.t])
				if s._step.t == "slide":
					var sl: HSlider = s._body.find_children("*", "HSlider", true, false)[0]
					for v in [sl.min_value, sl.max_value]:
						sl.value = v
						await _fits("%s, %s step %d at %s" % [key, id, i, v])
				if s._step.t in ["pick", "tap", "slide", "order"]:
					s._answer(false)
					await _fits("%s, %s step %d answered" % [key, id, i])
			main.current._queue = []
			main.current._next()
			await _fits("%s, %s finished" % [key, id])
			while main.sheet_open():
				main.close_sheet()
		return
	for id in range(-1, App.market.s.companies.size()):
		for tab in CompanyScreen.TABS:
			main.show_screen("company", {"id": id, "tab": tab[0]})
			await _fits("%s, company %d %s" % [key, id, tab[0]])
		for sheet in ["balance", "cash"]:
			main.show_screen("company", {"id": id, "tab": "reports", "sheet": sheet, "line": "equity"})
			await _fits("%s, company %d %s" % [key, id, sheet])
		Trade.buy(main, id)
		await _fits("%s, buying %d" % [key, id])
		main.close_sheet()
		if App.book.shares(id) > 0:
			Trade.sell(main, id)
			await _fits("%s, selling %d" % [key, id])
			main.close_sheet()
	for n in ["town", "portfolio", "academy", "practice", "words", "review"]:
		main.show_screen(n)
		await _fits("%s, %s" % [key, n])
	for n in ["duel", "flags", "guess", "runner"]:
		for i in 6:
			main.show_screen(n)
			await _fits("%s, %s %d" % [key, n, i])
			if n == "duel":
				main.current._choose(0)
				await _fits("%s, %s %d answered" % [key, n, i])
	Settings.open(main)
	await _fits(key + ", settings")
	main.close_sheet()
	MarketPick.open(main)
	await _fits(key + ", markets")
	main.close_sheet()
	MarketPick.rules(main)
	await _fits(key + ", rules")
	main.close_sheet()
	if key == "town":
		ReportDay.open(main, 1)
		await _fits(key + ", report day")
		main.close_sheet()
	await frames(20)

# --- a finger on every button

## Buttons a finger could reach right now, with where it would land.
func _reachable(n: Node) -> Array:
	var view := get_viewport().get_visible_rect()
	var out := []
	for b in buttons(n):
		if not b.is_visible_in_tree():
			continue
		var r: Rect2 = b.get_global_rect()
		var up: Node = b.get_parent()
		while up is Control:
			if up is ScrollContainer or up.clip_contents:
				r = r.intersection(up.get_global_rect())
			up = up.get_parent()
		r = r.intersection(view)
		if r.size.x > 20.0 and r.size.y > 20.0:
			out.append([b, r.get_center()])
	return out

## What a button is called; cards take the first words on them.
func _called(b: Button) -> String:
	if b.text + b.tooltip_text != "":
		return b.text if b.text != "" else b.tooltip_text
	var words := texts(b.get_parent(), []).filter(func(t): return t != "")
	return "card '%s' #%d" % [words[0] if words.size() else "", b.get_parent().get_index()]

func touch() -> void:
	Finger.start()
	for d in 70:
		App.advance()
	App.book.s.cash = 5000.0
	for id in [2, 5]:
		App.buy(id, 3, "hunch", [], 0.0, 0.0)
	var v := get_viewport()
	var stops := [["town", {}], ["company", {"id": 2}], ["company", {"id": 2, "tab": "reports"}], ["company", {"id": 2, "tab": "checkup"}], ["company", {"id": 2, "tab": "chart"}], ["company", {"id": 2, "tab": "worth"}],
		["portfolio", {}], ["academy", {}], ["practice", {}], ["words", {}], ["lesson", {"id": "price"}], ["duel", {}], ["flags", {}], ["guess", {}], ["runner", {}]]
	var part: String = OS.get_cmdline_user_args()[1]
	for kind in {"a": ["steady", "quick"], "b": ["shaky", "rolling"], "rest": []}[part]:
		var lost := {}
		var all := 0
		for x in stops:
			main.show_screen(x[0], x[1].duplicate())
			while main.sheet_open():
				main.close_sheet()
			Kit.clear(main._toasts)
			await frames(3)
			for hit in _reachable(main):
				var b: Button = hit[0]
				var got := [0]
				for c in b.pressed.get_connections():
					b.pressed.disconnect(c.callable)
				b.pressed.connect(func(): got[0] += 1)
				await Finger.tap(v, hit[1], kind)
				all += 1
				if got[0] != 1:
					var over := v.gui_get_hovered_control()
					lost["%s: %s x%d (%s took it)" % [x[0], _called(b), got[0], over.get_class() + " " + "/".join(Array(str(main.get_path_to(over)).split("/")).slice(-3)) if over else "nothing"]] = true
		ok(lost.is_empty(), "%d of %d %s taps on buttons went wrong: %s" % [lost.size(), all, kind, lost.keys().slice(0, 12)])
		# buildings on the street
		var missed := 0
		for i in 8:
			main.show_screen("town", {"at": i})
			await frames(3)
			var view: TownView = main.current._view
			var p: Control = view._plots[i]
			await Finger.tap(v, p.get_global_rect().get_center() + Vector2(0, 60), kind)
			if main.screen_name != "company":
				missed += 1
		ok(missed == 0, "%d of 8 %s taps on buildings were missed" % [missed, kind])
	if part != "rest":
		return
	# everything the side bar has on a desktop can be reached on a phone
	main.show_screen("town")
	Kit.clear(main._toasts)
	await frames(3)
	var gear: Array = _reachable(main.current).filter(func(h): return h[0].tooltip_text == "Settings")
	ok(gear.size() == 1, "the street has a settings button")
	ok(gear[0][0].size.x < 56.0 and gear[0][0].size.y < 56.0, "it is no bigger than other buttons: %s" % gear[0][0].size)
	await Finger.tap(v, gear[0][1], "shaky")
	await frames(3)
	ok(main.sheet_open() and texts(main._sheets, []).has("Updates") == (App.updater.kind != "") and texts(main._sheets, []).has("Play on all your devices"), "it opens the settings")
	main.close_sheet()
	main.show_screen("academy")
	await frames(3)
	ok(buttons(main.current).any(func(b): return b.text == "Open the glossary"), "the glossary is in the academy")
	# a touch beside a sheet closes it, and does nothing to what lies behind
	for x in [["portfolio", {}], ["academy", {}], ["town", {}]]:
		main.show_screen(x[0], x[1].duplicate())
		Kit.clear(main._toasts)
		main.open_sheet("A small sheet").add_child(Kit.label("Its top edge is far down the screen.", 16))
		await frames(4)
		ok(main._sheets.get_child(-1).get_child(1).position.y > 700.0, "the sheet leaves room above it")
		var behind := _reachable(main.current).filter(func(h): return h[1].y < 690.0)
		await Finger.tap(v, behind[0][1], "steady")
		ok(not main.sheet_open() and main.screen_name == x[0], "a touch beside a sheet over %s went through it" % x[0])
	main.show_screen("company", {"id": 2, "tab": "worth"})
	main.toast("Something happened.", "good")
	await frames(3)
	var note: Control = main._toasts.get_child(0)
	await Finger.tap(v, note.get_global_rect().get_center(), "shaky")
	ok(not is_instance_valid(note) and main.current.args.tab == "worth", "a tap puts a message away and does not press what it covers")
	# scrolling must not press, and the next tap must count
	main.show_screen("academy")
	await frames(3)
	var card: Array = _reachable(main.current).filter(func(h): return h[1].y > 450.0)[0]
	await Finger.drag(v, card[1], card[1] - Vector2(0, 160))
	await frames(2)
	ok(main.screen_name == "academy" and main.current.find_children("*", "ScrollContainer", true, false)[0].scroll_vertical > 60, "scrolling by a card scrolls")
	await frames(40)
	await Finger.tap(v, _reachable(main.current)[1][1], "steady")
	ok(main.screen_name == "lesson", "a tap after scrolling counts")
	main.show_screen("town", {"at": 5})
	await frames(3)
	var before: float = main.current._view.scroll_x
	await Finger.drag(v, Vector2(300, 200), Vector2(120, 205))
	ok(main.screen_name == "town" and main.current._view.scroll_x > before + 100.0, "strolling along the street is not a tap")
	# the same while time runs, and with money changing under the finger
	for x in [["town", {}], ["portfolio", {}], ["company", {"id": 2}]]:
		main.show_screen(x[0], x[1].duplicate())
		await frames(3)
		var n := _reachable(main.current).size()
		var missed := []
		for i in n:
			main.show_screen(x[0], x[1].duplicate())
			Kit.clear(main._toasts)
			await frames(3)
			var hit: Array = _reachable(main.current)[i]
			var name := _called(hit[0])
			var got := [0]
			for c in hit[0].pressed.get_connections():
				hit[0].pressed.disconnect(c.callable)
			hit[0].pressed.connect(func(): got[0] += 1)
			Finger.down(v, hit[1], true)
			await frames(2)
			for k in 5:
				App.advance()
				App.ticked.emit()
			App.changed.emit()
			await frames(2)
			Finger.down(v, hit[1], false)
			await frames(2)
			if got[0] != 1:
				missed.append(name)
			ok(App._later.is_empty() and App.touching == 0.0, "the screen catches up once the finger is off")
		ok(missed.is_empty(), "%d of %d buttons on %s were rebuilt under the finger: %s" % [missed.size(), n, x[0], missed.slice(0, 8)])

	# a market gets a step further while a finger is down, and the player leaves the street before lifting it
	main.show_screen("town")
	FakeWorld.fetch("us", true, 2)
	await frames(2)
	Finger.down(v, Vector2(200, 700), true)
	await frames()
	App.opening.emit("us")
	main.show_screen("practice")
	await frames(2)
	Finger.down(v, Vector2(200, 700), false)
	await frames(2)
	main.show_screen("town")
	await frames(2)
	var chip: Array = buttons(main.current).filter(func(b): return b.has_meta("opening") and b.visible)
	ok(chip.size() == 1 and chip[0].text.contains(" %d of " % App.openings["us"].done()), "the street shows how far the US market is")
	App.stop_opening("us")
	await frames(2)
	ok(buttons(main.current).filter(func(b): return b.has_meta("opening") and b.visible).is_empty(), "and stops showing it")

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
