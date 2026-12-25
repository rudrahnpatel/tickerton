class_name Fmt
## Number formatting, one place.

const MINUS := "\u2212"


static func commas(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	while t.length() > 3:
		out = "," + t.right(3) + out
		t = t.left(t.length() - 3)
	return (MINUS if n < 0 else "") + t + out


## Share prices and small sums: $12.34
static func price(v: float) -> String:
	var cents := roundi(absf(v) * 100.0)
	return "%s$%s.%02d" % [MINUS if v < 0.0 and cents > 0 else "", commas(cents / 100), cents % 100]


## Whole dollars: $12,345
static func cash(v: float) -> String:
	var n := roundi(absf(v))
	return "%s$%s" % [MINUS if v < 0.0 and n > 0 else "", commas(n)]


static func signed_cash(v: float) -> String:
	return ("+" if roundi(v) > 0 else "") + cash(v)


## Company money, given in millions: $420m, $1.3bn
static func money_m(v: float) -> String:
	var a := absf(v)
	var sign_text := MINUS if v < -0.05 else ""
	if a >= 1000.0:
		return "%s$%.2fbn" % [sign_text, a / 1000.0]
	if a >= 99.95:
		return "%s$%dm" % [sign_text, roundi(a)]
	return "%s$%.1fm" % [sign_text, a]


## Statement cells: millions without a unit, losses in brackets as accountants write them.
static func cell(v: float) -> String:
	var a := absf(v)
	var t := commas(roundi(a)) if a >= 99.95 else "%.1f" % a
	return "(%s)" % t if v < -0.05 else t


static func pct(v: float, digits: int = 0) -> String:
	var t := ("%.*f" % [digits, absf(v) * 100.0]) + "%"
	return (MINUS if v < 0.0 and float(t) > 0.0 else "") + t


static func signed_pct(v: float, digits: int = 0) -> String:
	var t := pct(v, digits)
	return "+" + t if v > 0.0 and float(t) > 0.0 else t


static func pct_or_dash(v: float) -> String:
	return pct(v) if is_finite(v) else "n/a"


static func ratio(v: float) -> String:
	if not is_finite(v):
		return "n/a"
	if absf(v) >= 98.5:
		return "99+"
	return ("%.0f" % v) if absf(v) >= 20.0 else ("%.1f" % v).replace("-", MINUS)
