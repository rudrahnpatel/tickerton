class_name Portfolio
extends RefCounted
## The player's money: cash, holdings, orders and a journal of decisions.

signal order_filled(text: String, good: bool)

var s := {}
var market: Market


static func open(m: Market) -> Portfolio:
	var p := Portfolio.new()
	p.market = m
	p.s = {
		"cash": Exchange.now.start, "holdings": {}, "journal": [], "sales": [], "fees": 0.0, "interest": 0.0,
		"dividends": 0.0, "worth": PackedFloat32Array([Exchange.now.start]), "crowd": 0.0, "crowd_days": 0,
	}
	return p


static func restore(m: Market, state: Dictionary) -> Portfolio:
	var p := Portfolio.new()
	p.market = m
	p.s = state
	return p


## What the trade costs on top: broker, exchange and taxes on the trade itself.
func fee(id: int, n: int, selling: bool, at: float = 0.0) -> float:
	return Exchange.cost(n * (at if at > 0.0 else market.price(id)), n, selling, id == Market.FUND)


## -1 when nobody will buy today, 1 when nobody will sell, else 0.
func locked(id: int) -> int:
	return 0 if id < 0 else market.s.companies[id].lock


func worth() -> float:
	var t: float = s.cash
	for id in s.holdings:
		t += s.holdings[id].shares * market.price(id)
	return t


## What the index fund was worth on each day that `s.worth` was recorded.
func fund_track() -> PackedFloat32Array:
	return market.s.fund.slice(Market.PRE_DAYS)


func title(id: int) -> String:
	return "Town Fund" if id < 0 else Companies.now[id].name


func shares(id: int) -> int:
	return s.holdings[id].shares if s.holdings.has(id) else 0


func max_shares(id: int) -> int:
	var p := market.price(id)
	var n := int(s.cash / p)
	while n > 0 and n * p + fee(id, n, false) > s.cash:
		n -= 1
	return n


func weight(id: int) -> float:
	return shares(id) * market.price(id) / worth()


## Buy whole shares. `checks` is the reality check shown on the ticket, kept for the review.
func buy(id: int, n: int, reason: String, checks: Array, stop: float = 0.0, goal: float = 0.0) -> bool:
	var p := market.price(id)
	var cost := n * p
	var f := fee(id, n, false)
	if n <= 0 or cost + f > s.cash + 0.001 or locked(id) > 0 or (id >= 0 and market.s.companies[id].bust):
		return false
	s.cash -= cost + f
	s.fees += f
	var h: Dictionary = s.holdings.get(id, {"shares": 0, "cost": 0.0, "stop": 0.0, "goal": 0.0, "since": market.day()})
	h.cost = (h.cost * h.shares + cost) / (h.shares + n)
	h.shares += n
	h.stop = stop if stop > 0.0 else h.stop
	h.goal = goal if goal > 0.0 else h.goal
	s.holdings[id] = h
	var passed := checks.filter(func(c): return c.ok).size()
	s.journal.append({"day": market.day(), "id": id, "n": n, "price": p, "reason": reason,
		"checks": checks.map(func(c): return [c.ok, c.text]), "passed": passed, "sold": 0, "got": 0.0, "divs": 0.0})
	return true


func sell(id: int, n: int, why: String = "you", at: float = 0.0) -> bool:
	if n <= 0 or n > shares(id) or locked(id) < 0:
		return false
	var p := at if at > 0.0 else market.price(id)
	var h: Dictionary = s.holdings[id]
	var f := minf(fee(id, n, true, p), n * p)
	s.cash += n * p - f
	s.fees += f
	h.shares -= n
	var lots := []
	var left := n
	for j in s.journal:  # first in, first out
		if j.id == id and left > 0 and j.n > j.sold:
			var k := mini(left, j.n - j.sold)
			j.sold += k
			j.got += k * p
			left -= k
			lots.append([market.day() - j.day, k * (p - j.price)])
	s.sales.append({"day": market.day(), "id": id, "n": n, "price": p, "gain": n * (p - h.cost) - f, "why": why, "lots": lots})
	if h.shares == 0:
		s.holdings.erase(id)
	return true


func set_exits(id: int, stop: float, goal: float) -> void:
	if s.holdings.has(id):
		s.holdings[id].stop = stop
		s.holdings[id].goal = goal


## Call once after every market day.
func end_of_day() -> void:
	var interest: float = s.cash * Exchange.now.savings / Biz.DAYS_Y
	s.cash += interest
	s.interest += interest
	var reporting: bool = market.day() % Biz.DAYS_Q == 0
	for id in s.holdings.keys():
		if id < 0:
			continue
		var c: Dictionary = market.s.companies[id]
		var h: Dictionary = s.holdings[id]
		if reporting and c.last_div > 0.0:
			var paid: float = c.last_div * h.shares
			s.cash += paid
			s.dividends += paid
			h.divs = h.get("divs", 0.0) + paid
			for j in s.journal:
				if j.id == id:
					j.divs += c.last_div * (j.n - j.sold)
		var name: String = Companies.now[id].name
		if c.lock < 0 and h.stop > 0.0 and c.l[-1] <= h.stop:
			if not h.get("stuck", false):
				h.stuck = true
				order_filled.emit("Your stop on %s is stuck: nobody is buying at the lower limit" % name, false)
		elif h.stop > 0.0 and c.l[-1] <= h.stop:
			# A gap down fills at the open, below the stop. Stops limit losses, they do not cap them.
			var at := minf(h.stop, c.o[-1])
			var gain: float = (at - h.cost) * h.shares
			sell(id, h.shares, "stop", at)
			order_filled.emit("Stop-loss sold %s at %s (%s)" % [name, Fmt.price(at), Fmt.signed_cash(gain)], gain >= 0.0)
		elif h.goal > 0.0 and c.h[-1] >= h.goal:
			var at := maxf(h.goal, c.o[-1])
			var gain: float = (at - h.cost) * h.shares
			sell(id, h.shares, "goal", at)
			order_filled.emit("Price goal reached: sold %s at %s (%s)" % [name, Fmt.price(at), Fmt.signed_cash(gain)], gain >= 0.0)
	var w := worth()
	s.worth.append(w)
	var top := 0.0
	for id in s.holdings:
		if id >= 0:
			top = maxf(top, weight(id))
	s.crowd += top
	s.crowd_days += 1


## Money made on one journal entry, counting shares still held at today's price.
func entry_return(j: Dictionary) -> float:
	var value: float = j.got + (j.n - j.sold) * market.price(j.id) + j.divs
	return value / (j.n * j.price) - 1.0
