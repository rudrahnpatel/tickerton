class_name PracticeScreen
extends Screen

const GAMES := [
	{"id": "duel", "name": "Deed Duel", "body": "Two companies, two prices. Which is the better buy? Three lives.", "icon": "scales", "color": "3bb7a6", "unit": "in a row"},
	{"id": "flags", "name": "Red Flag Hunt", "body": "Something is wrong in these accounts. Or is it? Tap the guilty line.", "icon": "flag", "color": "e8894a", "unit": "found"},
	{"id": "runner", "name": "Chart Runner", "body": "Sixty days on an unknown chart. Enter, place your stop, get out in time.", "icon": "chart-line-up", "color": "d85a9e", "unit": "best profit"},
	{"id": "guess", "name": "Name Your Price", "body": "Profit and growth are given. Work out what a share should cost.", "icon": "tag", "color": "7f8cf0", "unit": "of 500"},
]


func build() -> void:
	var col := page(820)
	col.add_child(Kit.sign_text("Practice", 26))
	col.add_child(Kit.label("Quick games that train one skill at a time. Nothing here touches your season.", 16, Kit.INK, "body", true))
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	for g in GAMES:
		var t := Kit.tap_card(func(): main.show_screen(g.id), Color(g.color).lerp(Color.WHITE, 0.66), 18)
		var row := Kit.hbox(14)
		var dot := PanelContainer.new()
		dot.add_theme_stylebox_override("panel", Kit.box(Color(g.color), 16, 13))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		dot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		dot.add_child(Kit.icon(g.icon, 34, Kit.PLUM_DEEP))
		row.add_child(dot)
		var v := Kit.vbox(5)
		v.add_child(Kit.sign_text(g.name, 19))
		v.add_child(Kit.label(g.body, 16, Kit.INK, "body", true))
		var b: int = App.profile.best.get(g.id, 0)
		if b > 0:
			v.add_child(Kit.label("Best: %s %s" % [Fmt.cash(b) if g.id == "runner" else str(b), g.unit if g.id != "runner" else "profit"], 15, Kit.INK, "bold"))
		row.add_child(v)
		t[1].add_child(row)
		grid.add_child(t[0])
	col.add_child(grid)
