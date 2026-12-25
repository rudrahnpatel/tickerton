class_name GuessGame
extends GameBase
## Mental arithmetic for value: profit per share times a fair multiple.

const ROUNDS := 5

var _round := 0
var _fair := 0.0


func build() -> void:
	rng.randomize()
	frame("Name Your Price", 640)
	_deal()


func _deal() -> void:
	_round += 1
	paint_head(false, "%d of %d" % [_round, ROUNDS])
	Kit.clear(body)
	var eps := snappedf(rng.randf_range(1.0, 7.0), 0.5)
	var g := rng.randi_range(0, 12)
	_fair = eps * (8.5 + 2.0 * g)
	var id := rng.randi() % Companies.LIST.size()
	var info: Dictionary = Companies.LIST[id]
	var c := Kit.card(Kit.CARD, 16, 8)
	var h := Kit.hbox(12)
	h.add_child(Kit.badge(0, 60, info))
	h.add_child(Kit.sign_text(info.name, 20))
	c[1].add_child(h)
	c[1].add_child(Leader.make("Profit per share", Fmt.price(eps), Kit.INK, true, 18))
	c[1].add_child(Leader.make("Expected growth a year", "%d%%" % g, Kit.INK, true, 18))
	body.add_child(c[0])
	var tip := Kit.card(Kit.BUTTER, 14, 4)
	tip[1].add_child(Kit.label("Benjamin Graham's rule of thumb", 16, Kit.INK, "bold", true))
	tip[1].add_child(Kit.label("Fair P/E is about 8.5, plus twice the growth rate. Fair price is that P/E times profit per share.", 16, Kit.INK, "body", true))
	body.add_child(tip[0])
	var a := Kit.card(Kit.CARD, 16, 10)
	var l := Kit.label("$50", 44, Kit.INK, "sign")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := HSlider.new()
	s.min_value = 5
	s.max_value = 240
	s.step = 1
	s.value = 50
	s.custom_minimum_size.y = 44
	s.accessibility_name = "Your price"
	s.value_changed.connect(func(v): l.text = "$%d" % v)
	a[1].add_child(l)
	a[1].add_child(s)
	var ends := Kit.hbox(8)
	ends.add_child(Kit.icon_button("minus", "plain", "One dollar less", func(): s.value -= 1))
	ends.add_child(Kit.spacer())
	ends.add_child(Kit.icon_button("plus", "plain", "One dollar more", func(): s.value += 1))
	a[1].add_child(ends)
	body.add_child(a[0])
	put_foot([wide_button("That's my price", func(): _check(s, eps, g))], Color.TRANSPARENT, 640)


func _check(s: HSlider, eps: float, g: int) -> void:
	s.editable = false
	var off := maxf(absf(s.value - _fair) - 0.5, 0.0) / _fair  # the slider moves in whole dollars
	var pts := clampi(roundi(100.0 * (1.0 - maxf(off - 0.02, 0.0) / 0.4)), 0, 100)
	score += pts
	var ok := pts >= 60
	Sfx.play("right" if ok else "wrong")
	var head := "%d points. Fair price: %s" % [pts, Fmt.price(_fair)]
	var why := "8.5 + 2 × %d gives a P/E of %s. Times %s profit per share is %s." % [g, str(8.5 + 2.0 * g), Fmt.price(eps), Fmt.price(_fair)]
	put_foot([verdict(ok, head), Kit.label(why, 16, Kit.INK, "body", true), wide_button("Next company" if _round < ROUNDS else "See result", func():
		if _round < ROUNDS:
			_deal()
		else:
			game_over("guess", "Points out of 500.", "A rule of thumb gives you a rough price in seconds. For a real decision, look at debt, cash and how sure that growth is."), "good" if ok else "bad")], Kit.MINT if ok else Kit.ROSE, 640)
