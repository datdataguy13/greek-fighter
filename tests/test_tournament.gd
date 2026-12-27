extends SceneTree

# The tournament from the fighter grid to a fight, played through the real
# screens with four controllers' worth of button presses. Run from the project folder:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_tournament.gd

var failures := 0
var game: Node
var step := 0
var plan: Array = []   # [actions to press, check to make two ticks later]
var held: Array = []


func _initialize() -> void:
	Controls.save_path = "user://test_controls.cfg"
	Progress.path = "user://test_tour_progress.cfg"
	DirAccess.remove_absolute(Progress.path)
	game = (load("res://scripts/game.gd") as GDScript).new()
	root.add_child(game)
	_plan()
	physics_frame.connect(_tick)


func _do(actions: Array, what := "", check := Callable()) -> void:
	plan.append([actions, what, check])


func _st() -> Array:
	return game.screen.state


func _plan() -> void:
	_do([])
	_do([], "", func() -> bool:
		game.session["mode"] = "tournament"
		game.goto("tour_select")
		return true)
	_do([], "nobody has joined at first", func() -> bool: return _st() == ["out", "out", "out", "out"])
	_do([], "secret guests are nowhere to be seen without their code", func() -> bool:
		var offered: Array = game.screen.defs.map(func(d: Dictionary) -> String: return d["id"]) + TournamentScreen.choice_list()
		var hidden: Array = Progress.SECRET.filter(func(id: String) -> bool: return id in TournamentScreen.choice_list())
		return hidden.is_empty() and not Guests.IDS.any(func(id: String) -> bool: return id in offered))
	_do(["p1_ok", "p3_ok"], "controllers 1 and 3 join as players 1 and 3", func() -> bool: return _st() == ["pick", "out", "pick", "out"])
	_do(["p1_right"], "each moves only their own cursor", func() -> bool: return game.screen.cur[0] == 1 and game.screen.cur[2] == game.screen.cols)
	_do([], "", func() -> bool:
		game.screen.cur[2] = 1   # the same fighter as player 1
		return true)
	_do(["p1_ok"])
	_do(["p1_ok"], "player 1 is ready", func() -> bool: return _st()[0] == "ready")
	_do(["p1_ok"], "but it waits for player 3", func() -> bool: return game.screen is TourSelectScreen)
	_do(["p3_ok"])
	_do(["p3_ok"], "two players with one fighter wear different outfits", func() -> bool:
		return _st()[2] == "ready" and game.screen.costume[2] != game.screen.costume[0])
	_do(["p4_s"], "Special on any controller changes the CPU level", func() -> bool: return game.session["level_idx"] == 2)
	_do(["p4_ok"], "someone else can still join", func() -> bool: return _st()[3] == "pick" and not game.screen._everyone_ready())
	_do(["p4_back"], "and drop out again", func() -> bool: return _st()[3] == "out" and game.screen is TourSelectScreen)
	_do(["p3_ok"], "then OK goes on to the tournament, with START picked", func() -> bool:
		return game.screen is TournamentScreen and game.screen.sel == game.screen.setup["count"] + TournamentScreen.FIRST)
	_do([], "the players come first, on their own controllers", func() -> bool:
		var slots: Array = game.screen.setup["slots"].slice(0, 4)
		return Tournament.assign_pads(slots) == [0, 2, -1, -1] and Tournament.player_numbers(slots) == [1, 3, 0, 0])
	_do(["p3_back"], "BACK returns to the grid with everyone still ready", func() -> bool:
		return game.screen is TourSelectScreen and _st() == ["ready", "out", "ready", "out"] and game.screen.cur[2] == 1)
	_do(["p1_ok"], "and OK goes on again", func() -> bool: return game.screen is TournamentScreen)
	_do(["p3_ok"], "player 3 can press START", func() -> bool: return game.screen.phase == "bracket")
	_do(["p3_s"], "Special says which player a controller is", func() -> bool: return game.screen.who_am_i == 2 and game.screen.who_t > 0)
	_do([], "PLAYER 3 is called that in the bracket", func() -> bool:
		var names: Array = game.session["tournament"]["entrants"].map(func(e: Dictionary) -> String: return e["name"])
		return "Player 3" in names and not "Player 2" in names)
	_do([], "", func() -> bool:
		# Straight to player 3's fight.
		var t: Dictionary = game.session["tournament"]
		for m in t["rounds"][0].size():
			for k in 2:
				var e: int = t["rounds"][0][m][k]
				if t["entrants"][e]["pad"] == 2:
					Tournament.start_match(game.session, [0, m])
		game.goto("fight")
		return true)
	_do([], "and in the fight", func() -> bool: return "PLAYER 3" in [game.screen._label(0), game.screen._label(1)])


func _tick() -> void:
	step += 1
	var k := step / 4
	if k >= plan.size():
		if failures == 0:
			print("All tests passed.")
		else:
			print("%d test(s) failed." % failures)
		quit(1 if failures > 0 else 0)
		return
	match step % 4:
		0:
			for a: String in plan[k][0]:
				Input.action_press(a)
		2:
			for a: String in plan[k][0]:
				Input.action_release(a)
		3:
			if plan[k][2].is_valid() and not plan[k][2].call():
				failures += 1
				print("  FAIL: %s" % plan[k][1])
			elif plan[k][1] != "":
				print("  ok: %s" % plan[k][1])
