class_name MarketPick
## Choose where to play: a real exchange at real prices, or the invented practice town.

static func open(main: Main) -> void:
	App.set_speed(0)
	var col := main.open_sheet("Choose a market")
	col.add_child(Kit.label("Real companies, real accounts, real prices. Only the money is pretend.", 17, Kit.INK, "body", true))
	if not App.can_go_live():
		col.add_child(Kit.speech("bear", "calm", "Browsers block live share prices from other sites. Install the game on Android, Windows or Linux to play the real markets."))
	for key in Exchange.IDS:
		var r := Exchange.rules(key)
		var c := Kit.card(Kit.CARD, 14, 8)
		var row := Kit.hbox(10)
		var v := Kit.vbox(1)
		v.add_child(Kit.label(r.full, 18, Kit.INK, "bold", true))
		v.add_child(Kit.label(r.pitch, 15, Kit.INK, "body", true))
		if App.places.has(key):
			var w: float = App.places[key][1].worth()
			var sum: String = r.sign + ("%.1f lakh" % (w / 100000.0) if r.india else str(roundi(w)))
			v.add_child(Kit.label("Your account: %s, %s" % [sum, Fmt.signed_pct(w / r.start - 1.0, 1)], 15, Kit.SKY_DEEP, "num", true))
		var how := Kit.label("", 15, Kit.SKY_DEEP, "num", true)
		v.add_child(how)
		row.add_child(v)
		var b := Kit.button("Open", "primary", "", func(): _go(main, key))
		b.accessibility_name = "Open %s" % r.full
		b.custom_minimum_size.x = 84
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not App.can_go_live()
		row.add_child(b)
		c[1].add_child(row)
		col.add_child(c[0])
		follow(how, key, func():
			how.text = progress(key)
			how.visible = how.text != ""
			b.text = "Go" if App.places.has(key) else ("Open" if how.text == "" else ("Look" if App.openings[key].going else "Go on")))
	var t := Kit.card(Kit.BUTTER, 14, 8)
	var row := Kit.hbox(10)
	var v := Kit.vbox(1)
	v.add_child(Kit.label("Tickerton, the practice town", 18, Kit.INK, "bold", true))
	v.add_child(Kit.label("Invented companies. Three years pass in minutes, so you find out quickly whether you were right. Works offline.", 15, Kit.INK, "body", true))
	row.add_child(v)
	var b := Kit.button("Go", "dark", "", func():
		main.close_sheet()
		if not App.enter("town"):
			App.new_season()
		main.show_screen("town"))
	b.custom_minimum_size.x = 84
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	t[1].add_child(row)
	col.add_child(t[0])
	col.add_child(Kit.label("NSE and BSE list mostly the same companies at almost the same prices. Each market you open has its own account.", 14, Kit.INK_SOFT, "body", true))


static func _go(main: Main, key: String) -> void:
	main.close_sheet()
	if App.enter(key):
		main.show_screen("town")
		return
	if not App.openings.has(key) or not App.openings[key].going:
		App.open_market(key)
	show_opening(main, key)


static func show_opening(main: Main, key: String) -> void:
	var j := Joining.new()
	j.main = main
	j.key = key
	main.open_sheet("Opening %s" % Exchange.rules(key).name).add_child(j)


## Calls `fn` whenever that market is a step further, for as long as `node` is on screen.
static func follow(node: Node, key: String, fn: Callable) -> void:
	var me: WeakRef = weakref(node)
	var now := func():
		var n: Node = me.get_ref()
		if n and n.is_inside_tree():  # the player may have left before the finger was up
			fn.call()
	var step := func(k: String):
		if k == key:
			App.when_free(now)
	App.opening.connect(step)
	App.opened.connect(step)
	node.tree_exited.connect(func():
		App.opening.disconnect(step)
		App.opened.disconnect(step))
	fn.call()


## "Opening, 15 of 25", or "" when that market is not being opened.
static func progress(key: String) -> String:
	if not App.openings.has(key):
		return ""
	var o: Opening = App.openings[key]
	return "%s %d of %d" % ["Opening," if o.going else "Stopped at", o.done(), o.total()]


class Joining extends VBoxContainer:
	## Shows how far the fetching is. Closing this changes nothing: App carries on with it.
	static var seen := ""  ## the market whose sheet is on screen
	var main: Main
	var key := ""
	var _bar: AcademyScreen.Progress
	var _count: Label
	var _why: Label
	var _going := true

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_constant_override("separation", 12)
		seen = key
		_build()
		MarketPick.follow(self, key, _step)

	func _exit_tree() -> void:
		seen = ""

	func _build() -> void:
		Kit.clear(self)
		_going = App.openings[key].going
		if _going:
			add_child(Kit.speech("bull", "happy", "Fetching real prices and the latest yearly accounts. The price service likes to be asked slowly, so this takes about a minute. Close this and play on if you like. I'll tell you when the doors open."))
		elif App.openings[key].why != "":
			add_child(Kit.speech("bear", "worried", "The market could not be opened. What has arrived so far is kept."))
		else:
			add_child(Kit.speech("bear", "calm", "Stopped. What has arrived so far is kept, so you can go on from here."))
		_bar = AcademyScreen.Progress.make(0.0, Kit.PLUM_LIGHT, Kit.CARD, 14)
		add_child(_bar)
		_count = Kit.label("", 15, Kit.INK_SOFT, "num")
		add_child(_count)
		_why = Kit.label("", 15, Kit.down(), "semi", true)
		add_child(_why)
		if _going:
			add_child(Kit.button("Play on meanwhile", "primary", "", main.close_sheet))
			add_child(Kit.button("Stop for now", "plain", "", func(): App.stop_opening(key)))
		else:
			add_child(Kit.button("Go on", "primary", "arrows-clockwise", func(): App.open_market(key)))
			add_child(Kit.button("Choose something else", "plain", "", func():
				main.close_sheet()
				MarketPick.open(main)))

	func _step() -> void:
		if App.enter(key):
			main.close_sheet()
			main.show_screen("town")
			return
		if not App.openings.has(key):
			main.close_sheet.call_deferred()  # erased or opened on another device
			return
		var o: Opening = App.openings[key]
		if o.going != _going:
			_build()
		_bar.part = o.done() / float(o.total())
		_bar.queue_redraw()
		_count.text = "%d of %d" % [o.done(), o.total()]
		_why.text = o.why + (" It carries on by itself." if o.going else "")
		_why.visible = o.why != ""


## The rules of the live market being played, in plain words.
static func rules(main: Main) -> void:
	var r := Exchange.now
	var fund: Dictionary = Roster.FUNDS[App.market.s.exchange]
	var col := main.open_sheet("How %s works" % r.name)
	for x in [
		["clock", "Trading hours", "%s, Monday to Friday, except exchange holidays. Orders placed while it is shut fill at the next opening price." % r.hours],
		["receipt", "Costs", "Every buy and sell pays the charges a real one would: transaction tax, stamp duty, exchange fees and GST. Brokerage is taken as zero, as many brokers charge none on shares you hold overnight." if r.india else "Buying is free at most brokers. Selling pays two tiny fees, to the SEC and to FINRA."],
		["warning", "When everything falls", "Trading stops across the whole market if the index moves %s." % r.halts],
		["scales", "Tax", "Profit on shares held under a year is taxed at 20%, and at 12.5% after that, beyond ₹1,25,000 a year. The game estimates it but does not take it." if r.india else "Profit on shares held a year or less is taxed like wages. After that the rate is lower. The game estimates it at 22% and 15% but does not take it."],
		["chart-line-up", "The score to beat", "%s, a real fund that follows the %s." % [fund.full, fund.index]],
		["info", "Where the numbers come from", "Prices, dividends and yearly accounts come from Yahoo Finance. Prices can be late, and any of it can be wrong. The top of the screen shows how old they are."],
	]:
		col.add_child(Kit.bullet(x[0], Kit.SKY_DEEP, "%s. %s" % [x[1], x[2]]))
	col.add_child(Kit.label("Not included: the gap between buying and selling prices, tax on dividends, and the day it takes for shares and money to change hands.", 14, Kit.INK_SOFT, "body", true))
