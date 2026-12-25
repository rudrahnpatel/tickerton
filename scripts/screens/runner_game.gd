class_name RunnerGame
extends GameBase
## Trade an unknown chart one candle at a time with a fixed risk per trade.

const WARM := 50       ## candles that only feed the averages
const SHOWN := 28      ## history on screen at the start
const DAYS := 60
const START := 10000.0
const RISK := 0.02
const FEE := 0.001
const PACE := 0.55

var _tape: Array = []
var _at := 0
var _cash := START
var _shares := 0
var _entry := 0.0
var _stop := 0.0
var _gap := 0.06
var _trades: Array = []
var _run := false
var _acc := 0.0
var _chart: Charts.Price
var _info: Label
var _buy: Button
var _play: Button
var _choice: Control
var _done := false


func build() -> void:
	rng.randomize()
	frame("Chart Runner", 900)
	_tape = Tape.market(rng, WARM + SHOWN + DAYS)
	_at = WARM + SHOWN - 1
	var c := Kit.card(Kit.CARD, 10, 6)
	_chart = Charts.Price.new()
	_chart.warm = WARM
	_chart.custom_minimum_size.y = 330 if not wide else 380
	c[1].add_child(_chart)
	var keys := Kit.hbox(14)
	for k in [[Charts.C_FAST, "20-day average"], [Charts.C_SLOW, "50-day average"]]:
		var r := Kit.hbox(6)
		r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var l := ColorRect.new()
		l.color = k[0]
		l.custom_minimum_size = Vector2(16, 3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(l)
		r.add_child(Kit.label(k[1], 14))
		keys.add_child(r)
	c[1].add_child(keys)
	body.add_child(c[0])
	_info = Kit.label("", 16, Kit.INK, "num", true)
	body.add_child(_info)
	_choice = Kit.vbox(6)
	_choice.add_child(Kit.label("Stop-loss distance. Each trade risks 2% of your money, so a tighter stop buys more shares.", 15, Kit.INK, "body", true))
	_choice.add_child(Kit.tabs([["0.03", "Tight, 3%"], ["0.06", "Medium, 6%"], ["0.1", "Wide, 10%"]], "0.06", func(k):
		_gap = float(k)
		_paint(), true))
	body.add_child(_choice)
	var row := Kit.hbox(10)
	_play = wide_button("Run", _toggle, "dark")
	_buy = wide_button("Buy", _trade)
	row.add_child(_play)
	row.add_child(Kit.icon_button("caret-right", "plain", "Next day", func():
		_run = false
		_step()))
	row.add_child(_buy)
	put_foot([row], Color.TRANSPARENT, 900)
	_paint()


func _process(delta: float) -> void:
	if not _run or _done:
		return
	_acc += delta
	if _acc >= PACE:
		_acc = 0.0
		_step()


func _toggle() -> void:
	_run = not _run
	_paint()


func _worth() -> float:
	return _cash + _shares * float(_tape[_at].c)


func _trade() -> void:
	if _done:
		return
	var p: float = _tape[_at].c
	if _shares > 0:
		_close(p, false)
	else:
		_shares = mini(int(_worth() * RISK / (p * _gap)), int(_cash / (p * (1.0 + FEE))))
		if _shares < 1:
			return
		_cash -= _shares * p * (1.0 + FEE)
		_entry = p
		_stop = p * (1.0 - _gap)
		_chart.marks.append({"day": _at, "price": p, "buy": true})
		Sfx.play("buy")
	_paint()


func _close(p: float, stopped: bool) -> void:
	_cash += _shares * p * (1.0 - FEE)
	_trades.append(_shares * (p - _entry) - _shares * (p + _entry) * FEE)
	_chart.marks.append({"day": _at, "price": p, "buy": false})
	_shares = 0
	_stop = 0.0
	Sfx.play("wrong" if stopped else "sell")
	if stopped:
		main.toast("Stopped out at %s. Loss: %s" % [Fmt.price(p), Fmt.cash(-_trades[-1])], "bad")


func _step() -> void:
	if _done:
		return
	_at += 1
	var b: Dictionary = _tape[_at]
	if _shares > 0 and b.l <= _stop:
		_close(minf(_stop, b.o), true)
	if _at >= _tape.size() - 1:
		if _shares > 0:
			_close(b.c, false)
		_done = true
		_run = false
		_paint()
		_wrap_up.call_deferred()
		return
	_paint()


func _paint() -> void:
	_chart.own = _tape.slice(0, _at + 1)
	_chart.stop = _stop
	_chart.queue_redraw()
	var left := _tape.size() - 1 - _at
	paint_head(false, "%d days left" % left)
	var gain := _worth() - START
	if _shares > 0:
		var open: float = _shares * (float(_tape[_at].c) - _entry)
		_info.text = "Account %s. Holding %d shares, %s so far. Stop at %s." % [Fmt.cash(_worth()), _shares, Fmt.signed_cash(open), Fmt.price(_stop)]
	else:
		_info.text = "Account %s (%s). Waiting." % [Fmt.cash(_worth()), Fmt.signed_cash(gain)]
	_choice.modulate.a = 0.4 if _shares > 0 else 1.0
	_play.text = "Pause" if _run else "Run"
	_buy.text = "Sell" if _shares > 0 else "Buy"
	Kit.paint_button(_buy, "good" if _shares > 0 and _tape[_at].c >= _entry else ("bad" if _shares > 0 else "primary"))


func _wrap_up() -> void:
	var wins := _trades.filter(func(t): return t > 0.0)
	var losses := _trades.filter(func(t): return t <= 0.0)
	var total := 0.0
	for t in _trades:
		total += t
	score = maxi(roundi(total), 0)
	var first: float = _tape[WARM + SHOWN - 1].c
	var hold: float = START * (_tape[-1].c / first - 1.0)
	var tip := ""
	if _trades.is_empty():
		tip = "You never traded. Sitting out is a real choice, and often the best one. Holding from the start would have made %s." % Fmt.signed_cash(hold)
	else:
		var aw := 0.0
		for t in wins:
			aw += t / wins.size()
		var al := 0.0
		for t in losses:
			al -= t / losses.size()
		tip = "%d trade%s, %s won. " % [_trades.size(), "" if _trades.size() == 1 else "s", Fmt.pct(wins.size() / float(_trades.size()))]
		if not wins.is_empty() and not losses.is_empty():
			tip += "Average win %s, average loss %s. " % [Fmt.cash(aw), Fmt.cash(al)]
			tip += "Your wins were bigger than your losses, which is what pays in the long run. " if aw > al * 1.2 else "Try letting winners run and cutting losers sooner. "
		tip += "All in from day one would have made %s, with far more at risk." % Fmt.signed_cash(hold)
	game_over("runner", "Profit over 60 days." if total > 0.0 else "A losing run. It happens to everyone.", tip, Fmt.signed_cash(total))
