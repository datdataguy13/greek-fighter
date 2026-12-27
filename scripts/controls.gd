class_name Controls
extends RefCounted

# Input actions for both players (keyboard + gamepad), registered in code so
# the project works the same on desktop, web and a Raspberry Pi.
# Gamepad 0 drives player 1 and gamepad 1 drives player 2, unless a
# tournament seats other gamepads (up to 4) on a side (see seat). Which gamepad
# buttons attack depends on the kind of controller (see Pads): it's worked
# out from the controller's name when it connects, and a kind picked on the
# CONTROLS screen is remembered for that controller.

# The keyboard keys each player can change on the CONTROLS screen, in the
# order it lists them, with the names it shows.
const ACTIONS := ["up", "down", "left", "right", "p", "k", "h", "s"]
const ACTION_NAMES := {"up": "UP / JUMP", "down": "DOWN / CROUCH", "left": "LEFT", "right": "RIGHT",
	"p": "PUNCH", "k": "KICK", "h": "HEAVY", "s": "SPECIAL"}
# Ready-made keyboard layouts: [name, player 1 keys, player 2 keys].
const PRESETS := [
	["CLASSIC",
		{"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "p": KEY_F, "k": KEY_G, "h": KEY_H, "s": KEY_T},
		{"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "p": KEY_K, "k": KEY_L, "h": KEY_SEMICOLON, "s": KEY_O}],
	# Two players with more room between their hands than CLASSIC: three
	# key columns (H J K) between player 1's attacks and player 2's.
	["SPREAD OUT",
		{"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "p": KEY_F, "k": KEY_G, "h": KEY_R, "s": KEY_T},
		{"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "p": KEY_L, "k": KEY_SEMICOLON, "h": KEY_APOSTROPHE, "s": KEY_O}],
	# One player against the CPU: arrows to move, the left hand's home row
	# to fight.
	["ONE PLAYER",
		{"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "p": KEY_A, "k": KEY_S, "h": KEY_D, "s": KEY_F},
		{"up": KEY_I, "down": KEY_K, "left": KEY_J, "right": KEY_L, "p": KEY_7, "k": KEY_8, "h": KEY_9, "s": KEY_0}],
	# A full-size keyboard: player 2 fights on the number pad.
	["NUMBER PAD",
		{"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "p": KEY_F, "k": KEY_G, "h": KEY_H, "s": KEY_T},
		{"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "p": KEY_KP_4, "k": KEY_KP_1, "h": KEY_KP_5, "s": KEY_KP_2}],
]
# Kept for the menus, so nobody can lock themselves out: Esc and P pause and
# back out, Enter always picks.
const RESERVED := [KEY_ESCAPE, KEY_P, KEY_ENTER, KEY_KP_ENTER]
const SAVE_PATH := "user://controls.cfg"
const KEY_SYMBOLS := {KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/",
	KEY_BACKSLASH: "\\", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_MINUS: "-", KEY_EQUAL: "=",
	KEY_QUOTELEFT: "`", KEY_SPACE: "SPACE", KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_META: "CMD",
	KEY_TAB: "TAB", KEY_BACKSPACE: "BACKSPACE", KEY_CAPSLOCK: "CAPS LOCK"}

# Pause (move lists, RESUME / QUIT TO MENU): Select opens and closes it,
# Start opens it (on the menu Start picks the highlighted item instead).
# Select + Start together quits the game (see Game._process), like the
# RetroPie hotkey does for emulators.
const PAUSE_BUTTONS := [JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_GUIDE]
const RESUME_BUTTONS := [JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]
# Per-player menu actions: "start", plus "ok" (pick) and "back". On a
# gamepad, ok/back are the console's usual buttons (Pads.menu_buttons); on
# the keyboard, the player's Punch and Kick keys.
const MENU_ACTIONS := ["start", "ok", "back"]
const ANYONE := -2   # for the menu helpers: any of the PADS controllers
const DPAD := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN}
const PAD_AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
}
const BITS := {"left": Inp.LEFT, "right": Inp.RIGHT, "up": Inp.UP, "down": Inp.DOWN,
	"p": Inp.P, "k": Inp.K, "h": Inp.H, "s": Inp.S}
static var _ready := false
static var pi := OS.has_feature("pi") or OS.has_environment("GF_PI")
const PADS := 4   # gamepads that can drive a side (a tournament seats 3 and 4)
# The kind of controller (a Pads.TYPES key) each gamepad is, by device.
static var pad_types: Array = ["arcade" if pi else "xbox", "arcade" if pi else "xbox", "xbox", "xbox"]
# Which gamepad drives each side: [0, 1] except in a tournament fight.
static var seats: Array = [0, 1]
# Kinds picked on the CONTROLS screen, by controller GUID.
static var pad_choice := {}
# Buttons changed on the CONTROLS screen, by controller GUID: action -> ids,
# replacing the kind's starting buttons (Pads.TYPES[kind].binds).
static var pad_binds := {}
# Each player's keyboard keys, action -> physical keycode.
static var keys: Array = [PRESETS[0][1].duplicate(), PRESETS[0][2].duplicate()]
static var save_path := SAVE_PATH


static func setup() -> void:
	if _ready:
		return
	_ready = true
	load_keys()
	# Players 3 and 4 (gamepads 3 and 4) only have menus: in a fight, seat()
	# puts their gamepads on a side.
	for i in PADS:
		for name in ACTIONS + MENU_ACTIONS:
			InputMap.add_action("p%d_%s" % [i + 1, name], 0.5)
	for device in PADS:
		refresh_pad(device)
	_apply_keys()
	for action in ["pause", "resume"]:
		InputMap.add_action(action)
		for code in [KEY_ESCAPE, KEY_P]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event(action, ev)
		for device in PADS:
			for button in (PAUSE_BUTTONS if action == "pause" else RESUME_BUTTONS):
				var sb := InputEventJoypadButton.new()
				sb.device = device
				sb.button_index = button
				InputMap.action_add_event(action, sb)
	# Enter picks in every menu, whatever keys the players have chosen.
	InputMap.add_action("menu_ok")
	for code in [KEY_ENTER, KEY_KP_ENTER]:
		var ok := InputEventKey.new()
		ok.physical_keycode = code
		InputMap.action_add_event("menu_ok", ok)


# What a controller's saved settings are filed under: its GUID, which names
# the make and model. Browsers give nearly every controller the same one
# ("standard"), so there it's the name the browser reports instead, which
# includes the vendor and product numbers (hashed to keep it a plain key).
static func pad_key(device: int) -> String:
	if OS.has_feature("web"):
		return "web-" + Input.get_joy_name(device).md5_text().substr(0, 16)
	return Input.get_joy_guid(device)


# Works out which kind of controller gamepad `device` is and binds its
# buttons. Called at start and whenever a controller connects.
static func refresh_pad(device: int) -> void:
	if device >= PADS:
		return
	if device in Input.get_connected_joypads():
		var guid := pad_key(device)
		pad_types[device] = pad_choice.get(guid, Pads.detect(Input.get_joy_name(device), Input.is_joy_known(device), pi))
	for side in 2:
		if seats[side] == device:
			_apply_pad(side)
	if device >= 2:
		_bind_pad(device, device)


# Puts gamepads on the sides: `devices` [left, right]. A gamepad that isn't
# plugged in gives way to the side's usual one, so nobody is left without
# a controller. seat([0, 1]) puts things back.
static func seat(devices: Array) -> void:
	var want := seating(devices)
	if want == seats:
		return
	seats = want
	if _ready:
		_apply_pad(0)
		_apply_pad(1)


# What seat(devices) would give: each side's gamepad, falling back to the
# side's usual one when the asked-for one isn't plugged in.
static func seating(devices: Array) -> Array:
	var pads := Input.get_connected_joypads()
	var want: Array = []
	for side in 2:
		var dev: int = devices[side]
		want.append(dev if dev >= 0 and dev < PADS and (dev in pads or dev == side) else side)
	if want[0] == want[1]:
		want = [0, 1]
	return want


# The gamepad driving `side` (its device number).
static func pad_of(side: int) -> int:
	return seats[side]


# The CONTROLS screen: this controller is `type`. Remembered for it. Its
# buttons go back to that kind's starting layout (the letters differ).
static func set_pad_type(device: int, type: String) -> void:
	var guid := pad_key(device)
	pad_choice[guid] = type
	pad_binds.erase(guid)
	save_keys()
	refresh_pad(device)


# What player `device`'s gamepad buttons do: action -> input ids.
static func binds_for(device: int) -> Dictionary:
	if device in Input.get_connected_joypads():
		var guid := pad_key(device)
		if pad_binds.has(guid):
			return pad_binds[guid]
	return Pads.TYPES[pad_types[device]]["binds"]


# The CONTROLS screen: button `id` on this controller now does `action`
# ("" = nothing).
static func set_pad_button(device: int, id: int, action: String) -> void:
	pad_binds[pad_key(device)] = Pads.reassign(binds_for(device), id, action)
	save_keys()
	refresh_pad(device)


static func reset_pad_buttons(device: int) -> void:
	pad_binds.erase(pad_key(device))
	save_keys()
	refresh_pad(device)


static func pad_changed(device: int) -> bool:
	return device in Input.get_connected_joypads() and pad_binds.has(pad_key(device))


# Binds side `side`'s actions to the buttons of the gamepad seated there.
static func _apply_pad(side: int) -> void:
	_bind_pad(side, seats[side])


static func _bind_pad(side: int, device: int) -> void:
	var binds := binds_for(device)
	var menu := Pads.menu_buttons(pad_types[device], binds)
	for name in ACTIONS + MENU_ACTIONS:
		var action := "p%d_%s" % [side + 1, name]
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				InputMap.action_erase_event(action, ev)
		var ids: Array = binds.get(name, [])
		if name == "start":
			ids = [JOY_BUTTON_START]
		elif name == "ok" or name == "back":
			ids = menu[0 if name == "ok" else 1]
		elif PAD_AXES.has(name):
			ids = [DPAD[name]]
			var jm := InputEventJoypadMotion.new()
			jm.device = device
			jm.axis = PAD_AXES[name][0]
			jm.axis_value = PAD_AXES[name][1]
			InputMap.action_add_event(action, jm)
		for id: int in ids:
			if id == Pads.LT or id == Pads.RT:
				var tm := InputEventJoypadMotion.new()
				tm.device = device
				tm.axis = JOY_AXIS_TRIGGER_LEFT if id == Pads.LT else JOY_AXIS_TRIGGER_RIGHT
				tm.axis_value = 1.0
				InputMap.action_add_event(action, tm)
			else:
				var jb := InputEventJoypadButton.new()
				jb.device = device
				jb.button_index = id as JoyButton
				InputMap.action_add_event(action, jb)


# Puts the players' keyboard keys into the input map, replacing the old ones
# (gamepad buttons stay as they are).
static func _apply_keys() -> void:
	for i in 2:
		for name in ACTIONS + ["ok", "back"]:
			var action := "p%d_%s" % [i + 1, name]
			for ev in InputMap.action_get_events(action):
				if ev is InputEventKey:
					InputMap.action_erase_event(action, ev)
			var key := InputEventKey.new()
			key.physical_keycode = keys[i][{"ok": "p", "back": "k"}.get(name, name)]
			InputMap.action_add_event(action, key)


# Sets `player`'s `name` action to `code`. A key another action already uses
# swaps over to this action's old key, so no key ever does two things.
# Returns what happened, for the CONTROLS screen to show.
static func bind(player: int, name: String, code: int) -> String:
	if code in RESERVED:
		return "ESC, P AND ENTER ARE KEPT FOR THE MENUS"
	var old: int = keys[player][name]
	if code == old:
		return ""
	var note := ""
	for i in 2:
		for other in ACTIONS:
			if keys[i][other] == code:
				keys[i][other] = old
				note = "SWAPPED: P%d %s IS NOW %s" % [i + 1, ACTION_NAMES[other], key_name(old)]
	keys[player][name] = code
	_changed()
	return note


static func use_preset(idx: int) -> void:
	keys = [PRESETS[idx][1].duplicate(), PRESETS[idx][2].duplicate()]
	_changed()


# Which preset the current keys match, or -1 for a custom layout.
static func preset_index() -> int:
	for idx in PRESETS.size():
		if keys[0] == PRESETS[idx][1] and keys[1] == PRESETS[idx][2]:
			return idx
	return -1


static func _changed() -> void:
	if _ready:
		_apply_keys()
	save_keys()


static func save_keys() -> void:
	var cfg := ConfigFile.new()
	for i in 2:
		for name in ACTIONS:
			cfg.set_value("keys", "p%d_%s" % [i + 1, name], keys[i][name])
	for guid in pad_choice:
		cfg.set_value("pads", guid, pad_choice[guid])
	for guid in pad_binds:
		cfg.set_value("pad_buttons", guid, pad_binds[guid])
	cfg.save(save_path)


# Reads saved keys. Anything missing, reserved or used twice falls back to
# the classic layout.
static func load_keys() -> void:
	keys = [PRESETS[0][1].duplicate(), PRESETS[0][2].duplicate()]
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	pad_choice = {}
	if cfg.has_section("pads"):
		for guid in cfg.get_section_keys("pads"):
			var type: String = str(cfg.get_value("pads", guid, ""))
			if Pads.TYPES.has(type):
				pad_choice[guid] = type
	pad_binds = {}
	if cfg.has_section("pad_buttons"):
		for guid in cfg.get_section_keys("pad_buttons"):
			var b: Variant = cfg.get_value("pad_buttons", guid, {})
			if b is Dictionary:
				var clean := {}
				for a in ["p", "k", "h", "s"]:
					clean[a] = []
					for id: Variant in (b as Dictionary).get(a, []):
						if (id is int) and not (id in Pads.FIXED):
							clean[a].append(id)
				pad_binds[guid] = clean
	var loaded: Array = [{}, {}]
	var seen := {}
	for i in 2:
		for name in ACTIONS:
			var code: int = int(cfg.get_value("keys", "p%d_%s" % [i + 1, name], 0))
			if code == 0 or code in RESERVED or seen.has(code):
				return
			seen[code] = true
			loaded[i][name] = code
	keys = loaded


static func key_name(code: int) -> String:
	if KEY_SYMBOLS.has(code):
		return KEY_SYMBOLS[code]
	var s := OS.get_keycode_string(code).to_upper()
	return s.replace("KP ", "NUM ")


# "W A S D", "ARROWS", or the four keys in up, left, down, right order.
static func move_label(player: int) -> String:
	var k: Dictionary = keys[player]
	var four := [k["up"], k["left"], k["down"], k["right"]]
	if four == [KEY_W, KEY_A, KEY_S, KEY_D]:
		return "W A S D"
	if four == [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]:
		return "ARROWS"
	return " ".join(four.map(key_name))


static func attack_label(player: int, name: String) -> String:
	return key_name(keys[player][name])


# Select + Start held together on any pad.
static func quit_combo() -> bool:
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device, JOY_BUTTON_BACK) and Input.is_joy_button_pressed(device, JOY_BUTTON_START):
			return true
	return false


# The player's held inputs this frame as an Inp bitmask.
static func read(player: int) -> int:
	var bits := 0
	for name in BITS:
		if Input.is_action_pressed("p%d_%s" % [player + 1, name]):
			bits |= BITS[name]
	return bits


static func just(player: int, name: String) -> bool:
	return Input.is_action_just_pressed("p%d_%s" % [player + 1, name])


# Menu helpers: either player can drive menus unless a player is given
# (or ANYONE, in a tournament).
static func _who(player: int) -> Array:
	return range(PADS) if player == ANYONE else ([player] if player >= 0 else [0, 1])


static func menu_dir(player: int = -1) -> Vector2i:
	var d := Vector2i.ZERO
	for i: int in _who(player):
		d.x += int(just(i, "right")) - int(just(i, "left"))
		d.y += int(just(i, "down")) - int(just(i, "up"))
	return Vector2i(clampi(d.x, -1, 1), clampi(d.y, -1, 1))


static func confirm(player: int = -1) -> bool:
	if player <= 0 and Touch.picked():
		return true
	for i: int in _who(player):
		if just(i, "ok") or just(i, "start"):
			return true
	# Enter counts for player 1 (or "anyone"), as it did when it was P1's Start.
	return player <= 0 and Input.is_action_just_pressed("menu_ok")


static func back(player: int = -1) -> bool:
	for i: int in _who(player):
		if just(i, "back"):
			return true
	return false


# What to call the pick and back buttons in on-screen hints: a plugged-in
# gamepad's own button ("A", "CROSS"), otherwise the keyboard's Punch / Kick.
static func ok_label() -> String:
	return "OK" if Touch.active else _menu_label(0, "PUNCH")


static func back_label() -> String:
	return "BACK" if Touch.active else _menu_label(1, "KICK")


# The pick button on `player`'s own controller, or their key without one
# ("" when they have neither).
static func ok_name(player: int) -> String:
	if player == 0 and Touch.active:
		return "OK"
	if player in Input.get_connected_joypads():
		var ids: Array = Pads.menu_buttons(pad_types[player], binds_for(player))[0]
		return "PUNCH" if pad_types[player] == "arcade" or ids.is_empty() else Pads.label(pad_types[player], ids[0])
	return key_name(keys[player]["p"]) if player < 2 else ""


# What `player` is holding: "CONTROLLER 3", "KEYBOARD", ...
static func device_name(player: int) -> String:
	if player == 0 and Touch.active:
		return "TOUCH"
	if player in Input.get_connected_joypads():
		return "CONTROLLER %d" % (player + 1)
	return "KEYBOARD" if player < 2 else "NO CONTROLLER"


static func _menu_label(which: int, keyboard: String) -> String:
	for device in 2:
		if device in Input.get_connected_joypads() and pad_types[device] != "arcade":
			var ids: Array = Pads.menu_buttons(pad_types[device], binds_for(device))[which]
			if not ids.is_empty():
				return Pads.label(pad_types[device], ids[0])
	return keyboard
