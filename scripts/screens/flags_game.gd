class_name FlagsGame
extends GameBase
## Accounts with one planted problem, or sometimes none.

const CASES := {
	"recv": {"line": "Owed by customers", "why": "Customers owe much more than sales growth explains. Either they can't pay or the sales weren't real."},
	"inv": {"line": "Stock on shelves", "why": "Unsold goods are piling up far faster than sales. Expect discounts and write-offs."},
	"debt": {"line": "Loans", "why": "Debt is racing ahead while operating profit barely moves. The interest bill will follow."},
	"cash": {"line": "Cash from operations", "why": "Profit goes up, cash goes down. When the two part ways, believe the cash."},
	"shares": {"line": "Shares, millions", "why": "It keeps printing shares. Each one owns less of the company every year."},
	"margin": {"line": "Operating profit", "why": "Sales rise while operating profit falls. Every extra dollar of sales is costing more to win."},
	"div": {"line": "Dividends paid", "why": "The dividend is bigger than free cash flow, so it is being paid with savings or loans."},
}

var _bad := ""


func build() -> void:
	rng.randomize()
	frame("Red Flag Hunt")
	_deal()


func _deal() -> void:
	Kit.clear(body)
	var keys := CASES.keys()
	var fine := rng.randf() < 0.16
	var last := _bad
	while _bad == last:
		_bad = "" if fine and last != "" else String(keys[rng.randi() % keys.size()])
	var rows := make_case(rng, _bad)
	var who: Dictionary = Companies.LIST[rng.randi() % Companies.LIST.size()]
	var h := Kit.hbox(12)
	h.add_child(Kit.badge(Companies.LIST.find(who), 52))
	var v := Kit.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Kit.label(who.name, 18, Kit.INK, "bold"))
	v.add_child(Kit.label("Tap the line that worries you.", 16, Kit.INK, "body", true))
	h.add_child(v)
	body.add_child(h)
	var state := {"done": false}
	var shown := rows.map(func(r): return [r[0]] + r[1].map(func(x): return Fmt.cell(x)))
	body.add_child(Table.make(["2 yrs ago", "Last year", "This year"], shown, func(i: int, b: Button):
		if state.done:
			return
		state.done = true
		var ok: bool = _bad != "" and rows[i][0] == CASES[_bad].line
		Table.paint(b, Kit.MINT if ok else Kit.ROSE)
		_result(ok)))
	put_foot([wide_button("Looks healthy to me", func():
		if state.done:
			return
		state.done = true
		_result(_bad == ""), "plain")])


## Three years of plausible, healthy accounts with one line bent out of shape.
static func make_case(r: RandomNumberGenerator, bad: String) -> Array:
	var g := r.randf_range(0.03, 0.10)
	var s0 := r.randf_range(80.0, 400.0)
	var wob := func(x: float) -> float: return x * r.randf_range(0.985, 1.015)
	var sales := [s0, s0 * (1 + g), s0 * pow(1 + g, 2)]
	var mg := r.randf_range(0.12, 0.2)
	var ebit := sales.map(func(x): return wob.call(x * mg))
	if bad == "margin":
		ebit = [sales[0] * mg, sales[1] * mg * 0.80, sales[2] * mg * 0.58]
	var ni := ebit.map(func(x): return x * 0.72)
	var cfo := ni.map(func(x): return wob.call(x * 1.16))
	if bad == "cash":
		cfo = [ni[0] * 1.05, ni[1] * 0.55, ni[2] * 0.12]
	var fcf := cfo.map(func(x): return x * 0.68)
	var recv := sales.map(func(x): return wob.call(x * 0.11))
	if bad == "recv":
		recv = [recv[0], recv[0] * 1.7, recv[0] * 2.9]
	var inv := sales.map(func(x): return wob.call(x * 0.13))
	if bad == "inv":
		inv = [inv[0], inv[0] * 1.6, inv[0] * 2.6]
	var debt := [ebit[0] * 1.4, ebit[0] * 1.35, ebit[0] * 1.32]
	if bad == "debt":
		debt = [ebit[0] * 1.5, ebit[0] * 3.1, ebit[0] * 5.4]
	var sh := r.randf_range(100.0, 300.0)
	var shares := [sh, sh, sh * 0.99]
	if bad == "shares":
		shares = [sh, sh * 1.25, sh * 1.62]
	var div := fcf.map(func(x): return x * 0.5)
	if bad == "div":
		div = [fcf[0] * 0.8, fcf[1] * 1.25, fcf[2] * 1.8]
	var all := {"recv": ["Owed by customers", recv], "inv": ["Stock on shelves", inv], "debt": ["Loans", debt], "shares": ["Shares, millions", shares]}
	var rows := [["Sales", sales], ["Operating profit", ebit], ["Net profit", ni], ["Cash from operations", cfo]]
	if bad == "margin":
		# only one line should look odd at first glance; net profit would fall in step
		rows = [["Sales", sales], ["Operating profit", ebit]]
	if bad == "div" or r.randf() < 0.4:
		rows += [["Free cash flow", fcf], ["Dividends paid", div]]
	var extra := all.keys()
	extra.erase(bad)
	if all.has(bad):
		rows.append(all[bad])
	while rows.size() < 6 and not extra.is_empty():
		var k: String = extra[r.randi() % extra.size()]
		extra.erase(k)
		rows.append(all[k])
	return rows


func _result(ok: bool) -> void:
	Sfx.play("right" if ok else "wrong")
	if ok:
		score += 1
		if _bad != "":
			App.profile.seen["flags"] = App.profile.seen.get("flags", 0) + 1
			if App.profile.seen["flags"] >= 5:
				App.quest("flags")
	else:
		lives -= 1
	paint_head()
	var head := ""
	var why := ""
	if _bad == "":
		head = "Right, these are clean." if ok else "These accounts were fine."
		why = "Every line moves roughly in step with sales. Healthy accounts are a little dull."
	else:
		head = "%s it is." % CASES[_bad].line if ok else "It was: %s." % CASES[_bad].line.to_lower()
		why = CASES[_bad].why
	put_foot([verdict(ok, head), Kit.label(why, 16, Kit.INK, "body", true), wide_button("Next accounts" if lives > 0 else "See result", func():
		if lives > 0:
			_deal()
		else:
			game_over("flags", "Sets of accounts judged correctly.", "Compare everything with sales. A line that grows much faster than sales needs a good explanation."), "good" if ok else "bad")], Kit.MINT if ok else Kit.ROSE)
