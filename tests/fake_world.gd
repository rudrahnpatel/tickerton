class_name FakeWorld
## Made-up answers in the price service's format, for tests that must not use the network.

static func quote(key: String, now: int, open: bool, base: float, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var off := 19800 if key != "us" else -18000
	var today := floori((now + off) / 86400.0)
	var st := []
	var q := {"open": [], "high": [], "low": [], "close": []}
	var p := base
	for i in range(700, -1, -1):
		var d := today - i
		if posmod(d + 3, 7) >= 5 and i > 0:
			continue
		var o := p * exp(rng.randfn(0.0, 0.004))
		p *= exp(rng.randfn(0.0003, 0.014))
		st.append(float(d * 86400 + 36000 - off))
		q.open.append(o)
		q.high.append(maxf(o, p) * 1.006)
		q.low.append(minf(o, p) * 0.994)
		q.close.append(p)
	return {"chart": {"error": null, "result": [{"meta": {"currency": "INR" if key != "us" else "USD", "gmtoffset": float(off), "regularMarketTime": float(now - 90 if open else now - 5400),
		"regularMarketPrice": p, "currentTradingPeriod": {"regular": {"start": float(now - 9000), "end": float(now + 3600 if open else now - 5400)}}},
		"timestamp": st, "events": {}, "indicators": {"quote": [q]}}]}}


## Four years; `grow` a year and `margin` shape the story. Money in single units, as published.
static func books(key: String, sales: float, grow: float, margin: float) -> Dictionary:
	var rows := {}
	for i in 4:
		var s := sales * pow(1.0 + grow, i) * 1e6
		var ni := s * margin
		var v := {"TotalRevenue": s, "CostOfRevenue": s * 0.6, "GrossProfit": s * 0.4, "OperatingIncome": ni * 1.45, "InterestExpense": s * 0.01, "TaxProvision": ni * 0.3,
			"NetIncomeCommonStockholders": ni, "ReconciledDepreciation": s * 0.04, "CashAndCashEquivalents": s * 0.1, "AccountsReceivable": s * 0.12, "Inventory": s * 0.1,
			"NetPPE": s * 0.4, "TotalAssets": s * 1.1, "AccountsPayable": s * 0.1, "TotalDebt": s * 0.2, "StockholdersEquity": s * 0.6, "OrdinarySharesNumber": sales * 2e4,
			"OperatingCashFlow": ni * 1.1 + s * 0.03, "CapitalExpenditure": -s * 0.05, "ChangeInReceivables": -s * 0.01, "ChangeInInventory": -s * 0.008, "ChangeInPayable": s * 0.006,
			"CashDividendsPaid": -absf(ni) * 0.3, "RepurchaseOfCapitalStock": -absf(ni) * 0.1, "NetIssuancePaymentsOfDebt": -s * 0.01, "ChangesInCash": s * 0.01}
		for k in v:
			if not rows.has(k):
				rows[k] = []
			rows[k].append({"asOfDate": "%d-03-31" % (2023 + i), "currencyCode": "INR" if key != "us" else "USD", "reportedValue": {"raw": v[k]}})
	var out := []
	for k in rows:
		out.append({"meta": {"type": ["annual" + k]}, "annual" + k: rows[k]})
	return {"timeseries": {"result": out}}


## Open a live market through the same code the real answers go through.
static func join(key: String, open: bool) -> void:
	fetch(key, open)
	App.enter(key)


## Open it without going there. `upto` stops after that many companies' accounts.
static func fetch(key: String, open: bool, upto: int = 99) -> void:
	App.feed.wait_until = 1 << 60
	App.open_market(key)
	prices(key, open)
	var list := Roster.companies(key)
	for i in mini(upto, list.size()):
		App._on_accounts(list[i].symbol, Feed.read_accounts(books(key, 90000.0 / (i + 1), 0.22 - i * 0.025, 0.16 - i * 0.014)))


static func prices(key: String, open: bool) -> void:
	var list := Roster.companies(key)
	var k := 10.0 if key != "us" else 1.0
	for i in list.size():
		App._on_quote(list[i].symbol, Feed.read_quote(quote(key, App.clock(), open, 60.0 * k * (1 + i % 5), i + 1)), true)
	App._on_quote(Roster.FUNDS[key].symbol, Feed.read_quote(quote(key, App.clock(), open, 280.0, 77)), true)
