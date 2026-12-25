extends Node
## Compiles every script and reports failures. godot --headless res://tests/check_all.tscn
func _ready() -> void:
	var bad := 0
	for dir in ["res://scripts", "res://scripts/sim", "res://scripts/ui", "res://scripts/data", "res://scripts/screens"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s = load(dir + "/" + f)
				if s == null or not s.can_instantiate():
					bad += 1
					print("BAD ", f)
	print("scripts bad: ", bad)
	get_tree().quit(mini(bad, 1))
