extends SceneTree

# On-screen control checks (Touch). Run from the project folder:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_touch.gd

var failures := 0
var game: Node
var step := 0
var seen := {}


func _initialize() -> void:
	Controls.save_path = "user://test_controls.cfg"
	Progress.path = "user://test_touch_progress.cfg"
	DirAccess.remove_absolute(Progress.path)
	# Its own _physics_process notes what the game saw, after Touch has run.
	game = (load("res://scripts/game.gd") as GDScript).new()
	root.add_child(game)
	physics_frame.connect(_tick)


func _touch() -> Touch:
	for c in game.get_children():
		if c is Touch:
			return c
	return null


func _finger(idx: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = at
	ev.pressed = down
	_touch()._input(ev)


func _at(id: String) -> Vector2:
	for b: Dictionary in _touch().buttons:
		if b["id"] == id:
			return b["at"]
	return Vector2.ZERO


# Emitted before each tick's _physics_process, so each step sees what the last one did.
func _tick() -> void:
	step += 1
	var t := _touch()
	match step:
		3:
			_expect(not Touch.active, "no on-screen controls until something is touched")
			_finger(0, Vector2(600, 400), true)
			_finger(0, Vector2(600, 400), false)
			_expect(Touch.active and game.screen.menu == "main", "the first touch only brings them up")
		5:
			# ARCADE, the first row of the title menu.
			_finger(0, t.offset_xy + Vector2(640, 330), true)
			_finger(0, t.offset_xy + Vector2(640, 330), false)
		7:
			_expect(game.screen.menu == "arcade", "tapping a menu row opens it")
			_finger(0, _at("back"), true)
			_finger(0, _at("back"), false)
		9:
			_expect(game.screen.menu == "main", "BACK goes back, even let go within a tick")
			_finger(0, t.stick + Vector2(0, t.stick_r * 0.8), true)
		12:
			_expect(game.screen.sel == 1, "the pad moves the cursor one row per push")
			_finger(0, Vector2.ZERO, false)
			game.session["mode"] = "cpu"
			OS.set_environment("GF_NO_TALK", "1")
			game.goto("fight")
		15:
			_expect(t.mode == "fight", "a fight brings up the attack buttons")
			_finger(0, t.stick + Vector2(1, 1).normalized() * t.stick_r, true)
			_finger(1, _at("h"), true)
		17:
			_expect(Controls.read(0) == (Inp.RIGHT | Inp.DOWN | Inp.H), "down-forward and HEAVY together")
			_finger(1, _at("h"), false)
			_finger(1, _at("p"), true)
			_finger(0, Vector2.ZERO, false)
		19:
			_expect(Controls.read(0) == Inp.P, "letting go of the pad and changing attack")
			var drag := InputEventScreenDrag.new()
			drag.index = 1
			drag.position = _at("k")
			t._input(drag)
		21:
			_expect(Controls.read(0) == Inp.K, "a thumb slides from PUNCH to KICK")
			_finger(1, Vector2.ZERO, false)
		23:
			_expect(Controls.read(0) == 0, "nothing stays held")
			_finger(1, _at("pause"), true)
			_finger(1, _at("pause"), false)
		26:
			_expect(game.screen.paused and t.mode == "menu", "the pause button pauses")
			_finger(0, t.offset_xy + Vector2(640, 560), true)   # RESUME
			_finger(0, Vector2.ZERO, false)
		29:
			_expect(not game.screen.paused, "tapping RESUME resumes")
			# Hera has stormed in (see FightScreen._draw_challenge).
			game.screen.sim.phase = FightSim.Phase.OVER
			game.screen._expect_challenger("hera")
			game.screen.over_t = game.screen.challenge_at + 100
		31:
			_finger(0, t.offset_xy + Vector2(640, 684), true)   # NOT TODAY
			_finger(0, Vector2.ZERO, false)
		34:
			_expect(game.screen is TitleScreen, "a challenger's menu can be tapped")
			game.session["mode"] = "training"
			game.goto("fight")
		37:
			game.screen.paused = true
		39:
			_finger(0, t.offset_xy + Vector2(930, 288), true)   # MOVE LIST
			_finger(0, Vector2.ZERO, false)
		42:
			_expect(game.screen.paused and not game.screen.trainer.moves, "so can Training's options")
			game.screen.paused = false
		45:
			_finger(0, _at("s"), true)
			var key := InputEventKey.new()
			key.physical_keycode = KEY_D
			key.pressed = true
			t._input(key)
		47:
			_expect(not Touch.active and Controls.read(0) == 0, "a key press puts them away and lets go")
			_expect(root.canvas_transform.origin == Vector2.ZERO, "and the picture goes back to normal")
			if failures == 0:
				print("All tests passed.")
			else:
				print("%d test(s) failed." % failures)
			quit(1 if failures > 0 else 0)


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("  ok    ", description)
	else:
		failures += 1
		printerr("  FAIL  ", description)
