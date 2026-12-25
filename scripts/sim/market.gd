class_name Market
extends RefCounted
## One season of Tickerton: twelve companies, daily prices, news and weather.
## log(price) = log(true value) + gap + buzz + beta * mood, held inside the exchange's daily limit
##   gap   slow mispricing that drifts back to zero over about a year
##   buzz  reaction to noise, gone in weeks
##   mood  the town's weather, shared by everyone

signal news_posted(item: Dictionary)
signal report_day(q: int)
signal season_over

const SEASON_Q := 12
const SEASON_DAYS := SEASON_Q * Biz.DAYS_Q
const PRE_DAYS := Biz.DAYS_Y  ## a year of prices already on the chart at day 0
const FUND := -1
const PULL := 0.0028
const RUN_UP := 8          ## days a market-wide move builds before it makes the news

var s := {}  ## everything that gets saved
var rng := RandomNumberGenerator.new()


static func start(seed_value: int, season: int, exchange: String = "us") -> Market:
	Exchange.use(exchange)
	Companies.now = Companies.LIST
	var m := Market.new()
	m.rng.seed = seed_value
	m.s = {
		"exchange": exchange, "seed": seed_value, "season": season, "year0": 2030 + (season - 1) * 3,
		"day": 0, "mood": 0.0, "wave": {}, "news": [], "next_macro": m.rng.randi_range(35, 70), "next_news": 4,
		"companies": [], "fund": PackedFloat32Array(), "moods": PackedFloat32Array(),
	}
	var types := Companies.deal(m.rng)
	for i in Companies.LIST.size():
		m.s.companies.append(m._open_company(i, types[i]))
	m._write_past()
	return m


static func restore(state: Dictionary, rng_state: int) -> Market:
	Exchange.use(state.exchange)
	Companies.now = Companies.LIST
	var m := Market.new()
	m.s = state
	m.rng.state = rng_state
	return m


func _open_company(i: int, type: String) -> Dictionary:
	var info: Dictionary = Companies.LIST[i]
	var c := Biz.create(rng, type, info.sales * rng.randf_range(0.8, 1.25) * Exchange.now.money_scale, -4)
	c.id = i
	c.lock = 0
	c.band = Exchange.band(c.noise)
	c.buzz = 0.0
	c.trend = 0.0
	c.dividends = 0.0
	c.values = [_value(c)]
	for k in 4:
		Biz.step_quarter(c, rng)
		c.values.append(_value(c))
	return c


func _value(c: Dictionary) -> float:
	return maxf(Biz.true_value(c), 0.04 * c.base_sales * 4.0)


## Prices for the year before the season, arriving at each company's opening gap.
func _write_past() -> void:
	var mood := PackedFloat32Array()
	var x := 0.0
	for d in PRE_DAYS + 1:
		x += -0.008 * x + rng.randfn(0.0, 0.007)
		mood.append(x)
	var end := mood[-1]
	for d in mood.size():
		mood[d] -= end * d / float(PRE_DAYS)  # season opens on a neutral day
	s.moods = mood

	for c in s.companies:
		var gap0: float = c.gap0
		if c.type == "cooked":
			# Priced as if the reported profit were real.
			gap0 = log(maxf(20.0 * Biz.year(c).ni, c.values[4]) / c.values[4])
		elif c.type == "turnaround" and c.twist:
			# Nobody knows yet that the comeback will stall, so it is priced on hope.
			var real: Array = c.margin
			c.margin = c.hoped_margin
			gap0 += clampf(log(_value(c) / c.values[4]), 0.0, 1.3)
			c.margin = real
		c.gap0 = gap0
		c.anchor = 0.0
		c.hold_until = 0
		if c.type == "hype":
			if c.twist:
				gap0 = log(rng.randf_range(1.05, 1.5) * exp(-0.35))
				c.gap0 = gap0
			c.anchor = gap0
			c.hold_until = rng.randi_range(50, 380)
		elif c.type == "cooked":
			c.anchor = gap0
			c.hold_until = 99999
		c.pull = PULL
		var price_then: float = c.values[4] * exp(gap0)
		var scale: float = price_then / (c.shares * _nice_price())
		c.shares *= scale
		for r in c.reports:
			r.shares *= scale
		c.o = PackedFloat32Array()
		c.h = PackedFloat32Array()
		c.l = PackedFloat32Array()
		c.c = PackedFloat32Array()
		var walk := PackedFloat32Array()
		var g := gap0 * 0.45 + rng.randfn(0.0, 0.08)
		for d in PRE_DAYS + 1:
			walk.append(g)
			g += 0.012 * (gap0 - g) + rng.randfn(0.0, c.noise)
		var miss: float = walk[-1] - gap0
		for d in PRE_DAYS + 1:
			var k := mini(d / Biz.DAYS_Q, 3)
			var t := (d - k * Biz.DAYS_Q) / float(Biz.DAYS_Q)
			var lv := lerpf(log(c.values[k]), log(c.values[k + 1]), t)
			var sh: float = c.reports[-5 + k].shares if d < PRE_DAYS else c.shares
			_candle(c, exp(lv + walk[d] - miss * d / float(PRE_DAYS) + c.beta * mood[d]) / sh)
		c.gap = gap0
		c.vlog = log(c.values[4])
		c.erase("values")
		c.tr = 1.0
	var n: int = s.companies.size()
	for d in PRE_DAYS + 1:
		var sum := 0.0
		for c in s.companies:
			sum += c.c[d] / c.c[PRE_DAYS]
		s.fund.append(100.0 * sum / n)


func _nice_price() -> float:
	return exp(rng.randf_range(log(9.0), log(140.0))) * Exchange.now.price_scale


## The sky over town: under -0.2 is a storm, over 0.2 a heatwave.
func weather() -> float:
	return s.mood


## `news` days open most of the way to the new price: results come out overnight,
## so a stop-loss can fill well below its level. Where the exchange caps a day's move, the
## price stops there with `lock` set, and the rest of the move waits for the next day.
func _candle(c: Dictionary, close: float, news: bool = false) -> void:
	var prev: float = c.c[-1] if c.c.size() > 0 else close
	var low := 0.0
	var high := INF
	c.lock = 0
	if c.band > 0.0 and not c.bust:
		low = prev * (1.0 - c.band)
		high = prev * (1.0 + c.band)
		c.lock = -1 if close < low else (1 if close > high else 0)
		if c.lock != 0:
			close = clampf(close, low, high)
			for k in ["o", "h", "l", "c"]:
				c[k].append(close)
			return
	var op: float = prev * pow(close / prev, 0.85 if news else 0.0) * exp(rng.randfn(0.0, c.noise * 0.25))
	var wick: float = c.noise * 0.6
	op = clampf(op, low, high)
	c.o.append(op)
	c.c.append(close)
	c.h.append(minf(maxf(op, close) * exp(absf(rng.randfn(0.0, wick))), high))
	c.l.append(maxf(minf(op, close) * exp(-absf(rng.randfn(0.0, wick))), low))


# --- reading the market ---

## Where a day of the game sits in a company's price history.
func index_at(_id: int, d: int) -> int:
	return PRE_DAYS + d


func is_live() -> bool:
	return false


func day() -> int:
	return s.day


func quarter() -> int:
	return s.day / Biz.DAYS_Q


func is_over() -> bool:
	return s.day >= SEASON_DAYS


func price(id: int) -> float:
	return s.fund[-1] if id == FUND else s.companies[id].c[-1]


func price_ago(id: int, days: int) -> float:
	var a: PackedFloat32Array = s.fund if id == FUND else s.companies[id].c
	return a[maxi(a.size() - 1 - days, 0)]


func change(id: int, days: int = 1) -> float:
	return price(id) / price_ago(id, days) - 1.0


func true_price(id: int) -> float:
	var c: Dictionary = s.companies[id]
	return exp(c.vlog) / c.shares


func average(id: int, days: int, back: int = 0) -> float:
	var a: PackedFloat32Array = s.fund if id == FUND else s.companies[id].c
	var end := maxi(a.size() - back, 1)
	var sum := 0.0
	for i in range(maxi(end - days, 0), end):
		sum += a[i]
	return sum / mini(days, end)


## Calendar label for a quarter index, e.g. q=0 -> "Q4 2029", or "Q3 FY30" in India.
func quarter_name(q: int) -> String:
	var n: int = s.year0 * 4 + q - 1
	return Exchange.quarter_name(n)


func date_text() -> String:
	var into: int = s.day % Biz.DAYS_Q
	return "%s, week %d" % [quarter_name(quarter() + 1), into / 5 + 1]


# --- time ---

func step_day() -> void:
	if is_over():
		return
	s.day += 1
	s.mood += -0.008 * s.mood + rng.randfn(0.0, 0.007)
	_maybe_news()
	for c in s.companies:
		_move(c)
	var reporting: bool = s.day % Biz.DAYS_Q == 0
	if reporting:
		for c in s.companies:
			_report(c)
	for c in s.companies:
		var before: float = c.c[-1]
		var was: int = c.lock
		var now: float = 0.01 if c.bust else exp(c.vlog + c.gap + c.buzz + c.beta * s.mood) / c.shares
		_candle(c, maxf(now, 0.01), reporting)
		if c.lock != 0 and c.lock != was:
			_post_limit(c)
		c.tr *= (c.c[-1] + (c.last_div if reporting else 0.0)) / before
	var sum := 0.0
	for c in s.companies:
		sum += c.tr
	s.fund.append(100.0 * sum / s.companies.size())
	s.moods.append(s.mood)
	_maybe_halt()
	if reporting:
		report_day.emit(quarter())
	if is_over():
		season_over.emit()


func _move(c: Dictionary) -> void:
	if c.bust:
		return
	c.trend = c.trend * 0.97 + rng.randfn(0.0, c.noise * 0.028)
	var target: float = c.anchor if s.day < c.hold_until else 0.0
	if s.day == c.hold_until:
		c.pull = 0.011  # the party ends faster than it started
	c.gap += c.pull * (target - c.gap) + c.trend + rng.randfn(0.0, c.noise)
	c.buzz *= 0.965
	c.vlog += log(1.0 + Biz.REQUIRED_RETURN) / Biz.DAYS_Y


func _report(c: Dictionary) -> void:
	c.last_div = 0.0
	if c.bust:
		return
	if c.type == "cooked" and not c.exposed and quarter() >= 2 and rng.randf() < 0.15:
		c.exposed = true
		c.band = Exchange.band(c.noise, true)
		c.hold_until = 0
		c.anchor = 0.0
		c.gap = 0.10
		c.buzz = -0.12
		_post("signal", c.id, "Auditors refuse to sign {n}'s accounts", "Many 'sales' were never paid for and never real. Past profits are being struck out.", "hint")
	var r := Biz.step_quarter(c, rng, c.c[-1])
	var fresh := _value(c)
	var jump := clampf(log(fresh) - c.vlog, -0.7, 0.7)
	c.vlog += jump
	c.gap += -0.35 * jump + rng.randfn(0.0, c.noise)
	c.last_div = r.div / r.shares
	# A borrower whose profit no longer covers its interest can go under.
	var y := Biz.year(c)
	if y.ebit < y.interest * 1.1 and c.debt > c.equity * 0.8:
		c.strain += 1
	else:
		c.strain = 0
	if c.strain >= 3 and quarter() >= 4 and rng.randf() < 0.13:
		c.bust = true
		_post("signal", c.id, "{n} runs out of money", "Lenders take the keys. Shareholders are last in line, and nothing is left for them.", "hint")


# --- news ---

func _maybe_news() -> void:
	var d: int = s.day
	# Market-wide moves start before anyone writes about them. By the time the
	# headline appears most of the move is over, so chasing it earns nothing.
	if d == s.next_macro - RUN_UP:
		var i := rng.randi() % NewsItems.MACRO.size()
		s.wave = {"i": i, "size": NewsItems.MACRO[i].s * rng.randf_range(0.8, 1.2)}
	if not s.wave.is_empty():
		s.mood = clampf(s.mood + s.wave.size * (0.09 if d < s.next_macro else 0.28), -0.45, 0.35)
	if d >= s.next_macro:
		var m: Dictionary = NewsItems.MACRO[s.wave.i]
		s.wave = {}
		s.next_macro = d + rng.randi_range(55, 110)
		_post("macro", -1, m.t, m.b, "macro")
	if d >= s.next_news and d % Biz.DAYS_Q != 0:
		s.next_news = d + rng.randi_range(6, 16)
		var alive: Array = s.companies.filter(func(c): return not c.bust)
		var c: Dictionary = alive[rng.randi() % alive.size()]
		var roll := rng.randf()
		if roll < 0.30 and NewsItems.HINTS.has(c.type) and not c.exposed:
			var list: Array = NewsItems.HINTS[c.type]
			var h: Dictionary = list[rng.randi() % list.size()]
			c.buzz += h.s
			_post("hint", c.id, h.t, h.b, "hint")
		elif roll < 0.55:
			var x: Dictionary = NewsItems.SIGNAL[rng.randi() % NewsItems.SIGNAL.size()]
			var before := _value(c)
			c.base_sales *= 1.0 + x.sales
			c.growth_shock += x.growth
			c.margin_shock += x.margin
			var delta := clampf(log(_value(c) / before), -0.35, 0.35)
			c.vlog += delta
			c.gap -= delta * 0.4  # the crowd only half reacts at first
			_post("signal", c.id, x.t, x.b, "signal")
		else:
			var info: Dictionary = Companies.LIST[c.id]
			if rng.randf() < 0.35:
				var up := rng.randf() < 0.5
				c.buzz += (0.09 if up else -0.09) * rng.randf_range(0.8, 1.4)
				_post("noise", c.id, info.buzz_up if up else info.buzz_down, "Everyone is talking about it.", "noise")
			else:
				var x: Dictionary = NewsItems.NOISE[rng.randi() % NewsItems.NOISE.size()]
				c.buzz += x.s * rng.randf_range(0.8, 1.4)
				_post("noise", c.id, x.t, x.b, "noise")


## A crash (or in India a leap) big enough to stop the whole market.
func _maybe_halt() -> void:
	var move: float = exp(s.moods[-1] - s.moods[-2]) - 1.0
	var level := Exchange.halted(move)
	if level > 0.0:
		var how := "fell" if move < 0.0 else "jumped"
		_post("halt", -1, "Trading halted across the whole market", "The index %s through its %d%% limit, so every exchange stopped to let people think. By the close it had moved %s." % [how, roundi(level * 100.0), Fmt.signed_pct(move)], "halt")


func _post_limit(c: Dictionary) -> void:
	var cap := Fmt.pct(c.band)
	if c.lock < 0:
		_post("limit", c.id, "{n} is locked at its lower limit", "It may not fall more than %s in a day, and at that price nobody is buying. Owners cannot sell." % cap, "limit")
	else:
		_post("limit", c.id, "{n} is locked at its upper limit", "It may not rise more than %s in a day, and at that price nobody is selling." % cap, "limit")


func _post(kind: String, id: int, title: String, body: String, verdict: String) -> void:
	var n: String = Companies.now[id].name if id >= 0 else ""
	var item := {"day": s.day, "id": id, "kind": kind, "title": title.replace("{n}", n), "body": body.replace("{n}", n), "verdict": verdict}
	s.news.append(item)
	news_posted.emit(item)
