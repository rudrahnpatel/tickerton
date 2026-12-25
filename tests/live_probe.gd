extends SceneTree
## Live markets without a network: made-up answers in the price service's format.

var checks := 0
var bad := 0

func ok(what: String, yes: bool, note = "") -> void:
	checks += 1
	if not yes:
		bad += 1
		print("FAIL ", what, "  ", note)

func near(what: String, a: float, b: float, eps := 0.02) -> void:
	ok(what, absf(a - b) <= eps, "%s, wanted %s" % [a, b])

const DAY0 := 20440  # a weekday; bars are made for consecutive dates

func answer(bars: Array, off: int, open_at: int, now: int, cur: String, divs := {}, splits := {}) -> Dictionary:
	var st := []
	var q := {"open": [], "high": [], "low": [], "close": [], "volume": []}
	for i in bars.size():
		st.append(float((DAY0 + i) * 86400 + open_at * 60 - off))
		for k in 4:
			q[["open", "high", "low", "close"][k]].append(null if bars[i] == null else float(bars[i][k]))
	var today := (DAY0 + bars.size() - 1) * 86400 - off
	return {"chart": {"error": null, "result": [{"meta": {"currency": cur, "gmtoffset": float(off), "regularMarketTime": float(now), "regularMarketPrice": float(bars[-1][3]),
		"currentTradingPeriod": {"regular": {"start": float(today + open_at * 60), "end": float(today + open_at * 60 + 375 * 60)}}},
		"timestamp": st, "events": {"dividends": divs, "splits": splits}, "indicators": {"quote": [q]}}]}}

func books(cur: String) -> Dictionary:
	var v := {"TotalRevenue": [800e6, 1000e6], "CostOfRevenue": [480e6, 600e6], "GrossProfit": [320e6, 400e6], "OperatingIncome": [120e6, 160e6], "InterestExpense": [10e6, 12e6],
		"TaxProvision": [28e6, 38e6], "NetIncomeCommonStockholders": [90e6, 120e6], "ReconciledDepreciation": [30e6, 35e6], "CashAndCashEquivalents": [50e6, 70e6],
		"AccountsReceivable": [80e6, 100e6], "Inventory": [60e6, 66e6], "NetPPE": [300e6, 320e6], "TotalAssets": [600e6, 700e6], "AccountsPayable": [40e6, 50e6],
		"TotalDebt": [150e6, 140e6], "StockholdersEquity": [350e6, 440e6], "OrdinarySharesNumber": [10e6, 20.1e6], "OperatingCashFlow": [110e6, 140e6],
		"CapitalExpenditure": [-50e6, -55e6], "ChangeInReceivables": [-10e6, -20e6], "ChangeInInventory": [-5e6, -6e6], "ChangeInPayable": [4e6, 10e6],
		"CashDividendsPaid": [-20e6, -30e6], "RepurchaseOfCapitalStock": [0.0, -10e6], "NetIssuancePaymentsOfDebt": [-10e6, -10e6], "ChangesInCash": [15e6, 20e6]}
	var out := []
	for k in v:
		var rows := [null]
		for i in 2:
			rows.append({"asOfDate": ["2025-03-31", "2026-03-31"][i], "currencyCode": cur, "reportedValue": {"raw": float(v[k][i])}})
		out.append({"meta": {"type": ["annual" + k]}, "annual" + k: rows})
	return {"timeseries": {"result": out}}

func world(key: String, bars: Array, now: int, divs := {}, splits := {}) -> Dictionary:
	var india := key != "us"
	var out := {}
	for x in Roster.companies(key):
		out[x.symbol] = Feed.read_quote(answer(bars, 19800 if india else -18000, 555 if india else 570, now, "INR" if india else "USD", divs, splits))
	var flat := bars.map(func(_b): return [250.0, 250.0, 250.0, 250.0])
	out[Roster.FUNDS[key].symbol] = Feed.read_quote(answer(flat, 19800 if india else -18000, 555 if india else 570, now, "INR" if india else "USD"))
	return out

func feed_all(m: LiveMarket, w: Dictionary, now: int) -> void:
	for k in w:
		m.take_quote(k, w[k], now)

func _init() -> void:
	# accounts add up to the published totals
	var ys := Feed.read_accounts(books("INR"))
	ok("two years", ys.size() == 2)
	for y in ys:
		near("income adds up", y.sales - y.cogs - y.opex - y.interest - y.one_off - y.tax, y.ni)
		near("assets add up", y.cash + y.recv + y.inv + y.fixed + y.rest, y.assets)
		near("both sides match", y.pay + y.debt + y.owe + y.equity, y.assets)
		near("operating cash adds up", y.ni + y.da - y.d_recv - y.d_inv + y.d_pay + y.cf_rest, y.cfo)
		near("cash change adds up", y.fcf - y.div + y.stock + y.d_debt + y.fin_rest, y.d_cash)
	near("a 2-for-1 split is not dilution", ys[1].shares / ys[0].shares - 1.0, 0.005, 0.001)
	ok("junk is refused", Feed.read_quote({"chart": {"result": null}}).is_empty() and Feed.read_quote(null).is_empty() and Feed.read_accounts([]).is_empty())

	for key in ["nse", "bse", "us"]:
		var off := 19800 if key != "us" else -18000
		var op := 555 if key != "us" else 570
		var at := func(i: int, minute: int) -> int: return (DAY0 + i) * 86400 + minute * 60 - off
		var bars := []
		for i in 30:
			bars.append([100.0, 102.0, 98.0, 100.0])
		bars[7] = null  # a day without trading
		var noon: int = at.call(29, 720)
		var b := {}
		for x in Roster.companies(key):
			b[x.symbol] = Feed.read_accounts(books("INR" if key != "us" else "USD"))
		var m := LiveMarket.begin(key, world(key, bars, noon - 60), b, noon)
		var p := LiveBook.open_live(m)
		ok(key + " street", m.s.companies.size() == Roster.companies(key).size() and m.s.companies[0].c.size() == 29)
		ok(key + " open at noon", m.is_open(noon))
		ok(key + " shut at night", not m.is_open(at.call(29, 1200)))
		ok(key + " shut on stale prices", not m.is_open(noon + 3600))
		var a := Analysis.measure(m.s.companies[0], m.price(0))
		near(key + " P/E", a.pe, 100.0 / (120.0 / 20.1))
		near(key + " growth", a.growth, 0.25)
		var start: float = Exchange.now.start
		ok(key + " buys at once", p.order({"id": 0, "side": "buy", "n": 10, "reason": "hunch", "checks": [], "stop": 0.1}, noon) == "filled" and p.shares(0) == 10)
		near(key + " costs", start - p.s.cash - 1000.0, Exchange.cost(1000.0, 10, false))
		near(key + " stop price", p.s.holdings[0].stop, 90.0)

		# after hours: waits, then fills at the next open; dividend and split on the way
		var night: int = at.call(29, 1200)
		ok(key + " waits", p.order({"id": 1, "side": "buy", "n": 5, "reason": "hunch", "checks": [], "stop": 0.0}, night) == "waiting" and p.shares(1) == 0)
		ok(key + " waits to sell", p.order({"id": 0, "side": "sell", "n": 4, "reason": "", "checks": [], "stop": 0.0}, night) == "waiting")
		ok(key + " cannot promise twice", p.order({"id": 0, "side": "sell", "n": 7, "reason": "", "checks": [], "stop": 0.0}, night) == "refused")
		p.sync(night)
		ok(key + " nothing fills at night", p.shares(1) == 0 and p.s.worth.size() == 1)
		bars.append([110.0, 112.0, 108.0, 111.0])
		var ex := {"1": {"amount": 2.0, "date": float(at.call(30, op))}}
		var next: int = at.call(30, 720)
		# the fund reports the new day first; the waiting order must not be lost
		var early: int = at.call(30, op + 2)
		m.take_quote(m.s.fund_symbol, world(key, bars, early - 5)[m.s.fund_symbol], early)
		p.sync(early)
		ok(key + " waits for the share itself", p.s.orders.size() == 2 and p.s.worth.size() == 1)
		feed_all(m, world(key, bars, next - 60, ex), next)
		p.sync(next)
		ok(key + " filled at the open", p.shares(1) == 5 and absf(p.s.holdings[1].cost - 110.0) < 0.01)
		ok(key + " sold at the open", p.shares(0) == 6 and absf(p.s.sales[-1].price - 110.0) < 0.01)
		near(key + " dividend on shares held overnight only", p.s.dividends, 20.0)
		p.sync(next)
		near(key + " dividend paid once", p.s.dividends, 20.0)
		ok(key + " one point a day", p.s.worth.size() == 2 and p.s.track.size() == 2)
		near(key + " worth", p.s.worth[-1], p.worth(), 0.05)

		# a short answer refreshes the latest days and leaves the rest alone
		var size_was: int = m.s.companies[1].c.size()
		var few := bars.slice(-3)
		few[-1] = [110.0, 115.0, 108.0, 114.0]
		var tail := Feed.read_quote(answer(few, off, op, next, "X"))
		for i in 3:
			tail.dates[i] += bars.size() - 3
		m.take_quote(m.s.roster[1].symbol, tail, next, false)
		ok(key + " short answer merges", m.s.companies[1].c.size() == size_was and m.price(1) == 114.0 and m.s.companies[1].c[0] == 100.0)

		# a gap through the stop fills at the open, not at the stop
		bars.append([80.0, 84.0, 79.0, 83.0])
		var later: int = at.call(31, 720)
		feed_all(m, world(key, bars, later - 60, ex), later)
		p.sync(later)
		ok(key + " stop filled at the gap", p.shares(0) == 0 and absf(p.s.sales[-1].price - 80.0) < 0.01, p.s.sales[-1])
		ok(key + " sale has a tax year", p.s.sales[-1].has("year"))

		# a 2-for-1 split: history arrives halved, holdings double
		var was: float = p.worth() - p.s.interest
		var half := bars.map(func(x): return null if x == null else x.map(func(v): return v / 2.0))
		half.append([41.5, 42.0, 41.0, 41.5])
		var last: int = at.call(32, 720)
		feed_all(m, world(key, half, last - 60, {}, {"1": {"numerator": 2.0, "denominator": 1.0, "date": float(at.call(32, op))}}), last)
		p.sync(last)
		ok(key + " split", p.shares(1) == 10 and absf(p.s.holdings[1].cost - 55.0) < 0.01)
		near(key + " split changes nothing", p.worth() - p.s.interest, was)
		var saved = bytes_to_var(var_to_bytes([m.s, p.s]))
		var p2 := LiveBook.resume(LiveMarket.resume(saved[0]), saved[1])
		near(key + " survives saving", p2.worth(), p.worth())
	print("live: %d checks, %d failed" % [checks, bad])
	quit(1 if bad else 0)
