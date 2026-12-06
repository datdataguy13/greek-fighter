extends Node

# Screenshot helper: boots the real game (see the GF_* variables in game.gd).
#   GF_FAST=<n>      run the simulation n times faster (to reach the end of a match)
#   GF_PAUSE_AT=<n>  open the pause menu after n frames
#   GF_CONTROLS_AT=<n>  open the CONTROLS overlay after n frames (title or
#                    fight); GF_CROW=<row>,<col> picks the highlighted row
#   GF_SEL=<n>       highlight a title menu row
#   GF_CPAGE=<0|1>   CONTROLS page (1 = GAMEPADS); GF_CTYPE=<kind> shows that
#                    controller kind (Pads.ORDER) as a preview; GF_CPICK=<id>
#                    rings that button as if picked for changing

var frames := 0


func _ready() -> void:
	if OS.has_environment("GF_FAST"):
		Engine.physics_ticks_per_second = 60 * int(OS.get_environment("GF_FAST"))
		Engine.max_physics_steps_per_frame = 64
	add_child((load("res://scripts/game.gd") as GDScript).new())


func _process(_delta: float) -> void:
	frames += 1
	if OS.has_environment("GF_PAUSE_AT") and frames == int(OS.get_environment("GF_PAUSE_AT")):
		var fight: Node = get_child(0).get("screen")
		fight.set("paused", true)
	if OS.has_environment("GF_SEL") and frames == 2:
		get_child(0).get("screen").set("sel", int(OS.get_environment("GF_SEL")))
	if OS.has_environment("GF_CONTROLS_AT") and frames == int(OS.get_environment("GF_CONTROLS_AT")):
		var screen: Node = get_child(0).get("screen")
		var c := ControlsScreen.new()
		if OS.has_environment("GF_CROW"):
			var rc := OS.get_environment("GF_CROW").split(",")
			c.row = int(rc[0])
			c.col = int(rc[1])
		if OS.has_environment("GF_CPAGE"):
			c.page = int(OS.get_environment("GF_CPAGE"))
		if OS.has_environment("GF_CPICK"):
			c.picked = int(OS.get_environment("GF_CPICK"))
		if OS.has_environment("GF_CTYPE"):
			c.preview = Pads.ORDER.find(OS.get_environment("GF_CTYPE"))
		screen.set("controls", c)
		screen.add_child(c)
