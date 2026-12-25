extends SceneTree
## Prints the state of a few towns. Run: godot --headless -s tests/sim_probe.gd
func _init() -> void:
	for sd in [1, 2]:
		var m := Market.start(sd, 1)
		print("--- seed ", sd)
		for c in m.s.companies:
			var y := Biz.year(c)
			var y1 := Biz.year(c, 4)
			var p := m.price(c.id)
			var bal: float = absf(y.assets - y.pay - y.debt - y.equity)
			print("%-10s %-5s P%7.2f P/E %6.1f P/V %.2f g %5.1f%% opm %5.1f%% roe %5.1f%% d/ebit %4.1f cover %5.1f cfo/ni %5.2f fcf/ni %5.2f yld %4.1f%% sh %+.1f%% bal %.4f" % [
				c.type, Companies.LIST[c.id].ticker, p, p / y.eps, p / m.true_price(c.id), (y.sales / y1.sales - 1) * 100, y.ebit / y.sales * 100, y.ni / y.equity * 100,
				y.debt / y.ebit, y.ebit / maxf(y.interest, 0.001), y.cfo / y.ni, y.fcf / y.ni, y.div / y.shares / p * 100, (y.shares / y1.shares - 1) * 100, bal])
	quit()
