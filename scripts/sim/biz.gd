class_name Biz
## A company as a plain Dictionary (so it saves for free) plus the pure functions
## that grow it one quarter at a time.
##
## All three statements come from one set of flows, so they always agree:
##   cash from operations = net income + depreciation - growth in working capital
##   change in cash       = free cash flow - dividends + shares sold + new debt
##   assets               = liabilities + equity
## Money is in $ millions, shares in millions, `q` counts quarters with 0 = season start.

const HISTORY_Q := 20
const DAYS_Q := 60
const DAYS_Y := 240
const REQUIRED_RETURN := 0.09
const TAX := 0.22
const LONG_RUN_GROWTH := 0.03

## Hidden personalities. `growth`, `margin` (operating) and `debt` (as a share of
## yearly sales) are [quarter, value] knots, interpolated linearly.
## `gap` is the starting log(price / true value).
const TYPES := {
	"compounder": {
		"growth": [[-20, 0.13], [0, 0.12], [12, 0.11], [40, 0.04]],
		"margin": [[-20, 0.17], [0, 0.20], [12, 0.22], [40, 0.20]],
		"debt": [[-20, 0.10], [40, 0.05]],
		"fixed": 0.28, "gross": 0.55, "payout": 0.15, "gap": [-0.28, 0.0], "beta": 0.9, "noise": 0.0145,
	},
	"steady": {
		"growth": [[-20, 0.045], [12, 0.04], [40, 0.03]],
		"margin": [[-20, 0.17], [40, 0.17]],
		"debt": [[-20, 0.30], [40, 0.28]],
		"fixed": 0.55, "gross": 0.42, "payout": 0.60, "gap": [-0.22, 0.10], "beta": 0.55, "noise": 0.011,
	},
	"gem": {
		"growth": [[-20, 0.05], [0, 0.065], [12, 0.075], [40, 0.03]],
		"margin": [[-20, 0.11], [0, 0.13], [12, 0.15], [40, 0.15]],
		"debt": [[-20, 0.15], [0, 0.04], [40, 0.0]],
		"fixed": 0.32, "gross": 0.40, "payout": 0.25, "gap": [-0.52, -0.34], "beta": 0.8, "noise": 0.0145,
	},
	"growth": {
		"growth": [[-20, 0.28], [0, 0.21], [12, 0.15], [40, 0.04]],
		"margin": [[-20, 0.07], [0, 0.13], [12, 0.18], [40, 0.19]],
		"debt": [[-20, 0.10], [40, 0.05]],
		"fixed": 0.25, "gross": 0.60, "payout": 0.0, "gap": [-0.12, 0.15], "beta": 1.25, "noise": 0.019,
	},
	"hype": {
		"growth": [[-20, 0.75], [0, 0.42], [12, 0.18], [40, 0.04]],
		"margin": [[-20, -0.35], [0, -0.13], [12, -0.03], [40, 0.12]],
		"debt": [[-20, 0.05], [40, 0.10]],
		"fixed": 0.22, "gross": 0.38, "payout": 0.0, "gap": [0.85, 1.15], "beta": 1.7, "noise": 0.026,
	},
	"trap": {
		"growth": [[-20, 0.02], [-8, -0.02], [0, -0.05], [12, -0.09], [40, -0.06]],
		"margin": [[-20, 0.17], [-4, 0.14], [0, 0.125], [12, 0.05], [40, 0.03]],
		"debt": [[-20, 0.25], [0, 0.32], [40, 0.25]],
		"fixed": 0.40, "gross": 0.45, "payout": 0.65, "gap": [0.55, 0.75], "beta": 0.8, "noise": 0.015,
	},
	"debtor": {
		"growth": [[-20, 0.06], [0, 0.05], [12, 0.02], [40, 0.03]],
		"margin": [[-20, 0.14], [0, 0.125], [12, 0.10], [40, 0.12]],
		"debt": [[-20, 0.25], [0, 0.86], [12, 0.98], [40, 0.9]],
		"fixed": 0.70, "gross": 0.38, "payout": 0.75, "gap": [0.45, 0.65], "beta": 1.2, "noise": 0.015,
	},
	"cooked": {
		"growth": [[-20, 0.05], [0, 0.03], [40, 0.025]],
		"margin": [[-20, 0.09], [0, 0.075], [40, 0.07]],
		"debt": [[-20, 0.15], [0, 0.30], [40, 0.3]],
		"fixed": 0.30, "gross": 0.40, "payout": 0.0, "gap": [0.0, 0.0], "beta": 1.1, "noise": 0.016,
	},
	"cyclical": {
		"growth": [[-20, 0.035], [40, 0.03]],
		"margin": [[-20, 0.11], [40, 0.11]],
		"debt": [[-20, 0.22], [40, 0.22]],
		"fixed": 0.50, "gross": 0.32, "payout": 0.30, "gap": [0.0, 0.0], "beta": 1.35, "noise": 0.0195,
	},
	"turnaround": {
		"growth": [[-20, 0.03], [-7, -0.10], [0, 0.0], [8, 0.08], [40, 0.03]],
		"margin": [[-20, 0.12], [-5, -0.02], [0, 0.055], [10, 0.13], [40, 0.13]],
		"debt": [[-20, 0.20], [-5, 0.42], [0, 0.32], [12, 0.12], [40, 0.1]],
		"fixed": 0.38, "gross": 0.42, "payout": 0.0, "gap": [-0.42, -0.18], "beta": 1.2, "noise": 0.020,
	},
}


static func knots(points: Array, q: float) -> float:
	if q <= points[0][0]:
		return points[0][1]
	for i in range(1, points.size()):
		if q <= points[i][0]:
			var t: float = (q - points[i - 1][0]) / float(points[i][0] - points[i - 1][0])
			return lerpf(points[i - 1][1], points[i][1], t)
	return points[-1][1]


## Build a company with five years of reports behind it.
## `until_q` lets the market stop a year early so it can price that year day by day.
static func create(rng: RandomNumberGenerator, type: String, sales: float, until_q: int = 0) -> Dictionary:
	var t: Dictionary = TYPES[type]
	var c := {
		"type": type,
		"q": -HISTORY_Q,
		"growth": _jitter(rng, t.growth, 0.10, 0.0),
		"margin": _jitter(rng, t.margin, 0.08, 0.0),
		"debt_path": _jitter(rng, t.debt, 0.08, 0.0),
		"fixed_ratio": t.fixed * rng.randf_range(0.9, 1.1),
		"gross": t.gross * rng.randf_range(0.94, 1.06),
		"payout": t.payout,
		"beta": t.beta * rng.randf_range(0.9, 1.1),
		"noise": t.noise * rng.randf_range(0.9, 1.15),
		"recv_days": rng.randf_range(28.0, 45.0),
		"inv_days": rng.randf_range(20.0, 50.0),
		"pay_days": rng.randf_range(30.0, 45.0),
		"growth_shock": 0.0,
		"margin_shock": 0.0,
		"cycle_amp": 0.0,
		"cycle_phase": 0.0,
		"fake_share": 0.0,
		"exposed": false,
		"bust": false,
		"strain": 0,
		"reports": [],
	}
	# Even a good read of the numbers is a bet, not a promise: some comebacks stall
	# and the odd hype stock really does grow into its price.
	c.twist = (type == "turnaround" and rng.randf() < 0.28) or (type == "hype" and rng.randf() < 0.2)
	if c.twist and type == "turnaround":
		c.hoped_margin = c.margin
		c.margin = c.margin.slice(0, 3) + [[10, 0.055], [40, 0.06]]
	elif c.twist:
		c.margin = c.margin.slice(0, 2) + [[12, 0.09], [40, 0.24]]
		c.growth = c.growth.slice(0, 2) + [[12, 0.34], [40, 0.05]]
	if type == "cyclical":
		c.cycle_amp = 0.20
		# Season starts either near the top of the cycle or near the bottom.
		c.at_peak = rng.randf() < 0.5
		c.cycle_phase = 5.0 if c.at_peak else 13.0
	var gap: Array = t.gap
	c.gap0 = rng.randf_range(gap[0], gap[1])
	if type == "cyclical":
		c.gap0 = rng.randf_range(0.22, 0.38) if c.at_peak else rng.randf_range(-0.5, -0.35)

	# Opening balance sheet, five years back.
	var s := sales / 4.0
	c.base_sales = s
	c.sales = s
	c.fixed_assets = c.fixed_ratio * sales
	c.recv = s * c.recv_days / 90.0
	c.fake_recv = 0.0
	c.inv = s * (1.0 - c.gross) * c.inv_days / 90.0
	c.pay = s * (1.0 - c.gross) * c.pay_days / 90.0
	c.debt = knots(c.debt_path, -HISTORY_Q) * sales
	c.cash = 0.12 * sales
	c.equity = c.fixed_assets + c.recv + c.inv + c.cash - c.pay - c.debt
	c.shares = 1.0
	c.rate = 0.055
	while c.q < until_q:
		step_quarter(c, rng)
	return c


static func _jitter(rng: RandomNumberGenerator, points: Array, pct: float, floor_abs: float) -> Array:
	var f := 1.0 + rng.randf_range(-pct, pct)
	var out := []
	for p in points:
		out.append([p[0], p[1] * f + floor_abs])
	return out


static func cycle(c: Dictionary, q: float) -> float:
	if c.cycle_amp == 0.0:
		return 0.0
	return c.cycle_amp * sin(TAU * (q + c.cycle_phase) / 16.0)


## What the business would report in quarter q, before luck: [sales, operating margin].
static func _operations(c: Dictionary, q: float, base: float) -> Array:
	var cyc := cycle(c, q)
	var margin: float = knots(c.margin, q) + c.margin_shock + cyc * 0.55
	return [base * (1.0 + cyc), margin]


## Advance one quarter and append its report. Returns the report.
static func step_quarter(c: Dictionary, rng: RandomNumberGenerator, price: float = 0.0) -> Dictionary:
	var q: int = c.q + 1
	var g: float = knots(c.growth, q) + c.growth_shock
	var luck: float = rng.randfn(0.0, 0.012 + 0.5 * c.noise)
	var margin_luck := rng.randfn(0.0, 0.006)
	c.base_sales *= pow(1.0 + g, 0.25) * (1.0 + luck * 0.6)
	c.growth_shock *= 0.75
	var ops := _operations(c, q, c.base_sales)
	var real_sales: float = ops[0] * (1.0 + luck * 0.4)
	var margin: float = ops[1] + margin_luck

	# Cooked books: invented sales that nobody ever pays for.
	var fake := 0.0
	if c.type == "cooked" and not c.exposed:
		c.fake_share = clampf((q + 13) * 0.014, 0.0, 0.26)
		fake = real_sales * c.fake_share
	var sales := real_sales + fake

	var half := (margin - knots(c.margin, -HISTORY_Q)) * 0.5
	var cogs: float = real_sales * (1.0 - clampf(c.gross + half, 0.05, 0.9)) + fake * 0.55
	var ebit := real_sales * margin + fake * 0.38
	var da: float = c.fixed_assets * 0.028
	var opex: float = sales - cogs - da - ebit

	var lever: float = c.debt / maxf(real_sales * 4.0 * maxf(margin, 0.02), 0.01)
	c.rate = clampf(0.045 + 0.0065 * maxf(lever - 1.5, 0.0) + (0.0032 * maxf(q, 0) if c.type == "debtor" else 0.0), 0.045, 0.14)
	var interest: float = c.debt * c.rate / 4.0
	var write_off := 0.0
	if c.exposed and c.fake_recv > 0.0:
		write_off = c.fake_recv
		c.fake_recv = 0.0
	var pretax := ebit - interest - write_off
	var tax := maxf(ebit - interest, 0.0) * TAX
	var ni := pretax - tax

	# Working capital
	var recv: float = real_sales * c.recv_days / 90.0
	c.fake_recv += fake
	var inv: float = (cogs - fake * 0.55) * c.inv_days / 90.0
	var pay: float = (cogs - fake * 0.55) * c.pay_days / 90.0
	var total_recv: float = recv + c.fake_recv
	var d_recv: float = total_recv - c.recv
	var d_inv: float = inv - c.inv
	var d_pay: float = pay - c.pay
	var cfo := ni + da - d_recv - d_inv + d_pay

	# Investment: keep fixed assets in step with (cycle-free) sales
	var target_fixed: float = c.fixed_ratio * c.base_sales * 4.0
	var capex := maxf(da + (target_fixed - c.fixed_assets) * 0.35, da * 0.3)
	var fcf := cfo - capex

	# Financing
	var ttm: float = ni
	var reps: Array = c.reports
	for i in mini(3, reps.size()):
		ttm += reps[-1 - i].ni
	var div: float = maxf(ttm / 4.0, 0.0) * c.payout
	if ni < 0.0 and c.cash < real_sales * 0.4:
		div = 0.0
	var target_debt: float = knots(c.debt_path, q) * c.base_sales * 4.0
	var d_debt: float = maxf((target_debt - c.debt) * 0.30, -c.debt)
	var cash: float = c.cash + fcf - div + d_debt
	var min_cash := real_sales * 4.0 * 0.06
	var max_cash := real_sales * 4.0 * 0.22
	var stock := 0.0
	var worth: float = price * c.shares if price > 0.0 else maxf(ttm * 18.0, real_sales * 4.0 * (3.0 if c.type == "hype" else 0.8))
	if cash < min_cash:
		var need: float = min_cash * 1.3 - cash
		if c.type == "hype" or c.type == "turnaround" or lever > 6.0:
			stock = need
			c.shares *= 1.0 + minf(need / maxf(worth, need * 0.5), 1.5)
		else:
			d_debt += need
		cash += need
	elif cash > max_cash:
		stock = -(cash - max_cash)
		cash = max_cash
		c.shares *= 1.0 - minf(-stock / maxf(worth, 0.01), 0.04)

	c.equity += ni - div + stock
	c.debt += d_debt
	c.cash = cash
	c.recv = total_recv
	c.inv = inv
	c.pay = pay
	c.fixed_assets += capex - da
	c.sales = sales
	c.q = q

	var r := {
		"q": q, "sales": sales, "cogs": cogs, "gross": sales - cogs, "opex": opex, "da": da, "ebit": ebit,
		"interest": interest, "tax": tax, "one_off": write_off, "ni": ni,
		"d_recv": d_recv, "d_inv": d_inv, "d_pay": d_pay, "cfo": cfo, "capex": capex, "fcf": fcf,
		"div": div, "stock": stock, "d_debt": d_debt, "d_cash": fcf - div + stock + d_debt,
		"cash": cash, "recv": total_recv, "inv": inv, "fixed": c.fixed_assets, "assets": cash + total_recv + inv + c.fixed_assets,
		"pay": pay, "debt": c.debt, "equity": c.equity, "shares": c.shares,
	}
	c.reports.append(r)
	return r


## Honest worth of the whole company in $m: ten years of expected free cash,
## discounted at the required return, plus a steady-growth tail, minus net debt.
static func true_value(c: Dictionary) -> float:
	var base: float = c.base_sales
	var fixed: float = c.fixed_assets
	var wc_ratio: float = (c.recv_days + (1.0 - c.gross) * (c.inv_days - c.pay_days)) / 90.0
	var wc: float = c.recv - c.fake_recv + c.inv - c.pay
	var pv := 0.0
	var disc := 1.0
	var dq := pow(1.0 + REQUIRED_RETURN, -0.25)
	var tail := 0.0
	var gshock: float = c.growth_shock
	for i in 40:
		var q: int = c.q + 1 + i
		var g: float = knots(c.growth, q) + gshock
		gshock *= 0.75
		base *= pow(1.0 + g, 0.25)
		var ops := _operations(c, q, base)
		var ebit: float = ops[0] * ops[1]
		var da := fixed * 0.028
		var capex := maxf(da + (c.fixed_ratio * base * 4.0 - fixed) * 0.35, da * 0.3)
		fixed += capex - da
		var wc_new: float = ops[0] * wc_ratio
		var fcf := ebit - maxf(ebit, 0.0) * TAX + da - capex - (wc_new - wc)
		wc = wc_new
		disc *= dq
		pv += fcf * disc
		if i >= 24:
			# Average the last four years so a cycle does not end on a high or low note.
			tail += (ops[0] * ops[1] * (1.0 - TAX)) / 16.0
	var g_end := clampf(knots(c.growth, c.q + 40), -0.06, LONG_RUN_GROWTH)
	var reinvest: float = g_end * (c.fixed_ratio + wc_ratio * 0.25)
	var tail_fcf := maxf(tail * 4.0 - reinvest * base * 4.0, 0.0)
	pv += tail_fcf * (1.0 + g_end) / (REQUIRED_RETURN - g_end) * disc
	return maxf(pv - c.debt + c.cash, 0.0)


## Add up four consecutive quarters ending `back` quarters ago (0 = latest).
static func year(c: Dictionary, back: int = 0) -> Dictionary:
	if c.has("years"):  # a real company: published yearly accounts
		var at: int = c.years.size() - 1 - back / 4
		return c.years[at] if at >= 0 else {}
	var reps: Array = c.reports
	var last := reps.size() - 1 - back
	if last < 3:
		return {}
	var out: Dictionary = reps[last].duplicate()
	for k in ["sales", "cogs", "gross", "opex", "da", "ebit", "interest", "tax", "one_off", "ni", "d_recv", "d_inv", "d_pay",
			"cfo", "capex", "fcf", "div", "stock", "d_debt", "d_cash"]:
		var total := 0.0
		for i in 4:
			total += reps[last - i][k]
		out[k] = total
	out.wear = out.da
	out.rest = 0.0
	out.owe = 0.0
	out.cf_rest = 0.0
	out.fin_rest = 0.0
	out.eps = out.ni / out.shares
	return out
