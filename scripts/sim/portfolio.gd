class_name Portfolio
extends RefCounted
## The player's money: cash, holdings, orders and a journal of decisions.

signal order_filled(text: String, good: bool)

const START_CASH := 10000.0
const FEE_RATE := 0.0025
const FEE_MIN := 1.0
const SAVINGS_RATE := 0.02

var s := {}
var market: Market


static func open(m: Market) -> Portfolio:
	var p := Portfolio.new()
	p.market = m
	p.s = {
		"cash": START_CASH, "holdings": {}, "journal": [], "sales": [], "fees": 0.0, "interest": 0.0,
		"dividends": 0.0, "worth": PackedFloat32Array([START_CASH]), "crowd": 0.0, "crowd_days": 0,
	}
	return p


static func restore(m: Market, state: Dictionary) -> Portfolio:
	var p := Portfolio.new()
	p.market = m
	p.s = state
	return p


static func fee(amount: float) -> float:
	return maxf(FEE_MIN, amount * FEE_RATE)


func worth() -> float:
	var t: float = s.cash
	for id in s.holdings:
		t += s.holdings[id].shares * market.price(id)
	return t


func shares(id: int) -> int:
	return s.holdings[id].shares if s.holdings.has(id) else 0


func max_shares(id: int) -> int:
	var p := market.price(id)
	var n := int(s.cash / (p * (1.0 + FEE_RATE)))
	while n > 0 and n * p + fee(n * p) > s.cash:
		n -= 1
	return n


func weight(id: int) -> float:
	return shares(id) * market.price(id) / worth()


## Buy whole shares. `checks` is the reality check shown on the ticket, kept for the review.
func buy(id: int, n: int, reason: String, checks: Array, stop: float = 0.0, goal: float = 0.0) -> bool:
	var p := market.price(id)
	var cost := n * p
	var f := fee(cost)
	if n <= 0 or cost + f > s.cash + 0.001 or (id >= 0 and market.s.companies[id].bust):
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
	if n <= 0 or n > shares(id):
		return false
	var p := at if at > 0.0 else market.price(id)
	var h: Dictionary = s.holdings[id]
	var f := minf(fee(n * p), n * p)
	s.cash += n * p - f
	s.fees += f
	s.sales.append({"day": market.day(), "id": id, "n": n, "price": p, "gain": n * (p - h.cost) - f, "why": why})
	h.shares -= n
	var left := n
	for j in s.journal:  # first in, first out
		if j.id == id and left > 0 and j.n > j.sold:
			var k := mini(left, j.n - j.sold)
			j.sold += k
			j.got += k * p
			left -= k
	if h.shares == 0:
		s.holdings.erase(id)
	return true


func set_exits(id: int, stop: float, goal: float) -> void:
	if s.holdings.has(id):
		s.holdings[id].stop = stop
		s.holdings[id].goal = goal


## Call once after every market day.
func end_of_day() -> void:
	var interest: float = s.cash * SAVINGS_RATE / Biz.DAYS_Y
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
		var name: String = Companies.LIST[id].name
		if h.stop > 0.0 and c.l[-1] <= h.stop:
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
