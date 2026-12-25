class_name Feed
extends Node
## Fetches real prices and real accounts from Yahoo Finance's public pages, one at a time.
## When the service says it is asked too often, we wait longer after each refusal.
## Nothing about the player is sent: only the symbol being looked up.

signal quote(symbol: String, q: Dictionary, whole: bool)  ## whole: two years, not just the latest days
signal accounts(symbol: String, years: Array)
signal failed(symbol: String, kind: String, why: String)

const HOST := "https://query1.finance.yahoo.com"
const LINES := ["TotalRevenue", "OperatingRevenue", "CostOfRevenue", "GrossProfit", "OperatingIncome", "EBIT", "InterestExpense", "TaxProvision",
	"NetIncomeCommonStockholders", "ReconciledDepreciation", "CashCashEquivalentsAndShortTermInvestments", "CashAndCashEquivalents",
	"AccountsReceivable", "Receivables", "Inventory", "NetPPE", "TotalAssets", "AccountsPayable", "TotalDebt", "StockholdersEquity",
	"OrdinarySharesNumber", "OperatingCashFlow", "CapitalExpenditure", "ChangeInReceivables", "ChangeInInventory", "ChangeInPayable",
	"CashDividendsPaid", "IssuanceOfCapitalStock", "RepurchaseOfCapitalStock", "NetIssuancePaymentsOfDebt", "ChangesInCash"]
const GAP := 0.6           ## seconds between requests, which go out one at a time
const TRIES := 5

var wait_until := 0.0      ## after a refusal, no requests before this time
var _strikes := 0
var _queue := []
var _busy := 0


func ask_quote(symbol: String, whole: bool = true) -> void:
	_push(symbol, "quote", "%s/v8/finance/chart/%s?interval=1d&range=%s&events=div%%2Csplit" % [HOST, symbol.uri_encode(), "2y" if whole else "5d"], whole)


func ask_accounts(symbol: String) -> void:
	var now := int(Time.get_unix_time_from_system())
	var types := ",".join(LINES.map(func(x): return "annual" + x))
	_push(symbol, "accounts", "%s/ws/fundamentals-timeseries/v1/finance/timeseries/%s?type=%s&period1=%d&period2=%d" % [HOST, symbol.uri_encode(), types.uri_encode(), now - 7 * 31557600, now], true)


func idle() -> bool:
	return _queue.is_empty() and _busy == 0


func _push(symbol: String, kind: String, url: String, whole: bool) -> void:
	for x in _queue:
		if x[0] == symbol and x[1] == kind:
			return
	_queue.append([symbol, kind, url, whole, 1])


func _process(_delta: float) -> void:
	if _busy == 0 and not _queue.is_empty() and Time.get_unix_time_from_system() >= wait_until:
		_send(_queue.pop_front())


func _send(job: Array) -> void:
	var r := HTTPRequest.new()
	r.timeout = 15.0
	add_child(r)
	_busy += 1
	wait_until = Time.get_unix_time_from_system() + GAP
	r.request_completed.connect(func(result: int, code: int, _h, body: PackedByteArray):
		_busy -= 1
		r.queue_free()
		_done(job, result, code, body))
	if r.request(job[2], ["Accept: application/json", "User-Agent: Tickerton/1.0"]) != OK:
		_busy -= 1
		r.queue_free()
		failed.emit(job[0], job[1], "The request could not be sent.")


func _done(job: Array, result: int, code: int, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		failed.emit(job[0], job[1], "No connection to the price service.")
		return
	if code != 200:
		_strikes += 1
		wait_until = Time.get_unix_time_from_system() + minf(1.5 * pow(2.0, _strikes - 1), 600.0)
		if (code == 429 or code >= 500) and job[4] < TRIES:
			job[4] += 1
			_queue.append(job)
			return
		failed.emit(job[0], job[1], "The price service asked us to slow down." if code == 429 else "The price service answered with error %d." % code)
		return
	_strikes = 0
	var data = JSON.parse_string(body.get_string_from_utf8())
	if job[1] == "quote":
		var q := read_quote(data)
		if q.is_empty():
			failed.emit(job[0], job[1], "The price service sent something unreadable.")
		else:
			quote.emit(job[0], q, job[3])
	else:
		var years := read_accounts(data)
		if years.size() < 2:
			failed.emit(job[0], job[1], "No usable accounts were found.")
		else:
			accounts.emit(job[0], years)


# --- reading the answers ---

static func _dig(d: Variant, path: Array) -> Variant:
	for k in path:
		if d is Dictionary and d.has(k):
			d = d[k]
		elif d is Array and k is int and k < d.size():
			d = d[k]
		else:
			return null
	return d


## {price, time, start, end, offset, currency, dates, o, h, l, c, divs, splits} or {}.
## Dates are whole days since 1970 on the exchange's own calendar.
static func read_quote(data: Variant) -> Dictionary:
	var r = _dig(data, ["chart", "result", 0])
	var meta = _dig(r, ["meta"])
	var stamps = _dig(r, ["timestamp"])
	var bars = _dig(r, ["indicators", "quote", 0])
	if not (meta is Dictionary and stamps is Array and bars is Dictionary and meta.get("regularMarketPrice") is float and meta.get("regularMarketTime") is float):
		return {}
	var off := int(meta.get("gmtoffset", 0))
	var q := {"price": float(meta.regularMarketPrice), "time": int(meta.regularMarketTime), "offset": off, "currency": str(meta.get("currency", "")),
		"start": 0, "end": 0, "dates": PackedInt32Array(), "o": PackedFloat32Array(), "h": PackedFloat32Array(),
		"l": PackedFloat32Array(), "c": PackedFloat32Array(), "divs": [], "splits": []}
	var hours = _dig(meta, ["currentTradingPeriod", "regular"])
	if hours is Dictionary:
		q.start = int(hours.get("start", 0))
		q.end = int(hours.get("end", 0))
	var today := local_date(q.time, off)
	for i in stamps.size():
		var v := []
		var running: bool = stamps[i] is float and local_date(int(stamps[i]), off) == today  # may still lack its close
		for k in ["open", "high", "low", "close"]:
			var x = _dig(bars, [k, i])
			v.append(float(x) if x is float and x > 0.0 else (q.price if running else 0.0))
		if v.has(0.0) or not stamps[i] is float:
			continue  # days without trading come back empty
		var d := local_date(int(stamps[i]), off)
		if q.dates.size() > 0 and q.dates[-1] == d:  # the running day can be listed twice
			for k in ["dates", "o", "h", "l", "c"]:
				q[k].resize(q[k].size() - 1)
		q.dates.append(d)
		q.o.append(v[0])
		q.h.append(maxf(maxf(v[1], v[0]), v[3]))
		q.l.append(minf(minf(v[2], v[0]), v[3]))
		q.c.append(v[3])
	if q.dates.is_empty() or q.price <= 0.0:
		return {}
	if today > q.dates[-1]:  # traded today, but the day has no bar yet
		q.dates.append(today)
		for k in ["o", "h", "l", "c"]:
			q[k].append(q.price)
	if today == q.dates[-1]:
		q.c[-1] = q.price
		q.h[-1] = maxf(q.h[-1], q.price)
		q.l[-1] = minf(q.l[-1], q.price)
	var divs = _dig(r, ["events", "dividends"])
	if divs is Dictionary:
		for k in divs:
			q.divs.append([local_date(int(divs[k].date), off), float(divs[k].amount)])
	var splits = _dig(r, ["events", "splits"])
	if splits is Dictionary:
		for k in splits:
			if float(splits[k].denominator) > 0.0:
				q.splits.append([local_date(int(splits[k].date), off), float(splits[k].numerator) / float(splits[k].denominator)])
	return q


static func local_date(unix: int, offset: int) -> int:
	return floori((unix + offset) / 86400.0)


## Yearly accounts, oldest first, in millions, laid out the way the report screens expect.
## Lines the company reports but the game has no row for are kept as "everything else", so
## every column still adds up to the published totals.
static func read_accounts(data: Variant) -> Array:
	var rows = _dig(data, ["timeseries", "result"])
	if not rows is Array:
		return []
	var by := {}
	for r in rows:
		var type = _dig(r, ["meta", "type", 0])
		if not (type is String and r.get(type) is Array):
			continue
		for x in r[type]:
			var raw = _dig(x, ["reportedValue", "raw"])
			if raw is float:
				if not by.has(x.asOfDate):
					by[x.asOfDate] = {"currency": str(x.get("currencyCode", ""))}
				by[x.asOfDate][String(type).trim_prefix("annual")] = float(raw) / 1.0e6
	var out := []
	var dates := by.keys()
	dates.sort()
	for d in dates:
		var y := _year(by[d], d)
		if not y.is_empty():
			out.append(y)
	# A share split makes old share counts look tiny. Restate them in today's shares.
	for i in range(out.size() - 1, 0, -1):
		var ratio: float = out[i].shares / out[i - 1].shares
		if ratio > 1.45 and absf(ratio * 2.0 - roundf(ratio * 2.0)) < 0.08 * ratio:
			for k in i:
				out[k].shares *= roundf(ratio * 2.0) / 2.0
	for y in out:
		y.eps = y.ni / y.shares
	return out


static func _first(v: Dictionary, names: Array, other: float = 0.0) -> float:
	for n in names:
		if v.has(n):
			return v[n]
	return other


static func _year(v: Dictionary, date: String) -> Dictionary:
	for k in ["NetIncomeCommonStockholders", "TotalAssets", "StockholdersEquity", "OrdinarySharesNumber", "OperatingCashFlow"]:
		if not v.has(k):
			return {}
	var sales := _first(v, ["TotalRevenue", "OperatingRevenue"], _first(v, ["CostOfRevenue"]) + _first(v, ["GrossProfit"]))
	if sales <= 0.0 or v.OrdinarySharesNumber <= 0.0 or not (v.has("OperatingIncome") or v.has("EBIT")):
		return {}
	var y := {"date": date, "currency": v.currency, "sales": sales, "ni": v.NetIncomeCommonStockholders}
	y.gross = _first(v, ["GrossProfit"], y.sales - _first(v, ["CostOfRevenue"]))
	y.cogs = y.sales - y.gross
	y.ebit = _first(v, ["OperatingIncome", "EBIT"])
	y.opex = y.gross - y.ebit
	y.wear = 0.0  # already inside the two lines above; shown on the cash flow page
	y.interest = absf(_first(v, ["InterestExpense"]))
	y.tax = _first(v, ["TaxProvision"])
	y.one_off = y.ebit - y.interest - y.tax - y.ni
	y.cash = _first(v, ["CashCashEquivalentsAndShortTermInvestments", "CashAndCashEquivalents"])
	y.recv = _first(v, ["AccountsReceivable", "Receivables"])
	y.inv = _first(v, ["Inventory"])
	y.fixed = _first(v, ["NetPPE"])
	y.assets = v.TotalAssets
	y.rest = y.assets - y.cash - y.recv - y.inv - y.fixed
	y.pay = _first(v, ["AccountsPayable"])
	y.debt = _first(v, ["TotalDebt"])
	y.equity = v.StockholdersEquity
	y.owe = y.assets - y.pay - y.debt - y.equity
	y.shares = v.OrdinarySharesNumber
	y.da = _first(v, ["ReconciledDepreciation"])
	y.d_recv = -_first(v, ["ChangeInReceivables"])
	y.d_inv = -_first(v, ["ChangeInInventory"])
	y.d_pay = _first(v, ["ChangeInPayable"])
	y.cfo = v.OperatingCashFlow
	y.cf_rest = y.cfo - (y.ni + y.da - y.d_recv - y.d_inv + y.d_pay)
	y.capex = absf(_first(v, ["CapitalExpenditure"]))
	y.fcf = y.cfo - y.capex
	y.div = absf(_first(v, ["CashDividendsPaid"]))
	y.stock = _first(v, ["IssuanceOfCapitalStock"]) - absf(_first(v, ["RepurchaseOfCapitalStock"]))
	y.d_debt = _first(v, ["NetIssuancePaymentsOfDebt"])
	y.d_cash = _first(v, ["ChangesInCash"], y.fcf - y.div + y.stock + y.d_debt)
	y.fin_rest = y.d_cash - (y.fcf - y.div + y.stock + y.d_debt)
	return y
