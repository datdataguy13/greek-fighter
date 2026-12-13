extends SceneTree

# Keyboard remapping checks (Controls.bind, presets, saving). Run from the
# project folder:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_controls.gd

var failures := 0


func _initialize() -> void:
	Controls.save_path = "user://test_controls.cfg"
	DirAccess.remove_absolute(Controls.save_path)
	Controls.setup()

	# Presets: every action has a key, no key twice, nothing reserved.
	var presets_ok := true
	for p in Controls.PRESETS:
		var seen := {}
		for i in 2:
			for a in Controls.ACTIONS:
				var code: int = p[i + 1].get(a, 0)
				if code == 0 or seen.has(code) or code in Controls.RESERVED:
					presets_ok = false
				seen[code] = true
	_expect(presets_ok, "presets give every action its own key, none reserved")
	_expect(Controls.preset_index() == 0, "with nothing saved the classic keys are in use")
	_expect(_pressed_by("p1_p", KEY_F) and _pressed_by("p2_p", KEY_K), "classic keys are in the input map")

	# A free key just moves; a taken key swaps.
	_expect(Controls.bind(0, "p", KEY_J) == "", "binding a free key says nothing")
	_expect(_pressed_by("p1_p", KEY_J) and not _pressed_by("p1_p", KEY_F), "the input map follows a new key")
	var note := Controls.bind(0, "p", KEY_K)
	_expect(Controls.keys[0]["p"] == KEY_K and Controls.keys[1]["p"] == KEY_J, "a taken key swaps with the old one")
	_expect(note.begins_with("SWAPPED: P2 PUNCH"), "a swap is reported: " + note)
	_expect(Controls.bind(0, "k", KEY_ESCAPE).begins_with("ESC"), "reserved keys are refused")
	_expect(Controls.keys[0]["k"] == KEY_G, "a refused key changes nothing")
	_expect(Controls.preset_index() == -1, "changed keys are a custom layout")

	# Saved keys come back; a broken save falls back to classic.
	var mine: Array = [Controls.keys[0].duplicate(), Controls.keys[1].duplicate()]
	Controls.load_keys()
	_expect(Controls.keys == mine, "keys are saved and loaded")
	var cfg := ConfigFile.new()
	cfg.load(Controls.save_path)
	cfg.set_value("keys", "p2_k", Controls.keys[0]["k"])
	cfg.save(Controls.save_path)
	Controls.load_keys()
	_expect(Controls.preset_index() == 0, "a save with a key used twice falls back to classic")

	Controls.use_preset(1)
	_expect(Controls.preset_index() == 1 and _pressed_by("p2_p", Controls.PRESETS[1][2]["p"]), "a preset is applied")
	Controls.use_preset(0)
	_expect(Controls.move_label(0) == "W A S D" and Controls.move_label(1) == "ARROWS", "move labels")
	_expect(Controls.attack_label(1, "h") == ";" and Controls.key_name(KEY_KP_4) == "NUM 4", "key names")

	# The CONTROLS screen: a key pressed while it waits sets the picked action;
	# Esc cancels.
	var screen := ControlsScreen.new()
	root.add_child(screen)
	screen.row = 4
	screen.col = 0
	screen.capturing = true
	screen._input(_key(KEY_J))
	_expect(Controls.keys[0]["p"] == KEY_J and not screen.capturing, "the CONTROLS screen sets the key pressed")
	screen.capturing = true
	screen._input(_key(KEY_ESCAPE))
	_expect(Controls.keys[0]["p"] == KEY_J and not screen.capturing, "Esc cancels without changing the key")
	screen.free()

	# Controller kinds: every one draws each button it uses, and no button
	# does two things.
	var kinds_ok := true
	for type: String in Pads.ORDER:
		var t: Dictionary = Pads.TYPES[type]
		var used := {}
		for a in ["p", "k", "h", "s"]:
			for id: int in t["binds"][a]:
				if used.has(id) or Pads.label(type, id) == "?":
					kinds_ok = false
				used[id] = true
	_expect(kinds_ok, "every controller kind draws its buttons and uses each once")
	_expect(Pads.detect("Saffun Controller", true, true) == "gamecube", "the GameCube-style pad is recognised")
	_expect(Pads.detect("Xbox Wireless Controller", true, false) == "xbox", "Xbox")
	_expect(Pads.detect("DualSense Wireless Controller", true, false) == "playstation", "PS5")
	_expect(Pads.detect("Sony Interactive Entertainment Wireless Controller", true, true) == "playstation", "PS4 on Linux")
	_expect(Pads.detect("Nintendo Switch Pro Controller", true, false) == "switch", "Switch Pro")
	_expect(Pads.detect("USB Gamepad", true, true) == "arcade" and Pads.detect("USB Gamepad", true, false) == "xbox",
		"a USB Gamepad is the arcade stick only on the Pi")
	_expect(Pads.detect("Mystery Pad 3000", false, false) == "generic", "an unknown controller")
	_expect(Pads.TYPES["gamecube"]["binds"]["p"] == [JOY_BUTTON_A] and Pads.label("gamecube", JOY_BUTTON_X) == "B",
		"GameCube: the big A punches, B (reported as X) kicks")
	var ps: String = Pads.summary("playstation", Pads.STANDARD)[0]
	_expect(ps.begins_with("PUNCH SQUARE"), "PlayStation buttons are named: " + ps)
	var arc: Array = Pads.summary("arcade", Pads.TYPES["arcade"]["binds"])
	_expect(arc[0] == "TOP ROW:  PUNCH   PUNCH   HEAVY   SPECIAL" and arc[1] == "BOTTOM ROW:  KICK   KICK   HEAVY   SPECIAL",
		"arcade rows are worked out from its buttons")

	# Changing a controller button: it moves to its new action and leaves the
	# old one; the starting layout itself is untouched.
	var gc: Dictionary = Pads.TYPES["gamecube"]["binds"]
	var b1 := Pads.reassign(gc, JOY_BUTTON_RIGHT_SHOULDER, "h")
	_expect(b1["h"] == [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER] and b1["s"] == [JOY_BUTTON_Y], "Z moved from special to heavy")
	_expect(gc["s"] == [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER], "the GameCube starting layout is unchanged")
	var b2 := Pads.reassign(b1, Pads.LT, "s")
	_expect(b2["s"] == [JOY_BUTTON_Y, Pads.LT] and Pads.buttons_text("gamecube", b2, "s") == "Y / L", "L can be added as a second special")
	var b3 := Pads.reassign(b2, JOY_BUTTON_A, "")
	_expect(b3["p"].is_empty() and Pads.buttons_text("gamecube", b3, "p") == "-", "a button can be set to nothing")
	var fixed_ok := true
	for type: String in Pads.ORDER:
		for id in Pads.FIXED:
			if id in Pads.assignable(type):
				fixed_ok = false
	_expect(fixed_ok, "Start, Select and Home can't be changed")

	# Menus pick and go back with each console's usual buttons, not the
	# fight buttons.
	var xm := Pads.menu_buttons("xbox", Pads.TYPES["xbox"]["binds"])
	_expect(xm == [[JOY_BUTTON_A], [JOY_BUTTON_B]], "Xbox menus: A picks, B goes back")
	var pm := Pads.menu_buttons("playstation", Pads.TYPES["playstation"]["binds"])
	_expect(Pads.label("playstation", pm[0][0]) == "CROSS" and Pads.label("playstation", pm[1][0]) == "CIRCLE",
		"PlayStation menus: cross picks, circle goes back")
	var sm := Pads.menu_buttons("switch", Pads.TYPES["switch"]["binds"])
	_expect(Pads.label("switch", sm[0][0]) == "B" and Pads.label("switch", sm[1][0]) == "A",
		"Switch menus: B (the bottom button) picks, A goes back")
	var gm := Pads.menu_buttons("gamecube", gc)
	_expect(Pads.label("gamecube", gm[0][0]) == "A" and Pads.label("gamecube", gm[1][0]) == "B",
		"GameCube menus: A picks, B goes back")
	var am := Pads.menu_buttons("arcade", Pads.TYPES["arcade"]["binds"])
	_expect(am[0].size() == 6 and am[1] == [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER],
		"arcade menus follow the fight buttons (punch / heavy / special pick, kick goes back)")
	var apart := true
	for type: String in Pads.ORDER:
		var m := Pads.menu_buttons(type, Pads.TYPES[type]["binds"])
		for id: int in m[0]:
			if id in m[1]:
				apart = false
	_expect(apart, "no button both picks and goes back")
	_expect(_pad_in("p1_ok", 0, JOY_BUTTON_A) and _pad_in("p1_back", 0, JOY_BUTTON_B) and not _pad_in("p1_back", 0, JOY_BUTTON_A),
		"the input map has the gamepad's menu buttons")
	var names := {"PUNCH": "SQUARE", "SPECIAL": "TRIANGLE"}
	_expect(FightScreen._with_buttons("down, down + Special", names) == "down, down + Special (TRIANGLE)",
		"the move list names the button in a super command")
	_expect(FightScreen._with_buttons("SPECIAL    or  D, DF, F + PUNCH", names) == "SPECIAL (TRIANGLE)    or  D, DF, F + PUNCH (SQUARE)",
		"the move list names every attack's button")
	_expect(FightScreen._with_buttons("FWD + KICK", names) == "FWD + KICK", "an attack without a name is left as it is")
	_expect(_pressed_by("p1_ok", Controls.keys[0]["p"]) and _pressed_by("p1_back", Controls.keys[0]["k"]),
		"on the keyboard, Punch picks and Kick goes back")

	# A kind picked for a controller is saved by its GUID.
	Controls.pad_choice = {"abc123": "snes"}
	Controls.save_keys()
	Controls.pad_choice = {}
	Controls.load_keys()
	_expect(Controls.pad_choice.get("abc123", "") == "snes", "a picked controller kind is saved and loaded")
	Controls.pad_binds = {"abc123": b2}
	Controls.save_keys()
	Controls.pad_binds = {}
	Controls.load_keys()
	_expect(Controls.pad_binds.get("abc123", {}) == b2, "changed controller buttons are saved and loaded")
	DirAccess.remove_absolute(Controls.save_path)

	# Tournament seats: side 0 can be driven by gamepad 3, then put back.
	Controls.seats = [2, 1]
	Controls._apply_pad(0)
	var on2 := false
	var on0 := false
	for ev in InputMap.action_get_events("p1_p"):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			on2 = on2 or ev.device == 2
			on0 = on0 or ev.device == 0
	_expect(on2 and not on0, "a seated gamepad drives that side's actions")
	Controls.seat([0, 1])
	_expect(Controls.seats == [0, 1] and _pad_in("p1_start", 0, JOY_BUTTON_START), "seat([0, 1]) puts gamepad 1 back on the left")
	_expect(Controls.seating([3, 2]) == [0, 1], "gamepads that aren't plugged in give way to the usual ones")

	if failures == 0:
		print("All tests passed.")
	else:
		print("%d test(s) failed." % failures)
	quit(1 if failures > 0 else 0)


func _key(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	return ev


func _pressed_by(action: String, code: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and ev.physical_keycode == code:
			return true
	return false


func _pad_in(action: String, device: int, button: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and ev.device == device and ev.button_index == button:
			return true
	return false


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("  ok    ", description)
	else:
		failures += 1
		printerr("  FAIL  ", description)
