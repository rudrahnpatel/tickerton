class_name WordsScreen
extends Screen

func build() -> void:
	var col := page(700)
	col.add_child(Kit.sign_text("Glossary", 26))
	var find := LineEdit.new()
	find.placeholder_text = "Find a word"
	find.clear_button_enabled = true
	find.custom_minimum_size.y = 48
	find.add_theme_font_size_override("font_size", 17)
	find.add_theme_color_override("font_color", Kit.INK)
	find.add_theme_color_override("font_placeholder_color", Kit.INK_SOFT)
	find.add_theme_color_override("caret_color", Kit.INK)
	find.add_theme_color_override("clear_button_color", Kit.INK)
	var b := Kit.box(Kit.CARD, 12, 10)
	b.border_color = Kit.LINE
	b.set_border_width_all(2)
	find.add_theme_stylebox_override("normal", b)
	var bf := b.duplicate()
	bf.border_color = Kit.SKY_DEEP
	find.add_theme_stylebox_override("focus", bf)
	col.add_child(find)
	var list := Kit.vbox(8)
	col.add_child(list)
	var fill_list := func(q: String):
		Kit.clear(list)
		for w in Explain.WORDS:
			if q == "" or (w[0] + " " + w[1]).to_lower().contains(q.to_lower().strip_edges()):
				var c := Kit.card(Kit.CARD, 13, 2)
				c[1].add_child(Kit.label(w[0], 17, Kit.INK, "bold", true))
				c[1].add_child(Kit.label(w[1], 16, Kit.INK, "body", true))
				list.add_child(c[0])
		if list.get_child_count() == 0:
			list.add_child(Kit.label("No match. Try a shorter word.", 16, Kit.INK_SOFT, "body", true))
	find.text_changed.connect(fill_list)
	fill_list.call("")
