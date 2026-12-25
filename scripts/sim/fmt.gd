class_name Fmt
## Number formatting, one place. Money follows the market being played: dollars in
## millions and billions, or rupees in lakhs and crores.

const MINUS := "\u2212"

static var _rules := []


static func _india() -> bool:
	return Exchange.now.india


static func symbol() -> String:
	return Exchange.now.sign


## 1,234,567 or, in India, 12,34,567.
static func commas(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	var step := 3
	while t.length() > step:
		out = "," + t.right(step) + out
		t = t.left(t.length() - step)
		if _india():
			step = 2
	return (MINUS if n < 0 else "") + t + out


## Share prices and small sums: $12.34
static func price(v: float) -> String:
	var cents := roundi(absf(v) * 100.0)
	return "%s%s%s.%02d" % [MINUS if v < 0.0 and cents > 0 else "", symbol(), commas(cents / 100), cents % 100]


## A price where space is tight: no small change on prices over a thousand.
static func tag(v: float) -> String:
	return cash(v) if absf(v) >= 999.995 else price(v)


## Whole dollars: $12,345
static func cash(v: float) -> String:
	var n := roundi(absf(v))
	return "%s%s%s" % [MINUS if v < 0.0 and n > 0 else "", symbol(), commas(n)]


static func signed_cash(v: float) -> String:
	return ("+" if roundi(v) > 0 else "") + cash(v)


## Company money, given in millions: $420m, $1.3bn, or ₹4,200 cr
static func money_m(v: float) -> String:
	return (MINUS if v < -0.05 else "") + symbol() + _big(absf(v))


## Share counts, given in millions.
static func count_m(v: float) -> String:
	return _big(absf(v))


static func _big(a: float) -> String:
	if _india():
		a /= 10.0  # ten million is a crore
		if a >= 99999.5:
			return "%.2f lakh cr" % (a / 100000.0)
		return ("%s cr" % commas(roundi(a))) if a >= 99.95 else ("%.1f cr" % a)
	if a >= 999995.0:
		return "%.2ftn" % (a / 1000000.0)
	if a >= 1000.0:
		return "%.2fbn" % (a / 1000.0)
	return ("%dm" % roundi(a)) if a >= 99.95 else ("%.1fm" % a)


## The unit statements are written in, short and in words.
static func unit() -> String:
	return "\u20b9 cr" if _india() else "$m"


static func unit_words() -> String:
	return "Crores of rupees, and a crore is ten million." if _india() else "Millions of dollars."


## Statement cells: company money without a unit, losses in brackets as accountants write them.
static func cell_m(v: float) -> String:
	return cell(v / 10.0 if _india() else v)


static func cell(v: float) -> String:
	var a := absf(v)
	var t := commas(roundi(a)) if a >= 99.95 else ("0" if a < 0.05 else "%.1f" % a)
	return "(%s)" % t if v <= -0.05 else t


## Labels on a price axis whose lines are `grid` apart.
static func axis(v: float, grid: float) -> String:
	if grid >= 1.0:
		return symbol() + commas(roundi(v))
	return symbol() + (("%.2f" % v) if grid < 0.1 else ("%.1f" % v))


## Text is written with dollars. In India the same sums are read in rupees and crores.
static func local(text: String) -> String:
	if not _india() or text == "":
		return text
	if _rules.is_empty():
		for r in [
			["\\$([\\d,.]+)bn\\b", "\u20b9$1 thousand cr"], ["\\$([\\d,.]+)m\\b", "\u20b9$1 cr"], ["\\$", "\u20b9"],
			["\\b([\\d,.]+) billion\\b", "$1 thousand crore"], ["\\b([\\d,.]+) million\\b", "$1 crore"],
			["\\bin billions\\b", "in thousands of crores"], ["\\bin millions\\b", "in crores"], ["\\bShares, millions\\b", "Shares, crores"],
			["\\bdollar", "rupee"], ["\\bDollar", "Rupee"], ["\\bcents\\b", "paise"],
		]:
			_rules.append([RegEx.create_from_string(r[0]), r[1]])
	for r in _rules:
		text = r[0].sub(text, r[1], true)
	return text


## The same for a whole lesson: every text inside, and the units on its sliders.
static func local_all(v: Variant) -> Variant:
	if v is String:
		return local(v)
	if v is Array:
		return v.map(func(x): return local_all(x))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = local_all(v[k])
		if _india() and v.get("pre", "") == "$":
			out.post = {"m": " cr", "bn": " thousand cr"}.get(v.post, v.post)
		return out
	return v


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
