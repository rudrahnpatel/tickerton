class_name Analysis
## Turns reports and a price into the measures an investor looks at,
## and those measures into plain-language arguments.

const NONE := INF  ## "not meaningful", e.g. a P/E on a loss


static func measure(c: Dictionary, price: float) -> Dictionary:
	var y := Biz.year(c)
	var p := Biz.year(c, 4)
	var m := {"price": price, "y": y, "p": p}
	m.cap = price * y.shares
	# The price is today's, so set it against the newest twelve months of profit there are.
	m.eps = y.get("ttm", y).ni / y.shares
	m.pe = price / m.eps if m.eps > 0.0 else NONE
	m.ps = m.cap / y.sales
	m.pb = m.cap / y.equity if y.equity > 0.0 else NONE
	m.growth = y.sales / p.sales - 1.0
	var span: int = mini(3, c.years.size() - 1 if c.has("years") else (c.reports.size() - 4) / 4)
	m.growth3 = pow(y.sales / Biz.year(c, span * 4).sales, 1.0 / maxi(span, 1)) - 1.0
	m.gross_margin = y.gross / y.sales
	m.op_margin = y.ebit / y.sales
	m.op_margin_was = p.ebit / p.sales
	m.net_margin = y.ni / y.sales
	m.roe = y.ni / y.equity if y.equity > 0.0 else NONE
	m.debt_years = y.debt / y.ebit if y.ebit > 0.0 else NONE
	m.cover = y.ebit / y.interest if y.interest > 0.001 else 99.0
	m.cash_conv = y.cfo / y.ni if y.ni > 0.0 else NONE
	m.fcf = y.fcf
	m.fcf_yield = y.fcf / m.cap
	m.dividend = y.div / y.shares
	m.yield = m.dividend / price
	m.div_cover = y.fcf / y.div if y.div > 0.001 else NONE
	m.dilution = y.shares / p.shares - 1.0
	m.recv_growth = y.recv / p.recv - 1.0 if p.recv > 0.0 else 0.0
	return m


static func median(values: Array) -> float:
	var v := values.filter(func(x): return is_finite(x))
	if v.is_empty():
		return 0.0
	v.sort()
	return v[v.size() / 2]


## Bo and Bea argue. Returns {"bull": [...], "bear": [...]}, strongest first,
## each point as {"say": text, "w": weight, "m": metric key}.
static func debate(m: Dictionary, street_pe: float) -> Dictionary:
	var bull := []
	var bear := []
	var y: Dictionary = m.y
	if m.growth > 0.08:
		bull.append({"m": "growth", "w": m.growth * 8.0, "say": "Sales grew %s in a year. Customers want more of this." % Fmt.pct(m.growth)})
	elif m.growth < -0.01:
		bear.append({"m": "growth", "w": 0.9 - m.growth * 12.0, "say": "Sales shrank %s in a year. A low price on a shrinking business is not a bargain." % Fmt.pct(-m.growth)})
	if y.ni < 0.0:
		bear.append({"m": "net_margin", "w": 1.8, "say": "It lost %s last year. The price rests on hope, not profit." % Fmt.money_m(-y.ni)})
	elif m.roe < 5.0 and m.roe > 0.18 and m.debt_years < 3.0:
		bull.append({"m": "roe", "w": m.roe * 5.0, "say": "It earns %s a year on its owners' money without leaning on debt." % Fmt.pct(m.roe)})
	var dm: float = m.op_margin - m.op_margin_was
	if dm > 0.012:
		bull.append({"m": "op_margin", "w": 0.7 + dm * 18.0, "say": "Operating margin rose from %s to %s. It is getting better at this." % [Fmt.pct(m.op_margin_was), Fmt.pct(m.op_margin)]})
	elif dm < -0.012:
		bear.append({"m": "op_margin", "w": 0.7 - dm * 22.0, "say": "Operating margin fell from %s to %s. Something is squeezing it." % [Fmt.pct(m.op_margin_was), Fmt.pct(m.op_margin)]})
	if is_finite(m.cash_conv):
		if m.cash_conv < 0.6:
			bear.append({"m": "cash_conv", "w": 2.2, "say": "For every $1.00 of profit, only %s of cash came in. Where is the rest?" % Fmt.price(m.cash_conv)})
		elif m.cash_conv > 0.95 and y.fcf > 0.0:
			bull.append({"m": "cash_conv", "w": 0.75, "say": "Profit turns into real cash: %s came in for every $1.00 earned." % Fmt.price(m.cash_conv)})
	if m.recv_growth > maxf(m.growth, 0.0) + 0.18:
		bear.append({"m": "recv_growth", "w": 1.7, "say": "Unpaid customer bills grew %s while sales grew %s. Are those sales real?" % [Fmt.pct(m.recv_growth), Fmt.pct(m.growth)]})
	if y.ebit > 0.0 and m.debt_years > 3.8:
		bear.append({"m": "debt_years", "w": 0.8 + m.debt_years * 0.18, "say": "Debt is %.1f years of operating profit. One bad year and the lenders are in charge." % m.debt_years})
	elif y.ebit > 0.0 and m.debt_years < 1.0:
		bull.append({"m": "debt_years", "w": 0.7, "say": "Hardly any debt. It could pay it all off in %d months." % maxi(1, roundi(m.debt_years * 12.0))})
	if y.ebit > 0.0 and m.cover < 3.0:
		bear.append({"m": "cover", "w": 1.5, "say": "Profit covers the interest bill only %.1f times over." % m.cover})
	if m.dilution > 0.03:
		bear.append({"m": "dilution", "w": 1.1 + m.dilution * 4.0, "say": "It printed %s more shares in a year. Your slice gets thinner." % Fmt.pct(m.dilution)})
	elif m.dilution < -0.015 and m.debt_years < 3.8:
		bull.append({"m": "dilution", "w": 0.55, "say": "It is buying back shares, so each one left owns a bit more."})
	if is_finite(m.pe):
		if m.pe < street_pe * 0.72:
			bull.append({"m": "pe", "w": 1.1, "say": "You pay %s for each $1.00 of profit. The street pays %s." % [Fmt.price(m.pe), Fmt.price(street_pe)]})
		elif m.pe > street_pe * 1.5:
			bear.append({"m": "pe", "w": 0.7 + m.pe / street_pe * 0.2, "say": "At %s for each $1.00 of profit, a lot of good news is already paid for." % Fmt.price(m.pe)})
	elif m.ps > 2.0:
		bear.append({"m": "ps", "w": 1.3, "say": "The price is %.1f times yearly sales, for a business with no profit." % m.ps})
	if m.yield > 0.025:
		if m.div_cover > 1.15:
			bull.append({"m": "yield", "w": 0.8, "say": "Pays a %s dividend and has the cash to cover it %.1f times." % [Fmt.pct(m.yield, 1), m.div_cover]})
		else:
			bear.append({"m": "yield", "w": 1.2, "say": "That %s dividend costs more than the spare cash coming in. It may be cut." % Fmt.pct(m.yield, 1)})
	var by_weight := func(a, b): return a.w > b.w
	bull.sort_custom(by_weight)
	bear.sort_custom(by_weight)
	if bull.is_empty():
		bull.append({"m": "growth", "w": 0.0, "say": "Honestly? I am struggling to find something nice in these numbers."})
	if bear.is_empty():
		bear.append({"m": "pe", "w": 0.0, "say": "I looked for trouble and found none. My only worry is what you pay for it."})
	return {"bull": bull.slice(0, 3), "bear": bear.slice(0, 3)}


## Reasons a player can give for buying, each with facts to check it against.
const REASONS := {
	"cheap": {"name": "It looks cheap", "short": "Cheap", "icon": "tag"},
	"growth": {"name": "It's growing fast", "short": "Growing fast", "icon": "plant"},
	"quality": {"name": "It's a strong business", "short": "Strong business", "icon": "shield-check"},
	"income": {"name": "I want the dividend", "short": "The dividend", "icon": "coins"},
	"trend": {"name": "The price is trending up", "short": "Price trend", "icon": "trend-up"},
	"news": {"name": "The market overreacted", "short": "Overreaction", "icon": "newspaper"},
	"hunch": {"name": "Just a hunch", "short": "Just a hunch", "icon": "dice-five"},
}


## Check a reason against the numbers: [{ok, text, why}].
static func check_reason(reason: String, m: Dictionary, market: Market, id: int, has_stop: bool) -> Array:
	var out := []
	var y: Dictionary = m.y
	var street := street_pe(market)
	match reason:
		"cheap":
			out.append(_fact(m.pe < street, "P/E is %s, street middle is %s" % [Fmt.ratio(m.pe), Fmt.ratio(street)], "Cheap means a low price for what it earns, not a low share price."))
			out.append(_fact(m.growth > -0.01, "Sales changed %s in a year" % Fmt.signed_pct(m.growth), "Shrinking sales often explain a low P/E. That is a value trap."))
			out.append(_fact(y.fcf > 0.0 and y.ebit > y.interest * 3.0, "Free cash %s, interest covered %s times" % [Fmt.money_m(y.fcf), Fmt.ratio(m.cover)], "A cheap stock that burns cash or drowns in debt can always get cheaper."))
		"growth":
			out.append(_fact(m.growth > 0.10, "Sales changed %s in a year" % Fmt.signed_pct(m.growth), "Fast means more than 10% a year here."))
			out.append(_fact(y.ni > 0.0 and is_finite(m.cash_conv) and m.cash_conv > 0.6, "Profit %s, cash from operations %s" % [Fmt.money_m(y.ni), Fmt.money_m(y.cfo)], "Growth is worth paying for when it brings in profit and cash."))
			out.append(_fact(m.dilution < 0.03, "Share count changed %s" % Fmt.signed_pct(m.dilution, 1), "If it keeps selling new shares, the growth is shared with more owners."))
		"quality":
			out.append(_fact(m.roe > 0.15 and m.roe < 5.0, "Return on equity is %s" % Fmt.pct_or_dash(m.roe), "Strong businesses earn 15% or more on their owners' money."))
			out.append(_fact(m.debt_years < 2.5, "Debt equals %s years of operating profit" % Fmt.ratio(m.debt_years), "High returns built on borrowed money are fragile."))
			out.append(_fact(is_finite(m.cash_conv) and m.cash_conv > 0.7, "%s of cash per $1.00 of profit" % (Fmt.price(m.cash_conv) if is_finite(m.cash_conv) else "No profit, so no"), "Real profit shows up as cash."))
		"income":
			out.append(_fact(m.yield > 0.025, "Dividend yield is %s" % Fmt.pct(m.yield, 1), "Below about 2.5% your savings account pays nearly as much."))
			out.append(_fact(is_finite(m.div_cover) and m.div_cover > 1.05, "Free cash covers the dividend %s times" % Fmt.ratio(m.div_cover), "A dividend paid with borrowed money does not last."))
			out.append(_fact(m.growth > -0.01 and m.debt_years < 3.8, "Sales %s, debt %s years of profit" % [Fmt.signed_pct(m.growth), Fmt.ratio(m.debt_years)], "A shrinking or over-borrowed company cuts its dividend first."))
		"trend":
			var a50 := market.average(id, 50)
			out.append(_fact(m.price > a50, "Price %s, 50-day average %s" % [Fmt.price(m.price), Fmt.price(a50)], "In an uptrend the price stays above its average."))
			out.append(_fact(a50 > market.average(id, 50, 15), "The average is %s" % ("rising" if a50 > market.average(id, 50, 15) else "falling"), "The average itself should be climbing."))
			out.append(_fact(has_stop, "Stop-loss is %s" % ("set" if has_stop else "not set"), "Trends end without warning. Decide your exit before you enter."))
		"news":
			var drop := market.change(id, 15)
			out.append(_fact(drop < -0.07, "Price moved %s in three weeks" % Fmt.signed_pct(drop), "An overreaction needs a real drop, at least 7%."))
			out.append(_fact(not _recent_signal(market, id), "Latest news %s the business itself" % ("changed" if _recent_signal(market, id) else "did not change"), "Lost customers and falling margins are not an overreaction."))
			out.append(_fact(y.ni > 0.0 and m.debt_years < 3.8, "Profit %s, debt %s years of profit" % [Fmt.money_m(y.ni), Fmt.ratio(m.debt_years)], "Only healthy businesses reliably bounce back."))
		_:
			out.append(_fact(false, "No evidence to check", "Hunches are sometimes right, but you cannot learn from them."))
	return out


static func _fact(ok: bool, text: String, why: String) -> Dictionary:
	return {"ok": ok, "text": text, "why": why}


static func _recent_signal(market: Market, id: int) -> bool:
	for n in market.s.news:
		if n.id == id and n.day > market.day() - 25 and n.kind == "signal":
			return true
	return false


static func street_pe(market: Market) -> float:
	var v := []
	for c in market.s.companies:
		if not c.bust:
			var y := Biz.year(c)
			var ni: float = y.get("ttm", y).ni
			v.append(market.price(c.id) / (ni / y.shares) if ni > 0.0 else INF)
	return median(v)
