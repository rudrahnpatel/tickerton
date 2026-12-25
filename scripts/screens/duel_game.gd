class_name DuelGame
extends GameBase
## Which of two companies is the better buy at today's price?

const GOOD := ["compounder", "steady", "gem", "growth"]
const BAD := ["hype", "trap", "debtor", "cooked", "cyclical"]
const ROWS := [["pe", "P/E"], ["growth", "Sales growth"], ["op_margin", "Operating margin"], ["was", "Margin a year ago"], ["debt_years", "Debt, years of profit"], ["cash_conv", "Cash per $1 profit"], ["dilution", "Share count"], ["yield", "Dividend yield"]]

var _pair: Array = []
var _streak := 0


func build() -> void:
	rng.randomize()
	frame("Deed Duel")
	_deal()


func _company(type: String) -> Dictionary:
	var fits := range(Companies.LIST.size()).filter(func(i): return Companies.LIST[i].types.has(type) and (_pair.is_empty() or _pair[0].id != i))
	var id: int = fits[rng.randi() % fits.size()]
	while true:
		var c := Biz.create(rng, type, Companies.LIST[id].sales)
		var v := Biz.true_value(c)
		var y := Biz.year(c)
		if type == "cyclical" and not c.at_peak or c.twist or v <= 0.0:
			continue
		var gap: float = c.gap0
		if type == "cooked":
			gap = log(maxf(20.0 * y.ni / v, 1.5))
		elif GOOD.has(type):
			gap = rng.randf_range(-0.35, 0.0)
		var k: float = v * exp(gap) / y.shares / rng.randf_range(12.0, 90.0)
		for r in c.reports:
			r.shares *= k
		var price: float = v * exp(gap) / (y.shares * k)
		var m := Analysis.measure(c, price)
		m.was = m.op_margin_was
		return {"id": id, "type": type, "m": m, "deal": exp(-gap)}
	return {}


func _deal() -> void:
	_pair = []
	var good: String = GOOD[rng.randi() % GOOD.size()]
	_pair.append(_company(good))
	_pair.append(_company(BAD[rng.randi() % BAD.size()]))
	if rng.randf() < 0.5:
		_pair.reverse()
	Kit.clear(body)
	Kit.clear(foot)
	body.add_child(Kit.label("Which would you rather own at this price?", 18, Kit.INK, "bold", true))
	var c := Kit.card(Kit.CARD, 10, 0)
	var top := Kit.hbox(10)
	for i in 2:
		var info: Dictionary = Companies.LIST[_pair[i].id]
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := Kit.box(Color(info.color).lerp(Color.WHITE, 0.5), 11, 9)
		p.add_theme_stylebox_override("panel", b)
		var v := Kit.vbox(4)
		var pic := Kit.badge(0, 58, Companies.LIST[_pair[i].id])
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pic)
		var n := Kit.label(info.name, 16, Kit.INK, "bold", true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var t := Kit.label(info.trade, 14, Kit.INK)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		p.add_child(v)
		top.add_child(p)
	c[1].add_child(top)
	c[1].add_child(Kit.gap(6))
	for r in ROWS:
		var row := Kit.hbox(4)
		row.custom_minimum_size.y = 35
		var a := _figure(r[0], 0)
		var b := _figure(r[0], 1)
		var l := Kit.label(r[1], 14, Kit.INK_SOFT, "semi")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = 1.7
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(a)
		row.add_child(l)
		row.add_child(b)
		c[1].add_child(row)
		if r != ROWS[-1]:
			c[1].add_child(Kit.rule(Color(Kit.LINE, 0.6)))
	body.add_child(c[0])
	var btns := Kit.hbox(10)
	for i in 2:
		btns.add_child(wide_button(Companies.LIST[_pair[i].id].name, func(): _choose(i)))
	put_foot([btns])


func _figure(k: String, i: int) -> Label:
	var l := Kit.label(Explain.show("op_margin" if k == "was" else k, _pair[i].m[k]), 18, Kit.INK, "num")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _choose(i: int) -> void:
	var best := 0 if _pair[0].deal > _pair[1].deal else 1
	var ok := i == best
	Sfx.play("right" if ok else "wrong")
	if ok:
		_streak += 1
		score = maxi(score, _streak)
		if _streak >= 5:
			App.quest("duel")
	else:
		_streak = 0
		lives -= 1
	paint_head(true, "%d in a row" % _streak)
	var w: Dictionary = _pair[best]
	var l: Dictionary = _pair[1 - best]
	var wn: String = Companies.LIST[w.id].name
	var ln: String = Companies.LIST[l.id].name
	var parts := [verdict(ok, "%s: %s." % [wn, String(Companies.PERSONALITY[w.type].name).to_lower()])]
	parts.append(Kit.label(Analysis.debate(w.m, 17.0).bull[0].say, 16, Kit.INK, "body", true))
	parts.append(Kit.label("%s: %s. %s" % [ln, String(Companies.PERSONALITY[l.type].name).to_lower(), Analysis.debate(l.m, 17.0).bear[0].say], 16, Kit.INK, "body", true))
	parts.append(wide_button("Next duel" if lives > 0 else "See result", func():
		if lives > 0:
			_deal()
		else:
			game_over("duel", "Longest run of right answers.", "Check debt and cash before you look at the P/E. A low P/E with shrinking sales, or profits with no cash, is not a bargain."), "good" if ok else "bad"))
	put_foot(parts, Kit.MINT if ok else Kit.ROSE)
	(func(): scroller.scroll_vertical = 0).call_deferred()
