extends Node
## Walks through screens and saves pictures.
## xvfb-run godot --resolution 540x1170 res://tests/shots.tscn -- <out dir> <set>
var out := ""
var main: Main

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	OS.low_processor_usage_mode = false
	seed(7)
	App.erase_everything()
	App.set_season(Market.start(4242, 1), null)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await call("set_" + a[1])
	get_tree().quit()

func snap(name: String, wait: int = 5) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func days(n: int) -> void:
	for i in n:
		App.advance()
	while main.sheet_open():
		main.close_sheet()
	Kit.clear(main._toasts)
	main._on_tick()
	App.changed.emit()

func skip_intro() -> void:
	App.profile.intro = true
	main.show_screen("town")

func buy(id: int, n: int, why: String, stop: float = 0.0) -> void:
	var m := Analysis.measure(App.market.s.companies[id], App.market.price(id))
	App.buy(id, n, why, Analysis.check_reason(why, m, App.market, id, stop > 0.0), stop, 0.0)

func set_a() -> void:
	await snap("01_title", 12)
	skip_intro()
	await snap("02_town")
	days(37)
	main.show_screen("town", {"at": 6})
	await snap("03_town_later", 90)
	main.show_screen("company", {"id": 2})
	await snap("04_about")
	main.show_screen("company", {"id": 2, "tab": "reports", "sheet": "cash", "line": "cfo"})
	await snap("05_reports")
	main.show_screen("company", {"id": 2, "tab": "checkup", "test": "pe"})
	await snap("06_checkup")

func set_b() -> void:
	skip_intro()
	buy(2, 20, "quality")
	buy(9, 40, "cheap", App.market.price(9) * 0.85)
	days(70)
	main.show_screen("company", {"id": 9, "tab": "chart"})
	await snap("07_chart")
	main.show_screen("company", {"id": 5, "tab": "worth"})
	await snap("08_worth")
	main.show_screen("company", {"id": 5})
	Trade.buy(main, 5)
	await snap("09_ticket", 14)
	main.close_sheet()
	Trade.sell(main, 2) if App.book.shares(2) else null
	await snap("10_sell", 14)
	main.close_sheet()
	main.show_screen("portfolio")
	await snap("11_portfolio")
	main.show_screen("town")
	ReportDay.open(main, 1)
	await snap("12_report", 14)

func set_c() -> void:
	skip_intro()
	App.profile.lessons = {"share": 3, "price": 2}
	App.profile.xp = 210
	main.show_screen("academy")
	await snap("13_academy")
	main.show_screen("lesson", {"id": "share"})
	await snap("14_lesson_say")
	main.show_screen("lesson", {"id": "income"})
	main.current._queue.pop_front()
	main.current._next()
	await snap("15_lesson_order")
	main.show_screen("lesson", {"id": "cash"})
	for i in 4:
		main.current._queue.pop_front()
	main.current._next()
	await snap("16_lesson_tap")
	main.current._answer(true)
	await snap("17_lesson_right")
	main.show_screen("lesson", {"id": "stops"})
	for i in 3:
		main.current._queue.pop_front()
	main.current._next()
	await snap("18_lesson_demo")
	main.show_screen("practice")
	await snap("19_practice")

func set_d() -> void:
	skip_intro()
	main.show_screen("duel")
	await snap("20_duel")
	main.current._choose(0)
	await snap("21_duel_done")
	main.show_screen("flags")
	await snap("22_flags")
	main.show_screen("runner")
	main.current._trade()
	for i in 14:
		main.current._step()
	await snap("23_runner")
	main.show_screen("guess")
	await snap("24_guess")
	main.show_screen("words")
	await snap("25_words")
	Settings.open(main)
	await snap("26_settings", 14)

func set_e() -> void:
	skip_intro()
	buy(2, 20, "quality")
	buy(9, 40, "cheap")
	buy(4, 10, "hunch")
	buy(0, 30, "income")
	App.season_ended.disconnect(App.season_ended.get_connections()[0].callable)
	days(720)
	main.show_screen("review")
	await snap("27_review", 8)
	main.current.get_child(1).scroll_vertical = 900
	await snap("28_review_mid")
	main.current.get_child(1).scroll_vertical = 2600
	await snap("29_review_low")
	App.new_season()
	days(400)
	main.show_screen("town", {"at": 11})
	await snap("30_town_end", 260)
	main.current._help()
	await snap("31_help", 14)

## Live screens on made-up numbers, only for looking at the layout.
func set_l() -> void:
	skip_intro()
	MarketPick.open(main)
	await snap("40_pick", 14)
	main.close_sheet()
	FakeWorld.join("nse", true)
	main.show_screen("town", {"at": 2})
	await snap("41_live_town", 60)
	App.order({"id": 0, "side": "buy", "n": 20, "reason": "hunch", "checks": [], "stop": 0.1})
	App.order({"id": 3, "side": "buy", "n": 9, "reason": "hunch", "checks": [], "stop": 0.0})
	Kit.clear(main._toasts)
	main.show_screen("company", {"id": 0})
	await snap("42_live_about")
	main.show_screen("company", {"id": 0, "tab": "reports", "sheet": "cash"})
	await snap("43_live_cash")
	main.show_screen("company", {"id": 0, "tab": "chart"})
	await snap("44_live_chart")
	FakeWorld.prices("nse", false)
	Trade.buy(main, 5)
	await snap("45_live_ticket", 14)
	main.close_sheet()
	App.order({"id": 5, "side": "buy", "n": 9, "reason": "hunch", "checks": [], "stop": 0.0})
	Kit.clear(main._toasts)
	main.show_screen("portfolio")
	await snap("46_live_portfolio")
	MarketPick.rules(main)
	await snap("47_live_rules", 14)

## Opening a market in the background, and a new version.
func set_u() -> void:
	skip_intro()
	main.show_screen("town", {"at": 2})
	FakeWorld.fetch("nse", true, 1)
	MarketPick.show_opening(main, "nse")
	await snap("60_opening", 14)
	App._on_failed(Roster.companies("nse")[1].symbol, "accounts", "No connection to the price service.", true)
	await snap("61_opening_held_up", 14)
	main.close_sheet()
	await snap("62_town_meanwhile", 14)
	MarketPick.open(main)
	await snap("63_pick_meanwhile", 14)
	main.close_sheet()
	FakeWorld.fetch("nse", true)
	await snap("64_open_now", 14)
	Kit.clear(main._toasts)
	var u := App.updater
	u.kind = "android"
	u.offer = {"tag": "v1.2.0", "version": "1.2.0", "notes": "- Real markets open in the background, and nothing is fetched twice.\n- Prices arrive on networks where IPv6 does not work.\n- The game updates itself.", "page": "x", "name": "x", "url": "x", "size": 28200000, "digest": ""}
	u.state = "found"
	UpdateSheet.open(main)
	await snap("65_update", 14)
	u.part = 0.43
	u._now("fetching")
	await snap("66_fetching", 14)
	u.waiting = true
	u._now("ready")
	await snap("67_ready", 14)
	u._now("failed", "The download stopped halfway.")
	await snap("68_failed", 14)
	main.close_sheet()
	Settings.open(main)
	await snap("69_settings", 14)

## Google sign-in: not set up, signed out, and signed in. Nothing here talks to Google.
func set_g() -> void:
	App.cloud.client_id = "example"
	main.show_screen("title")
	await snap("50_title", 30)
	skip_intro()
	App.cloud.client_id = ""
	main.show_screen("town")
	Settings.open(main)
	await snap("51_unset", 14)
	App.cloud.client_id = "example"
	App.cloud.changed.emit()
	await snap("52_signed_out", 14)
	App.cloud.who = "player@example.com"
	App.cloud.synced_at = App.clock() - 600
	App.cloud.changed.emit()
	await snap("53_signed_in", 14)
