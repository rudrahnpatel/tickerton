extends SceneTree
## Plays many seasons with simple robots. Args after --: first seed, count.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var first := int(a[0]) if a.size() > 0 else 1
	var count := int(a[1]) if a.size() > 1 else 20
	var tot := {}
	var by_type := {}
	var busts := 0
	var exposed := 0
	for sd in range(first, first + count):
		var m := Market.start(sd * 7919, 1)
		var start := {}
		for c in m.s.companies:
			start[c.id] = c.tr
		var bots := {"evidence": _pick(m, "evidence"), "low_pe": _pick(m, "low_pe"), "hot": _pick(m, "hot"), "random": _pick(m, "random")}
		while not m.is_over():
			m.step_day()
		for b in bots:
			var r := 0.0
			for id in bots[b]:
				r += m.s.companies[id].tr
			tot[b] = tot.get(b, []) + [r / bots[b].size() - 1.0]
		tot["fund"] = tot.get("fund", []) + [m.s.fund[-1] / 100.0 - 1.0]
		for c in m.s.companies:
			by_type[c.type] = by_type.get(c.type, []) + [c.tr - 1.0]
			busts += int(c.bust)
			exposed += int(c.exposed)
	print("DATA ", JSON.stringify({"tot": tot, "types": by_type, "busts": busts, "exposed": exposed}))
	quit()

func _pick(m: Market, how: String) -> Array:
	var l := []
	var street := Analysis.street_pe(m)
	for c in m.s.companies:
		var x := Analysis.measure(c, m.price(c.id))
		var sc := 0.0
		match how:
			"evidence":
				var ok: int = int(x.growth > 0.02) + int(x.debt_years < 2.5) + int(is_finite(x.cash_conv) and x.cash_conv > 0.7) + int(x.roe > 0.15 and x.roe < 5) + int(x.op_margin >= x.op_margin_was - 0.01)
				sc = ok * 10.0 - (x.pe / street * (3.0 if x.growth < 0.12 else 1.5) if is_finite(x.pe) else 20.0)
			"low_pe": sc = -x.pe if is_finite(x.pe) else -999.0
			"hot": sc = m.change(c.id, 120)
			"random": sc = float(hash([m.s.seed, c.id]) % 1000)
		l.append([sc, c.id])
	l.sort_custom(func(p, q): return p[0] > q[0])
	return l.slice(0, 4).map(func(e): return e[1])
