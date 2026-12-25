class_name LiveMarket
extends Market
## A real exchange, right now. Prices, candles, dividends and accounts come from Feed; time is
## the real clock, so nothing here can be fast-forwarded.

const STALE := 40 * 60  ## a "live" price older than this means the exchange is not trading


## `quotes` and `books` are keyed by symbol. Companies missing either are left off the street.
static func begin(exchange: String, quotes: Dictionary, books: Dictionary, now: int) -> LiveMarket:
	Exchange.use(exchange)
	var m := LiveMarket.new()
	var fund: Dictionary = Roster.FUNDS[exchange]
	m.s = {"live": true, "exchange": exchange, "roster": [], "companies": [], "news": [], "mood": 0.0, "version": 0, "checked": 0,
		"fund_symbol": fund.symbol, "fund": PackedFloat32Array(), "opened": 0}
	for x in Roster.companies(exchange):
		if quotes.has(x.symbol) and books.has(x.symbol) and fits(quotes[x.symbol], books[x.symbol]):
			m._move_in(x, quotes[x.symbol], books[x.symbol], now)
	m.take_quote(fund.symbol, quotes[fund.symbol], now)
	m.s.checked = floori(m.local_now(now) / 86400.0)
	m.s.opened = m.s.fund_bars.dates[-1]
	Companies.now = m.s.roster
	return m


## Two years of accounts are needed to compare, in the same currency as the price.
static func fits(q: Dictionary, years: Array) -> bool:
	return years.size() >= 2 and years[-1].currency == q.currency


static func resume(state: Dictionary) -> LiveMarket:
	Exchange.use(state.exchange)
	Companies.now = state.roster
	var m := LiveMarket.new()
	m.s = state
	return m


func is_live() -> bool:
	return true


func symbols() -> Array:
	return s.roster.map(func(x): return x.symbol) + [s.fund_symbol]


func find(symbol: String) -> int:
	for i in s.roster.size():
		if s.roster[i].symbol == symbol:
			return i
	return FUND


## A whole history replaces what we had. A short answer only refreshes the latest days.
func take_quote(symbol: String, q: Dictionary, now: int, whole: bool = true) -> void:
	var id := find(symbol)
	q.fetched = now
	if whole:
		q.whole = floori((now + int(q.offset)) / 86400.0)
	else:
		var old := bars(id)
		var keep: int = old.dates.bsearch(q.dates[0])
		for k in ["dates", "o", "h", "l", "c"]:
			var a = old[k].slice(0, keep)
			a.append_array(q[k])
			q[k] = a
		for k in ["divs", "splits"]:
			q[k] = old[k] + q[k].filter(func(x): return not old[k].any(func(y): return y[0] == x[0]))
	if id == FUND:
		q.whole = q.get("whole", s.get("fund_bars", {}).get("whole", 0))
		s.fund_bars = q
		s.fund = q.c
	else:
		s.companies[id].merge(q, true)
	_feel()


## Once a day the whole history is fetched again, because a share split rewrites all of it.
func needs_whole(symbol: String, now: int) -> bool:
	return bars(find(symbol)).whole < floori(local_now(now) / 86400.0)


## By the clock alone: is this a weekday between the opening bell and twenty minutes past the close?
func trading_hours(now: int) -> bool:
	var local := local_now(now)
	var minute := posmod(local, 86400) / 60
	return posmod(floori(local / 86400.0) + 3, 7) < 5 and minute >= Exchange.now.opens and minute < Exchange.now.closes + 20


func take_accounts(symbol: String, years: Array) -> void:
	var c: Dictionary = s.companies[find(symbol)]
	if not c.years.is_empty() and years[-1].date > c.years[-1].date:
		_post("signal", c.id, "{n} has published its yearly accounts", "Fresh numbers are in Reports. Check whether your reasons still hold.", "live")
	if c.years.is_empty() or years.hash() != c.years.hash():
		c.years = years
		s.version += 1


## Companies that belong on this street but have not been fetched yet.
func missing() -> Array:
	var have := symbols()
	return Roster.companies(s.exchange).filter(func(x): return not have.has(x.symbol))


## Half of what a missing company needs. Once both halves are in, it moves in.
func offer(symbol: String, what: String, data: Variant, now: int) -> bool:
	var late: Dictionary = s.get_or_add("late", {}).get_or_add(symbol, {})
	late[what] = data
	if not (late.has("quote") and late.has("years") and fits(late.quote, late.years)):
		return false
	for x in missing():
		if x.symbol == symbol:
			_move_in(x, late.quote, late.years, now)
			s.late.erase(symbol)
			return true
	return false


func _move_in(x: Dictionary, q: Dictionary, years: Array, now: int) -> void:
	s.companies.append({"id": s.roster.size(), "lock": 0, "band": 0.0, "bust": false, "exposed": false, "type": "real", "tr": 1.0, "years": []})
	s.roster.append(x)
	take_accounts(x.symbol, years)
	take_quote(x.symbol, q, now)


## The sky follows how far the real index has moved in a month.
func _feel() -> void:
	if s.fund.size() > 21:
		s.mood = clampf(log(s.fund[-1] / s.fund[-22]) * 2.4, -0.45, 0.45)


# --- the clock ---

func bars(id: int) -> Dictionary:
	return s.fund_bars if id == FUND else s.companies[id]


## The last date the exchange traded, as days since 1970.
func date() -> int:
	return s.fund_bars.dates[-1]


func day() -> int:
	return date() - s.opened


func quarter() -> int:
	return s.version


func is_over() -> bool:
	return false


func step_day() -> void:
	pass


## Whether orders can be filled right now: trading hours, and prices that are really moving.
func is_open(now: int) -> bool:
	var q: Dictionary = s.fund_bars
	return now >= q.start and now < q.end and now - newest() < STALE


## The same for one share, which can be suspended on its own.
func is_trading(id: int, now: int) -> bool:
	return is_open(now) and now - int(bars(id).time) < STALE


func newest() -> int:
	var t: int = s.fund_bars.time
	for c in s.companies:
		t = maxi(t, c.time)
	return t


func local_now(now: int) -> int:
	return now + int(s.fund_bars.offset)


func bar_on(id: int, d: int) -> Dictionary:
	var b := bars(id)
	var i: int = b.dates.bsearch(d)
	if i >= b.dates.size() or b.dates[i] != d:
		return {}
	return {"o": b.o[i], "h": b.h[i], "l": b.l[i], "c": b.c[i]}


func close_on(id: int, d: int) -> float:
	var b := bars(id)
	var i: int = b.dates.bsearch(d, false) - 1
	return b.c[maxi(i, 0)]


## Tax years start in April in India and in January in the US.
func tax_year() -> int:
	var t := Time.get_date_dict_from_unix_time(date() * 86400)
	return t.year - (1 if Exchange.now.india and t.month < 4 else 0)


func index_at(id: int, d: int) -> int:
	return maxi(bars(id).dates.bsearch(d + int(s.opened), false) - 1, 0)


func date_text() -> String:
	return "since " + date_name(s.opened)


## [heading, detail] for the top bar.
func status(now: int, trouble: String) -> Array:
	var old := (now - newest()) / 60
	if trouble != "":
		return ["No new prices", "last at %s" % when(newest())]
	if is_open(now):
		return ["Open", "prices just in" if old < 2 else "prices %d min old" % old]
	var minute := posmod(local_now(now), 86400) / 60
	if trading_hours(now) and minute < Exchange.now.closes:
		return ["Waiting", "no fresh prices yet"] if minute < Exchange.now.opens + 45 else ["Shut", "a holiday, or prices are late"]
	return ["Shut", "closed %s" % when(newest())]


## A moment on the exchange's own clock: "3:29 pm, 24 Dec".
func when(unix: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(local_now(unix))
	return "%d:%02d %s, %s" % [posmod(t.hour - 1, 12) + 1, t.minute, "am" if t.hour < 12 else "pm", date_name(floori(local_now(unix) / 86400.0)).left(-5)]


static func date_name(d: int) -> String:
	var t := Time.get_date_dict_from_unix_time(d * 86400)
	return "%d %s %d" % [t.day, ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][t.month - 1], t.year]
