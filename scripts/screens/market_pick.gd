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
		row.add_child(v)
		var b := Kit.button("Go" if App.places.has(key) else "Open", "primary", "", func(): _go(main, key))
		b.accessibility_name = "Open %s" % r.full
		b.custom_minimum_size.x = 84
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not App.can_go_live()
		row.add_child(b)
		c[1].add_child(row)
		col.add_child(c[0])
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
	var col := main.open_sheet("Opening %s" % Exchange.rules(key).name)
	var j := Joining.new()
	j.main = main
	j.key = key
	col.add_child(j)


class Joining extends VBoxContainer:
	## Fetches two years of prices and the latest yearly accounts before the street can open.
	var main: Main
	var key := ""

	func _ready() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_constant_override("separation", 12)
		App.joining.connect(_step)
		App.joined.connect(_done)
		App.join_failed.connect(_fail)
		App.join(key)

	func _exit_tree() -> void:
		App.stop_joining()

	func _step(done: int, total: int) -> void:
		Kit.clear(self)
		add_child(Kit.speech("bull", "happy", "Fetching real prices and the latest yearly accounts. The price service likes to be asked slowly, so this takes about a minute the first time."))
		add_child(AcademyScreen.Progress.make(done / float(total), Kit.PLUM_LIGHT, Kit.CARD, 14))
		add_child(Kit.label("%d of %d" % [done, total], 15, Kit.INK_SOFT, "num"))

	func _done(_key: String) -> void:
		main.close_sheet()
		main.show_screen("town")

	func _fail(why: String) -> void:
		Kit.clear(self)
		add_child(Kit.speech("bear", "worried", "The market could not be opened. %s" % why))
		add_child(Kit.button("Try again", "primary", "arrows-clockwise", func(): App.join(key)))
		add_child(Kit.button("Choose something else", "plain", "", func():
			main.close_sheet()
			MarketPick.open(main)))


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
