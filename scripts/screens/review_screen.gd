class_name ReviewScreen
extends Screen
## Report card for the player, then the curtain comes up on every company.

func build() -> void:
	var g := Review.grade(App.market, App.book)
	var live := App.market.is_live()
	if not live and not App.market.s.get("graded", false):
		App.market.s.graded = true
		App.profile.seasons.append({"you": g.you, "fund": g.fund, "letter": g.letter, "total": g.total, "at": App.clock()})
		App.quest("season")
		if g.you > g.fund and g.entries.size() > 0:
			App.quest("beat")
		App.add_xp(roundi(g.total))
		App.save_game()
		Sfx.play("win" if g.letter in ["A", "B"] else "bell")
	var col := page(860)
	col.add_child(Kit.sign_text("Your report card" if not live else "Report card so far", 27))
	var top := Kit.card(Kit.PLUM, 18, 10)
	var row := Kit.hbox(18)
	var stamp := PanelContainer.new()
	stamp.add_theme_stylebox_override("panel", Kit.box(Kit.SUN, 18, 0))
	stamp.custom_minimum_size = Vector2(104, 104)
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var big := Kit.label(g.letter, 66, Kit.PLUM_DEEP, "sign")
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_child(big)
	row.add_child(stamp)
	var v := Kit.vbox(4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Kit.label(Fmt.cash(g.worth), 30, Color.WHITE, "sign"))
	v.add_child(Kit.label("You %s, the fund %s" % [Fmt.signed_pct(g.you, 1), Fmt.signed_pct(g.fund, 1)], 17, Color.WHITE, "num", true))
	v.add_child(Kit.label("%s" % _headline(g), 16, Color("eadcf3"), "body", true))
	row.add_child(v)
	top[1].add_child(row)
	col.add_child(top[0])

	var m := Kit.card(Kit.CARD, 16, 12)
	for x in [
		["returns", "Results", "How you did against the fund."],
		["reasons", "Reasons", "%d of %d buys were backed by the facts." % [g.backed, g.picks] if g.picks > 0 else "You made no company picks to judge."],
		["spread", "Balance", "On average, your biggest holding was %s of your money." % Fmt.pct(g.top)],
		["costs", "Thrift", "Charges took %s. Your worst fall from a peak was %s." % [Fmt.cash(App.book.s.fees), Fmt.pct(g.drop)]],
	]:
		var b := Kit.vbox(3)
		b.add_child(Leader.make(x[1], str(roundi(g.marks[x[0]])), Kit.INK, true, 18))
		b.add_child(AcademyScreen.Progress.make(g.marks[x[0]] / 100.0, Kit.PLUM_LIGHT, Kit.PAPER, 11))
		b.add_child(Kit.label(x[2], 15, Kit.INK_SOFT, "body", true))
		m[1].add_child(b)
	col.add_child(m[0])

	if not g.entries.is_empty():
		col.add_child(Kit.sign_text("Skill or luck?", 20))
		col.add_child(Kit.label("A good decision can lose money and a bad one can win. Over many seasons, only the good ones keep paying.", 16, Kit.INK, "body", true))
		for e in g.entries.slice(0, 14):
			col.add_child(PortfolioScreen.entry(e.j, main, e.tag))

	if live:
		col.add_child(Kit.speech("bear", "calm", "A few weeks of prices say little about a business. Look again after the next yearly accounts."))
		col.add_child(Kit.button("Back to your portfolio", "primary", "", func(): main.show_screen("portfolio")))
		return
	col.add_child(Kit.gap(4))
	col.add_child(Kit.sign_text("Behind the curtain", 20))
	col.add_child(Kit.label("What each company really was all along, and the clue in its accounts.", 16, Kit.INK, "body", true))
	var ids := range(App.market.s.companies.size())
	ids.sort_custom(func(a, b): return App.market.s.companies[a].tr > App.market.s.companies[b].tr)
	for id in ids:
		col.add_child(_reveal(id))
	col.add_child(Kit.speech("bear", "happy", "Next season the companies swap personalities. The names won't help you, the reports will."))
	col.add_child(Kit.button("Start the next season", "primary", "play", func():
		App.new_season()
		main.show_screen("town")))
	col.add_child(Kit.button("Visit the Academy first", "plain", "graduation-cap", func(): main.show_screen("academy")))


func _headline(g: Dictionary) -> String:
	if g.entries.is_empty():
		return "You kept everything in cash. Safe, but the fund left you behind." if g.fund > g.you else "You sat it out, and this time the market fell without you."
	if g.you > g.fund and g.marks.reasons >= 65.0:
		return "You beat the fund, with good reasons. That is skill."
	if g.you > g.fund:
		return "You beat the fund, but the facts rarely backed you. Lucky year?"
	if g.marks.reasons >= 65.0:
		return "Good reasoning, bad luck. Keep doing this."
	return "The fund won. Look at which reasons let you down."


func _reveal(id: int) -> Control:
	var c: Dictionary = App.market.s.companies[id]
	var who: Dictionary = Companies.PERSONALITY[c.type]
	var info: Dictionary = Companies.now[id]
	var t := Kit.card(Kit.CARD, 12, 6)
	var row := Kit.hbox(12)
	row.add_child(Kit.badge(id, 56))
	var v := Kit.vbox(2)
	var top := Kit.hbox(6)
	top.add_child(Kit.label(info.name, 17, Kit.INK, "bold", true))
	top.add_child(Kit.label(Fmt.signed_pct(c.tr - 1.0), 17, Kit.tone(c.tr - 1.0), "num"))
	v.add_child(top)
	var name: String = who.name
	var clue: String = who.clue
	if c.twist and c.type == "turnaround":
		name = "Failed turnaround"
		clue = "It looked like it was recovering, then margins stalled. Comebacks often do, so keep these positions small."
	elif c.twist:
		name = "Hype that delivered"
		clue = "It lost money at first but margins really did climb. A few hyped companies make it. Most don't."
	v.add_child(Kit.label(name, 16, Kit.SKY_DEEP, "bold", true))
	v.add_child(Kit.label(clue, 15, Kit.INK, "body", true))
	if c.bust:
		v.add_child(Kit.label("It ran out of money and closed.", 15, Kit.down(), "semi", true))
	elif c.exposed:
		v.add_child(Kit.label("The auditors caught it.", 15, Kit.down(), "semi", true))
	row.add_child(v)
	t[1].add_child(row)
	return t[0]
