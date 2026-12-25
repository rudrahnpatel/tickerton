extends Node
## Autoload "App": the market being played, the player's profile, the clock and saving.
## The player can hold one season in the invented town and one account on each live market.

signal ticked                         ## a market day passed
signal changed                        ## money, holdings or profile changed
signal toast(text: String, kind: String)
signal go(screen: String, args: Dictionary)
signal reported(q: int)
signal season_ended
signal opening(key: String)            ## a live market being fetched is a step further, held up, or stopped
signal opened(key: String)
signal adopted                         ## progress from another device has arrived
signal linked                          ## the state of the price connection changed

const SAVE_PATH := "user://tickerton.save"
const SAVE_VERSION := 2
const DAY_SECONDS := 0.5
const POLL_ALL := 60.0       ## seconds between looks at every share while the exchange is open
const POLL_ONE := 15.0       ## and at the share on screen
const POLL_SHUT := 900.0
const MIN_STREET := 4        ## fewest companies a live market opens with
const RANKS := [[0, "Newcomer"], [120, "Window shopper"], [320, "Shareholder"], [650, "Report reader"], [1100, "Analyst"], [1800, "Fund manager"], [2800, "Tickerton legend"]]

## First incomplete ones are shown in town as things to try. "to" is where the button leads.
const QUESTS := [
	{"id": "look", "title": "Go window shopping", "body": "Visit three companies. Tap a building or its row in the list.", "xp": 20, "to": "town"},
	{"id": "lesson", "title": "Take your first lesson", "body": "Bo and Bea explain what a share really is.", "xp": 20, "to": "academy"},
	{"id": "buy", "title": "Become an owner", "body": "Buy your first share, and tell the game why.", "xp": 30, "to": "town"},
	{"id": "report", "title": "Live through a report day", "body": "Press play and wait for the companies to publish results.", "xp": 30, "to": "town"},
	{"id": "cash", "title": "Follow the cash", "body": "Open a company's Reports and read its cash flow statement.", "xp": 30, "to": "town"},
	{"id": "duel", "title": "Win five Deed Duels in a row", "body": "Two companies, one better buy. In Practice.", "xp": 40, "to": "practice"},
	{"id": "spread", "title": "Don't bet the house", "body": "Own four different companies at the same time.", "xp": 40, "to": "town"},
	{"id": "worth", "title": "Set your own price", "body": "Use a company's Worth tab to work out what you would pay.", "xp": 40, "to": "town"},
	{"id": "stop", "title": "Plan your exit", "body": "Buy something with a stop-loss attached.", "xp": 30, "to": "town"},
	{"id": "dividend", "title": "Get paid to wait", "body": "Hold a company that pays a dividend on report day.", "xp": 30, "to": "town"},
	{"id": "flags", "title": "Find five red flags", "body": "Spot what is wrong in five sets of accounts. In Practice.", "xp": 40, "to": "practice"},
	{"id": "season", "title": "Finish a season", "body": "Play three years and read your report card.", "xp": 80, "to": "town"},
	{"id": "beat", "title": "Beat the town fund", "body": "End a season ahead of the fund that owns a bit of everything.", "xp": 120, "to": "town"},
]

var market: Market
var book: Portfolio
var speed := 0            ## 0 paused, 1 normal, 4 fast
var last_speed := 1
var skipping := false
var time_allowed := true  ## screens such as lessons stop the clock
var touching := 0.0       ## seconds a finger or the mouse button has been down; 0 when it is up
var _later := []          ## what waits for the finger to lift
var profile := {}
var places := {}          ## "town", "nse", "bse", "us" -> [market, book, when the player last did something there]
var place := "town"
var feed: Feed
var cloud: Cloud
var updater: Updater
var device := ""          ## tells this device's XP from another's when they are added up
var watching := ""        ## symbol of the live share on screen
var trouble := ""         ## why prices are not arriving, if they are not
var openings := {}        ## live markets being fetched for the first time: key -> Opening
var _acc := 0.0
var _all_in := 0.0
var _one_in := 0.0
var _late_in := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	profile = _fresh_profile()
	feed = Feed.new()
	add_child(feed)
	feed.quote.connect(_on_quote)
	feed.accounts.connect(_on_accounts)
	feed.failed.connect(_on_failed)
	load_game()
	for k in Exchange.IDS:
		var o := Opening.resume(k)
		if o and not places.has(k) and can_go_live():
			openings[k] = o
	if device == "":
		device = Cloud._random().left(12)
	apply_settings()
	cloud = Cloud.new()
	add_child(cloud)
	updater = Updater.new()
	add_child(updater)
	get_tree().auto_accept_quit = false
	cloud.sync()


func _fresh_profile() -> Dictionary:
	return {"xp": 0, "lessons": {}, "quests": {}, "best": {}, "seasons": [], "seen": {}, "looked": [], "intro": false, "exchange": "", "place": "town", "xp_by": {}, "closed": {}, "lives": {Cloud._random().left(12): true}, "dead": {},
		"settings": {"sound": true, "color_blind": false, "calm": false}}


func apply_settings() -> void:
	Sfx.on = profile.settings.sound
	Kit.color_blind = profile.settings.color_blind


func new_season(seed_value: int = 0, exchange: String = "") -> void:
	if exchange == "":
		exchange = profile.exchange if profile.exchange != "" else Exchange.guess()
	else:
		profile.exchange = exchange
	if seed_value == 0:
		seed_value = randi_range(1, 0x7fffffff)
	set_season(Market.start(seed_value, profile.seasons.size() + 1, exchange), null)
	if profile.intro:
		touch()
	profile.looked = []
	save_game()


func set_season(m: Market, state) -> void:
	_settle("town", m, Portfolio.open(m) if state == null else Portfolio.restore(m, state))


func _put(key: String, m: Market, b: Portfolio = null) -> void:
	places[key] = [m, b if b else LiveBook.open_live(m), 1]  # untouched, so it never wins from an account that was really played


## Rules and names follow the market being played.
func _look() -> void:
	Exchange.use(market.s.exchange)
	Companies.now = market.s.roster if market.is_live() else Companies.LIST


func _settle(key: String, m: Market, b: Portfolio) -> void:
	_put(key, m, b)
	place = key
	market = m
	book = b
	market.news_posted.connect(_on_news)
	market.report_day.connect(_on_report)
	market.season_over.connect(func(): season_ended.emit())
	book.order_filled.connect(func(t, good): toast.emit(t, "good" if good else "bad"))
	speed = 0
	skipping = false


## The player did something here, which makes this the copy to keep on every device.
func touch() -> void:
	places[place][2] = clock()


## Go to a market that is already open. Returns false if it has to be fetched first.
func enter(key: String) -> bool:
	if not places.has(key):
		return false
	if key != place:
		set_speed(0)
		place = key
		market = places[key][0]
		book = places[key][1]
		_look()
	profile.place = key
	if key != "town":
		profile.exchange = key
	poll_now()
	changed.emit()
	return true


# --- live markets ---

static func clock() -> int:
	return int(Time.get_unix_time_from_system())


## Browsers refuse to load another site's prices, so live markets need the installed game.
static func can_go_live() -> bool:
	return not OS.has_feature("web")


## Fetch a market for the first time. This goes on in the background, whatever the player does meanwhile.
func open_market(key: String) -> void:
	if places.has(key):
		return
	if not openings.has(key):
		var o := Opening.new()
		o.key = key
		openings[key] = o
	openings[key].go()
	opening.emit(key)


## What has been fetched stays, for when the player goes on with it.
func stop_opening(key: String) -> void:
	if openings.has(key):
		openings[key].stop()
		opening.emit(key)


## Drop a live account and its history.
func close_place(key: String) -> void:
	places.erase(key)
	profile.closed[key] = clock()
	if not enter("town"):
		new_season()
	save_game()


## One request at a time, so prices of the market being played keep coming in between.
func _carry_on() -> void:
	if openings.is_empty() or not feed.idle():
		return
	var now := clock()
	for o: Opening in openings.values():
		if o.going and now >= o.next_try:
			var p: Array = o.next(now)
			if p.is_empty():
				_open_up(o)
			elif p[1] == "quote":
				feed.ask_quote(p[0])
			else:
				feed.ask_accounts(p[0])
			return


func _stepped(o: Opening) -> void:
	if o.going and o.next(clock()).is_empty():
		_open_up(o)
	else:
		opening.emit(o.key)


## Everything is in. The player may be busy elsewhere, so this does not take them there.
func _open_up(o: Opening) -> void:
	if not o.enough():
		o.stop(o.why if o.why != "" else "Too few companies had usable numbers.")
		opening.emit(o.key)
		return
	openings.erase(o.key)
	_put(o.key, LiveMarket.begin(o.key, o.quotes, o.books, clock()))
	if market:
		_look()
	if profile.closed.has(o.key):
		places[o.key][2] = clock()
	save_game()
	Opening.forget(o.key)
	opened.emit(o.key)


func _on_quote(symbol: String, q: Dictionary, whole: bool) -> void:
	for o: Opening in openings.values():
		if o.take(symbol, "quote", q, clock()):
			_stepped(o)
			return
	if not market is LiveMarket:
		return
	if not market.symbols().has(symbol):
		if whole and market.offer(symbol, "quote", q, clock()):
			ticked.emit()
		return
	if trouble != "":
		trouble = ""
		linked.emit()
	market.take_quote(symbol, q, clock(), whole)
	book.sync(clock())
	ticked.emit()


func _on_accounts(symbol: String, years: Array) -> void:
	for o: Opening in openings.values():
		if o.take(symbol, "accounts", years, clock()):
			_stepped(o)
			return
	if market is LiveMarket and market.symbols().has(symbol):
		market.take_accounts(symbol, years)
	elif market is LiveMarket and market.offer(symbol, "years", years, clock()):
		ticked.emit()


func _on_failed(symbol: String, kind: String, why: String, again: bool) -> void:
	for o: Opening in openings.values():
		if o.miss(symbol, kind, why, again, clock()):
			_stepped(o)
			return
	if market is LiveMarket and market.symbols().has(symbol) and kind == "quote" and trouble != why:
		trouble = why
		linked.emit()


func poll_now() -> void:
	_all_in = 0.0


func _poll(delta: float) -> void:
	_all_in -= delta
	_one_in -= delta
	_late_in -= delta
	var now := clock()
	if _all_in <= 0.0 and feed.idle():
		_all_in = POLL_ALL if market.trading_hours(now) else POLL_SHUT
		_one_in = POLL_ONE
		for x in market.symbols():
			feed.ask_quote(x, market.needs_whole(x, now))
		var today := floori(market.local_now(now) / 86400.0)
		if market.s.checked < today:
			market.s.checked = today
			for x in market.s.roster:
				feed.ask_accounts(x.symbol)
		if _late_in <= 0.0:
			_late_in = 1800.0
			for x in market.missing():
				feed.ask_quote(x.symbol)
				feed.ask_accounts(x.symbol)
		save_game()
	elif _one_in <= 0.0 and feed.idle() and watching != "" and market.trading_hours(now):
		_one_in = POLL_ONE
		feed.ask_quote(watching, false)


func order(o: Dictionary) -> String:
	var got: String = book.order(o, clock())
	if got != "refused":
		touch()
		Sfx.play(o.side)
		if o.side == "buy":
			quest("buy")
			if o.stop > 0.0:
				quest("stop")
			if book.s.holdings.keys().filter(func(k): return k >= 0).size() >= 4:
				quest("spread")
		changed.emit()
		save_game()
	return got


# --- clock ---

## Runs `fn` now, or when the finger is up: a button must never be swapped while it is being pressed.
func when_free(fn: Callable) -> void:
	if touching <= 0.0:
		fn.call()
	elif not _later.has(fn):
		_later.append(fn)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		touching = 0.001 if e.pressed else 0.0
		if not e.pressed:
			_catch_up.call_deferred()  # after the button itself has had the release


func _catch_up() -> void:
	if touching > 0.0:
		return
	var due := _later
	_later = []
	for fn: Callable in due:
		if fn.is_valid():
			fn.call()


func _process(delta: float) -> void:
	if touching > 0.0:
		touching += delta
		if touching > 6.0:  # the release got lost, as when another app comes to the front
			touching = 0.0
			_catch_up()
	if market is LiveMarket:
		_poll(delta)
	_carry_on()
	if market is LiveMarket:
		return
	if market == null or speed == 0 or not time_allowed or market.is_over():
		return
	_acc += delta * (40.0 if skipping else float(speed))
	var steps := 0
	while _acc >= DAY_SECONDS and speed > 0 and steps < 8:
		_acc -= DAY_SECONDS
		steps += 1
		advance()
	if steps > 0:
		ticked.emit()
	if steps == 8:
		_acc = 0.0


func advance() -> void:
	market.step_day()
	book.end_of_day()
	touch()
	if market.day() % Biz.DAYS_Q == 0:
		if book.s.dividends > 0.0:
			quest("dividend")
		quest("report")
		save_game()
		if not market.is_over():
			reported.emit(market.quarter())
	elif market.day() % 5 == 0 and speed > 0 and not skipping:
		save_game()  # a browser tab can vanish without telling us


func set_speed(v: int) -> void:
	if market is LiveMarket:
		v = 0  # real time cannot be hurried
	if speed > 0 and v == 0:
		save_game()
	speed = v
	skipping = false
	_acc = 0.0
	if v > 0:
		last_speed = v
	changed.emit()


func toggle_play() -> void:
	set_speed(0 if speed > 0 else last_speed)


func skip_to_report() -> void:
	set_speed(1)
	skipping = true
	changed.emit()


func _on_report(_q: int) -> void:
	speed = 0
	skipping = false


func _on_news(n: Dictionary) -> void:
	if n.kind in ["macro", "halt"] or book.shares(n.id) > 0:
		toast.emit(n.title, "news")
		if skipping or n.kind == "halt":
			set_speed(0)  # time stops for news that concerns you


# --- player actions ---

func buy(id: int, n: int, reason: String, checks: Array, stop: float, goal: float) -> bool:
	if not book.buy(id, n, reason, checks, stop, goal):
		return false
	touch()
	Sfx.play("buy")
	quest("buy")
	if stop > 0.0:
		quest("stop")
	if book.s.holdings.keys().filter(func(k): return k >= 0).size() >= 4:
		quest("spread")
	changed.emit()
	save_game()
	return true


func sell(id: int, n: int) -> bool:
	if not book.sell(id, n):
		return false
	touch()
	Sfx.play("sell")
	changed.emit()
	save_game()
	return true


func looked_at(id: int) -> void:
	if not profile.looked.has(id):
		profile.looked.append(id)
		if profile.looked.size() >= 3:
			quest("look")


func quest(id: String) -> void:
	if profile.quests.has(id):
		return
	for q in QUESTS:
		if q.id == id:
			profile.quests[id] = true
			toast.emit("Done: %s. +%d XP" % [q.title, q.xp], "quest")
			add_xp(q.xp)
			changed.emit()
			return


func open_quests() -> Array:
	var skip := ["report", "season", "beat"] if market is LiveMarket else []  # these need a clock that can be hurried
	return QUESTS.filter(func(q): return not profile.quests.has(q.id) and not skip.has(q.id))


func add_xp(n: int) -> void:
	var before := rank()
	profile.xp_by[device] = int(profile.xp_by.get(device, 0)) + n
	profile.xp += n
	if rank() != before:
		Sfx.play("win")
		toast.emit("New rank: %s" % rank(), "quest")
	changed.emit()


func rank() -> String:
	var r := ""
	for x in RANKS:
		if profile.xp >= x[0]:
			r = x[1]
	return r


## [xp into this rank, xp this rank needs]; needs is 0 at the top.
func rank_progress() -> Array:
	for i in range(RANKS.size() - 1, -1, -1):
		if profile.xp >= RANKS[i][0]:
			if i == RANKS.size() - 1:
				return [1, 0]
			return [profile.xp - RANKS[i][0], RANKS[i + 1][0] - RANKS[i][0]]
	return [0, 1]


func best(game: String, score: int) -> bool:
	if score > profile.best.get(game, 0):
		profile.best[game] = score
		save_game()
		return true
	return false


# --- saving ---

func _data() -> Dictionary:
	var data := {"version": SAVE_VERSION, "profile": profile, "places": {}}
	for k in places:
		data.places[k] = {"market": places[k][0].s, "rng": places[k][0].rng.state, "book": places[k][1].s, "touched": places[k][2]}
	return data


## A copy that no longer changes while the game goes on.
func snapshot() -> Dictionary:
	return bytes_to_var(var_to_bytes(_data()))


## Go on from a copy that holds this device's progress and another's.
func adopt(d: Dictionary) -> void:
	set_speed(0)
	profile = _fresh_profile()
	profile.merge(d.profile, true)
	places = {}
	market = null
	book = null
	_open_places(d.places)
	for k in places:
		openings.erase(k)
		Opening.forget(k)
	save_game()
	adopted.emit()


func save_game() -> void:
	var data := _data()
	data.device = device
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(data)
	f.close()
	DirAccess.rename_absolute(tmp, SAVE_PATH)
	if cloud:
		cloud.soon()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = f.get_var()
	if not (data is Dictionary) or data.get("version", 0) != SAVE_VERSION:
		return
	profile.merge(data.profile, true)
	device = data.get("device", device)
	_open_places(data.places)


func _open_places(from: Dictionary) -> void:
	for k in from:
		var x: Dictionary = from[k]
		if k == "town":
			set_season(Market.restore(x.market, x.rng), x.book)
		else:
			var m := LiveMarket.resume(x.market)
			_settle(k, m, LiveBook.resume(m, x.book))
		places[k][2] = x.touched
	if not enter(profile.place):
		enter("town")


func erase_everything() -> void:
	# Signed in, this reaches the copy in Drive and the other devices. Signed out, it is only about
	# this device, and signing in later brings back what Drive has.
	var ended: Dictionary = profile.dead.merged(profile.lives) if cloud and cloud.signed_in() else {}
	profile = _fresh_profile()
	profile.dead = ended
	device = Cloud._random().left(12)
	places = {}
	place = "town"
	market = null
	book = null
	openings = {}
	for k in Exchange.IDS:
		Opening.forget(k)
	apply_settings()
	save_game()
	if cloud:
		cloud.sync()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save_game()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_leave()
	if what == NOTIFICATION_APPLICATION_RESUMED:
		poll_now()
		for o: Opening in openings.values():
			o.next_try = 0
		cloud.sync()
		updater.back()
	if what == NOTIFICATION_APPLICATION_PAUSED and cloud:
		cloud.sync()
	if what == NOTIFICATION_APPLICATION_PAUSED and speed > 0:
		set_speed(0)


func _leave() -> void:
	await send_last()
	updater.closing()
	get_tree().quit()


## Give the last changes a few seconds to reach Google Drive before the window closes.
func send_last() -> void:
	save_game()
	if cloud and cloud.signed_in():
		var late := get_tree().create_timer(4.0)
		var done := [false]
		var send := func():
			await cloud.sync()
			done[0] = true
		send.call()
		while not done[0] and late.time_left > 0.0:
			await get_tree().process_frame
