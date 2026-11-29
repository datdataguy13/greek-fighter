extends SceneTree

# Entry point for tools/bench.gd (see there).

func _initialize() -> void:
	root.add_child((load("res://tools/bench.gd") as GDScript).new())
