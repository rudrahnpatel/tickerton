class_name Exchange
## The rules of the market a season is played on: money, costs, limits, taxes, calendar.
## Figures are those in force in December 2026. BSE's is its rate from 1 January 2027.

const IDS := ["nse", "bse", "us"]
const INDIA := {
	"india": true, "sign": "\u20b9", "start": 100000.0, "price_scale": 10.0, "money_scale": 100.0, "savings": 0.025,
	"hours": "9:15 am to 3:30 pm", "opens": 555, "closes": 930, "halt": 0.10, "halts": "10%, 15% or 20% either way",
	"stt": 0.001, "stt_fund_sell": 0.00001, "stamp": 0.00015, "sebi": 0.000001, "gst": 0.18, "depository": 20.0,
	"short_tax": 0.20, "long_tax": 0.125, "long_free": 125000.0, "cess": 0.04,
}
const LIST := {
	"nse": {
		"name": "NSE", "full": "National Stock Exchange", "city": "Mumbai", "index": "Nifty 50", "index_n": 50, "exchange_fee": 0.0000307,
		"pitch": "India's busiest exchange. Its fifty biggest names make up the Nifty 50.",
	},
	"bse": {
		"name": "BSE", "full": "Bombay Stock Exchange", "city": "Mumbai", "index": "Sensex", "index_n": 30, "exchange_fee": 0.00003,
		"pitch": "Asia's oldest exchange, open since 1875. Thirty big names make up the Sensex.",
	},
	"us": {
		"name": "US", "full": "NYSE and Nasdaq", "city": "New York", "index": "S&P 500", "index_n": 500, "india": false, "sign": "$",
		"pitch": "The world's biggest share market. Five hundred big names make up the S&P 500.",
		"start": 10000.0, "price_scale": 1.0, "money_scale": 1.0, "savings": 0.02,
		"hours": "9:30 am to 4 pm", "opens": 570, "closes": 960, "halt": 0.07, "halts": "7%, 13% or 20% down",
		"sec": 0.0000206, "taf": 0.000195, "taf_max": 9.79,
		"short_tax": 0.22, "long_tax": 0.15, "long_free": 0.0, "cess": 0.0,
	},
}
const YEAR_HELD := 240  ## game days in a year; longer than this is a long-term holding

static var id := "us"
static var now: Dictionary = LIST.us


static func use(key: String) -> void:
	id = key
	now = rules(key)


static func rules(key: String) -> Dictionary:
	var r: Dictionary = LIST[key].duplicate()
	if key != "us":
		r.merge(INDIA)
	return r


## A first guess from the device's region. The player always gets to choose.
static func guess() -> String:
	return "nse" if OS.get_locale().ends_with("_IN") else "us"


# --- costs ---

## What a trade costs besides the shares: [[name, amount], ...].
static func costs(amount: float, n: int, selling: bool, fund: bool = false) -> Array:
	if now.india:
		var exchange: float = amount * (now.exchange_fee + now.sebi)
		var depository: float = now.depository if selling else 0.0
		var stt: float = amount * (now.stt if not fund else (now.stt_fund_sell if selling else 0.0))
		var out := [["STT", stt], ["exchange", exchange], ["GST", (exchange + depository) * now.gst]]
		out.append(["depository", depository] if selling else ["stamp duty", amount * now.stamp])
		return out
	if not selling:
		return []
	return [["SEC", amount * now.sec], ["FINRA", minf(n * now.taf, now.taf_max)]]


static func cost(amount: float, n: int, selling: bool, fund: bool = false) -> float:
	var t := 0.0
	for x in costs(amount, n, selling, fund):
		t += x[1]
	return snappedf(t, 0.01)


# --- price limits ---

## India caps a share's move in one day. Jumpy shares get a tighter cap, and ones under
## investigation the tightest. In the US a share only pauses, so there is no daily cap.
static func band(noise: float, suspect: bool = false) -> float:
	if not now.india:
		return 0.0
	return 0.05 if suspect else (0.10 if noise > 0.0175 else 0.20)


## The level a market-wide halt was triggered at, or 0. US halts are for falls only.
static func halted(move: float) -> float:
	var size := absf(move) if now.india else -move
	var hit := 0.0
	for level in ([0.10, 0.15, 0.20] if now.india else [0.07, 0.13, 0.20]):
		if size >= level:
			hit = level
	return hit


# --- calendar ---

## `n` counts calendar quarters from year 0. India's financial year starts in April.
static func quarter_name(n: int) -> String:
	var q := posmod(n, 4)
	var y := floori(n / 4.0)
	if not now.india:
		return "Q%d %d" % [q + 1, y]
	return "Q%d FY%02d" % [4 if q == 0 else q, (y if q == 0 else y + 1) % 100]


## Which tax year a season day falls in. A season starts on 1 January.
static func tax_year(day: int) -> int:
	return (day + (180 if now.india else 0)) / 240


# --- tax ---

## Rough tax on what was sold: {"tax", "short", "long"}. `sales` come from Portfolio.
## Losses are set off within a year and what is left is carried forward.
static func tax(sales: Array) -> Dictionary:
	var years := {}
	for sale in sales:
		var y: int = sale.get("year", tax_year(sale.day))
		var held: int = 365 if sale.has("year") else YEAR_HELD  # real days on a live market
		if not years.has(y):
			years[y] = [0.0, 0.0]
		for lot in sale.lots:
			years[y][1 if lot[0] > held else 0] += lot[1]
	var out := {"tax": 0.0, "short": 0.0, "long": 0.0}
	var short_left := 0.0
	var long_left := 0.0
	var keys := years.keys()
	keys.sort()
	for y in keys:
		out.short += years[y][0]
		out.long += years[y][1]
		var short: float = years[y][0] + short_left
		var long: float = years[y][1] + long_left
		short_left = 0.0
		long_left = 0.0
		if short < 0.0 and long > 0.0:  # a short-term loss may shelter long-term gains
			var used := minf(-short, long)
			short += used
			long -= used
		elif long < 0.0 and short > 0.0 and not now.india:  # the reverse is not allowed in India
			var used := minf(-long, short)
			long += used
			short -= used
		short_left = minf(short, 0.0)
		long_left = minf(long, 0.0)
		out.tax += (maxf(short, 0.0) * now.short_tax + maxf(long - now.long_free, 0.0) * now.long_tax) * (1.0 + now.cess)
	return out
