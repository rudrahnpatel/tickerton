class_name LiveBook
extends Portfolio
## Pretend money on real prices. Orders fill at the price on screen while the exchange is open.
## When it is shut they wait, and fill at the next opening price, whatever that turns out to be.


static func open_live(m: LiveMarket) -> LiveBook:
	var b := LiveBook.new()
	b.market = m
	b.s = Portfolio.open(m).s
	b.s.merge({"orders": [], "seen": m.date(), "track": PackedFloat32Array([m.price(Market.FUND)])})
	return b


static func resume(m: LiveMarket, state: Dictionary) -> LiveBook:
	var b := LiveBook.new()
	b.market = m
	b.s = state
	return b


func fund_track() -> PackedFloat32Array:
	return s.track


## Returns "filled", "waiting" or "refused".
func order(o: Dictionary, now: int) -> String:
	var m: LiveMarket = market
	if m.is_trading(o.id, now):
		return "filled" if _fill(o, m.price(o.id)) > 0 else "refused"
	if o.n <= 0 or (o.side == "sell" and o.n > shares(o.id) - promised(o.id)) or (o.side == "buy" and o.n > max_shares(o.id)):
		return "refused"
	var local := m.local_now(now)
	var today := floori(local / 86400.0)
	var still_to_come: bool = today > s.seen and posmod(local, 86400) < Exchange.now.closes * 60
	o.from = today if still_to_come else today + 1
	s.orders.append(o)
	return "waiting"


func cancel(i: int) -> void:
	s.orders.remove_at(i)


## Shares already promised to waiting sell orders.
func promised(id: int) -> int:
	var n := 0
	for o in s.orders:
		if o.id == id and o.side == "sell":
			n += o.n
	return n


func _spoken_for() -> float:
	var t := 0.0
	for o in s.orders:
		if o.side == "buy":
			t += o.n * market.price(o.id)
	return t


## Cash not yet promised to waiting orders.
func max_shares(id: int) -> int:
	var free: float = s.cash - _spoken_for()
	var p := market.price(id)
	var n := maxi(int(free / p), 0)
	while n > 0 and n * p + fee(id, n, false) > free:
		n -= 1
	return n


func buy(id: int, n: int, reason: String, checks: Array, stop: float = 0.0, goal: float = 0.0) -> bool:
	return _buy_at(id, n, market.price(id), reason, checks, stop, goal)


func _buy_at(id: int, n: int, p: float, reason: String, checks: Array, stop: float, goal: float) -> bool:
	var f := Exchange.cost(n * p, n, false, id == Market.FUND)
	if n <= 0 or n * p + f > s.cash + 0.001:
		return false
	s.cash -= n * p + f
	s.fees += f
	var h: Dictionary = s.holdings.get(id, {"shares": 0, "cost": 0.0, "stop": 0.0, "goal": 0.0, "since": market.day()})
	h.cost = (h.cost * h.shares + n * p) / (h.shares + n)
	h.shares += n
	h.stop = stop if stop > 0.0 else h.stop
	h.goal = goal if goal > 0.0 else h.goal
	s.holdings[id] = h
	s.journal.append({"day": market.day(), "id": id, "n": n, "price": p, "reason": reason, "checks": checks.map(func(c): return [c.ok, c.text]),
		"passed": checks.filter(func(c): return c.ok).size(), "sold": 0, "got": 0.0, "divs": 0.0, "fund": market.price(Market.FUND)})
	return true


func sell(id: int, n: int, why: String = "you", at: float = 0.0) -> bool:
	if not super.sell(id, n, why, at):
		return false
	s.sales[-1].year = (market as LiveMarket).tax_year()
	return true


func _fill(o: Dictionary, p: float) -> int:
	if o.side == "sell":
		var n := mini(o.n, shares(o.id))
		return n if sell(o.id, n, "you", p) else 0
	var n: int = o.n
	while n > 0 and n * p + Exchange.cost(n * p, n, false, o.id == Market.FUND) > s.cash:
		n -= 1  # the price opened higher than the cash allows
	# A stop is a distance below what you pay, so it moves with the real fill.
	return n if _buy_at(o.id, n, p, o.reason, o.checks, p * (1.0 - o.stop) if o.stop > 0.0 else 0.0, 0.0) else 0


## Catch up with everything the exchange has done since the last look.
func sync(now: int) -> void:
	var m: LiveMarket = market
	for d in m.s.fund_bars.dates:
		if d > s.seen:
			if not _all_in(d, now):
				break
			_live_day(d)
	for id in s.holdings.keys():
		if m.is_trading(id, now):
			_exits(id, m.price(id), m.price(id), m.price(id))
	s.worth[-1] = worth()
	s.track[-1] = m.price(Market.FUND)


## A new day is only settled once the shares that matter have reported it too, so an order
## cannot miss its opening price. After half an hour a silent share is taken to be suspended.
func _all_in(d: int, now: int) -> bool:
	var m: LiveMarket = market
	var late: bool = d < m.date() or posmod(m.local_now(now), 86400) > (Exchange.now.opens + 30) * 60
	for id in s.holdings.keys() + s.orders.map(func(o): return o.id):
		if m.bars(id).fetched < m.s.fund_bars.fetched - 300 or (m.bar_on(id, d).is_empty() and not late):
			return false
	return true


func _live_day(d: int) -> void:
	var m: LiveMarket = market
	var nights: int = d - s.seen
	var interest: float = s.cash * Exchange.now.savings * nights / 365.0
	s.cash += interest
	s.interest += interest
	var before: int = s.seen
	s.seen = d
	s.worth[-1] = _worth_on(before)
	s.track[-1] = m.close_on(Market.FUND, before)
	for id in s.holdings.keys():
		var b := m.bars(id)
		for x in b.splits:
			if x[0] > before and x[0] <= d:
				_split(id, x[1])
		for x in b.divs:
			if x[0] > before and x[0] <= d and s.holdings.has(id):
				_dividend(id, x[1])
	for o in s.orders.duplicate():
		var bar := m.bar_on(o.id, d)
		if o.from <= d and not bar.is_empty():
			s.orders.erase(o)
			var n := _fill(o, bar.o)
			var name := title(o.id)
			if n > 0:
				order_filled.emit("%s %d %s at the opening price, %s" % ["Bought" if o.side == "buy" else "Sold", n, name, Fmt.price(bar.o)], true)
			else:
				order_filled.emit("Your order for %s could not be filled" % name, false)
	for id in s.holdings.keys():
		var bar := m.bar_on(id, d)
		if not bar.is_empty():
			_exits(id, bar.o, bar.h, bar.l)
	var top := 0.0
	for id in s.holdings:
		if id >= 0:
			top = maxf(top, weight(id))
	s.crowd += top
	s.crowd_days += 1
	s.worth.append(_worth_on(d))
	s.track.append(m.close_on(Market.FUND, d))


func _worth_on(d: int) -> float:
	var t: float = s.cash
	for id in s.holdings:
		t += s.holdings[id].shares * (market as LiveMarket).close_on(id, d)
	return t


func _exits(id: int, open: float, high: float, low: float) -> void:
	var h: Dictionary = s.holdings[id]
	var at := 0.0
	if h.stop > 0.0 and low <= h.stop:
		at = minf(h.stop, open)
	elif h.goal > 0.0 and high >= h.goal:
		at = maxf(h.goal, open)
	if at > 0.0:
		var gain: float = (at - h.cost) * h.shares
		var stopped: bool = at <= h.stop
		sell(id, h.shares, "stop" if stopped else "goal", at)
		order_filled.emit("%s %s at %s (%s)" % ["Stop-loss sold" if stopped else "Price goal reached: sold", title(id), Fmt.price(at), Fmt.signed_cash(gain)], gain >= 0.0)


func _dividend(id: int, each: float) -> void:
	var h: Dictionary = s.holdings[id]
	var paid: float = each * h.shares
	s.cash += paid
	s.dividends += paid
	h.divs = h.get("divs", 0.0) + paid
	for j in s.journal:
		if j.id == id:
			j.divs += each * (j.n - j.sold)
	order_filled.emit("%s paid you a dividend of %s" % [title(id), Fmt.price(paid)], true)


## Past prices arrive already restated after a split, so what was bought must be restated too.
func _split(id: int, ratio: float) -> void:
	var h: Dictionary = s.holdings[id]
	var total: int = 0
	for j in s.journal:
		if j.id == id and j.n > 0:
			j.n = roundi(j.n * ratio)
			j.sold = roundi(j.sold * ratio)
			j.price /= ratio
			total += j.n - j.sold
	var loose: float = h.shares * ratio - total
	h.shares = total
	h.cost /= ratio
	h.stop /= ratio
	h.goal /= ratio
	s.cash += loose * market.price(id)  # fractions of a share are paid out in cash
	order_filled.emit("%s changed its share count. You now own %d shares" % [title(id), total], true)
	if total <= 0:
		s.holdings.erase(id)


func title(id: int) -> String:
	return Roster.FUNDS[market.s.exchange].name if id < 0 else Companies.now[id].name
