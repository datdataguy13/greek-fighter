class_name Pads
extends RefCounted

# The kinds of controller the game knows: what each one's buttons do at
# first (`binds`) and how to draw it on the CONTROLS screen (`parts`).
#
# Godot reports a controller it knows by button *position*, the same for
# every make: JOY_BUTTON_A is the bottom face button, B the right one, X the
# left one, Y the top one; LB/RB are the shoulder buttons and LT/RT the
# triggers. So most kinds share one set of starting buttons and differ only
# in the drawing and the letters printed on the buttons.

# The triggers are axes, not buttons; these stand for them next to the
# JoyButton numbers.
const LT := 100
const RT := 101

const ORDER := ["xbox", "playstation", "switch", "gamecube", "snes", "arcade", "generic"]

# Punch on the left face button, Kick bottom, Heavy right, Special top (and
# the right shoulder): the layout fighting games use on a modern pad.
const STANDARD := {"p": [JOY_BUTTON_X], "k": [JOY_BUTTON_A], "h": [JOY_BUTTON_B],
	"s": [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]}

const ACTION_COL := {"p": Color("e23b2e"), "k": Color("3b7be2"), "h": Color("ff8a1e"), "s": Color("a25be0")}

# A part of a drawing: [input id, kind, position, size, label, colour].
# Kinds: "btn" (round button, size = radius), "ps" (PlayStation symbol
# button; label names the symbol), "bumper" / "trigger" (shoulder bars),
# "pill" (small Select/Start style button, label printed under it), "home",
# "stick" (id = its click; size = radius; label "L" or "R" says which
# stick's axes move it), "dpad" (size = arm length), "ball" (arcade stick),
# "deco" (just a shape, like the PlayStation touchpad).
# Positions are in a box about 600 x 370 centred on (0, 0).
const _XBOX_FACE := [
	[JOY_BUTTON_Y, "btn", Vector2(180, -95), 21.0, "Y", Color("e8b923")],
	[JOY_BUTTON_X, "btn", Vector2(135, -52), 21.0, "X", Color("2c6fd6")],
	[JOY_BUTTON_B, "btn", Vector2(225, -52), 21.0, "B", Color("d9342b")],
	[JOY_BUTTON_A, "btn", Vector2(180, -9), 21.0, "A", Color("3aa64a")],
]

const TYPES := {
	"xbox": {
		"name": "XBOX", "body": "pad", "col": Color("dfe3e8"), "binds": STANDARD,
		"parts": _XBOX_FACE + [
			[LT, "trigger", Vector2(-185, -196), Vector2(80, 24), "LT", Color("4a4f58")],
			[RT, "trigger", Vector2(185, -196), Vector2(80, 24), "RT", Color("4a4f58")],
			[JOY_BUTTON_LEFT_SHOULDER, "bumper", Vector2(-185, -164), Vector2(120, 22), "LB", Color("4a4f58")],
			[JOY_BUTTON_RIGHT_SHOULDER, "bumper", Vector2(185, -164), Vector2(120, 22), "RB", Color("4a4f58")],
			[JOY_BUTTON_LEFT_STICK, "stick", Vector2(-180, -50), 36.0, "L", Color("33373e")],
			[-1, "dpad", Vector2(-95, 48), 30.0, "", Color("33373e")],
			[JOY_BUTTON_RIGHT_STICK, "stick", Vector2(95, 48), 32.0, "R", Color("33373e")],
			[JOY_BUTTON_BACK, "pill", Vector2(-48, -58), Vector2(30, 16), "VIEW", Color("33373e")],
			[JOY_BUTTON_START, "pill", Vector2(48, -58), Vector2(30, 16), "MENU", Color("33373e")],
			[JOY_BUTTON_GUIDE, "home", Vector2(0, -108), 18.0, "XBOX", Color("3aa64a")],
		]},
	"playstation": {
		"name": "PLAYSTATION", "body": "pad", "col": Color("eceef3"), "binds": STANDARD,
		"parts": [
			[-1, "deco", Vector2(0, -95), Vector2(170, 80), "", Color("2a2d36")],
			[LT, "trigger", Vector2(-185, -196), Vector2(80, 24), "L2", Color("2a2d36")],
			[RT, "trigger", Vector2(185, -196), Vector2(80, 24), "R2", Color("2a2d36")],
			[JOY_BUTTON_LEFT_SHOULDER, "bumper", Vector2(-185, -164), Vector2(120, 22), "L1", Color("2a2d36")],
			[JOY_BUTTON_RIGHT_SHOULDER, "bumper", Vector2(185, -164), Vector2(120, 22), "R1", Color("2a2d36")],
			[-1, "dpad", Vector2(-180, -50), 30.0, "", Color("2a2d36")],
			[JOY_BUTTON_LEFT_STICK, "stick", Vector2(-90, 50), 32.0, "L", Color("2a2d36")],
			[JOY_BUTTON_RIGHT_STICK, "stick", Vector2(90, 50), 32.0, "R", Color("2a2d36")],
			[JOY_BUTTON_Y, "ps", Vector2(180, -95), 21.0, "triangle", Color("2a2d36")],
			[JOY_BUTTON_X, "ps", Vector2(135, -52), 21.0, "square", Color("2a2d36")],
			[JOY_BUTTON_B, "ps", Vector2(225, -52), 21.0, "circle", Color("2a2d36")],
			[JOY_BUTTON_A, "ps", Vector2(180, -9), 21.0, "cross", Color("2a2d36")],
			[JOY_BUTTON_BACK, "pill", Vector2(-112, -112), Vector2(14, 24), "CREATE", Color("2a2d36")],
			[JOY_BUTTON_START, "pill", Vector2(112, -112), Vector2(14, 24), "OPTIONS", Color("2a2d36")],
			[JOY_BUTTON_GUIDE, "home", Vector2(0, 20), 14.0, "PS", Color("2a2d36")],
		]},
	"switch": {
		"name": "SWITCH", "body": "pad", "col": Color("3a3d45"), "binds": STANDARD,
		"parts": [
			[LT, "trigger", Vector2(-185, -196), Vector2(80, 24), "ZL", Color("23252b")],
			[RT, "trigger", Vector2(185, -196), Vector2(80, 24), "ZR", Color("23252b")],
			[JOY_BUTTON_LEFT_SHOULDER, "bumper", Vector2(-185, -164), Vector2(120, 22), "L", Color("23252b")],
			[JOY_BUTTON_RIGHT_SHOULDER, "bumper", Vector2(185, -164), Vector2(120, 22), "R", Color("23252b")],
			[JOY_BUTTON_LEFT_STICK, "stick", Vector2(-180, -50), 36.0, "L", Color("23252b")],
			[-1, "dpad", Vector2(-95, 48), 30.0, "", Color("23252b")],
			[JOY_BUTTON_RIGHT_STICK, "stick", Vector2(95, 48), 32.0, "R", Color("23252b")],
			# Nintendo prints the letters the other way round from Xbox.
			[JOY_BUTTON_Y, "btn", Vector2(180, -95), 21.0, "X", Color("23252b")],
			[JOY_BUTTON_X, "btn", Vector2(135, -52), 21.0, "Y", Color("23252b")],
			[JOY_BUTTON_B, "btn", Vector2(225, -52), 21.0, "A", Color("23252b")],
			[JOY_BUTTON_A, "btn", Vector2(180, -9), 21.0, "B", Color("23252b")],
			[JOY_BUTTON_BACK, "pill", Vector2(-60, -92), Vector2(16, 16), "-", Color("23252b")],
			[JOY_BUTTON_START, "pill", Vector2(60, -92), Vector2(16, 16), "+", Color("23252b")],
			[JOY_BUTTON_GUIDE, "home", Vector2(42, -40), 13.0, "HOME", Color("23252b")],
		]},
	# GameCube-style pads with Switch extras (like the one this was made
	# with). Godot reports the big A as A, B as X and X as B.
	"gamecube": {
		"name": "GAMECUBE", "body": "gc", "col": Color("5b4aa8"),
		"binds": {"p": [JOY_BUTTON_A], "k": [JOY_BUTTON_X], "h": [JOY_BUTTON_B],
			"s": [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]},
		"parts": [
			[LT, "trigger", Vector2(-185, -178), Vector2(90, 24), "L", Color("c9c4dc")],
			[RT, "trigger", Vector2(185, -178), Vector2(90, 24), "R", Color("c9c4dc")],
			[JOY_BUTTON_LEFT_SHOULDER, "bumper", Vector2(-185, -146), Vector2(110, 20), "ZL", Color("3a2f74")],
			[JOY_BUTTON_RIGHT_SHOULDER, "bumper", Vector2(185, -146), Vector2(110, 20), "Z", Color("7a5be0")],
			[JOY_BUTTON_LEFT_STICK, "stick", Vector2(-180, -48), 38.0, "L", Color("c9c4dc")],
			[-1, "dpad", Vector2(-100, 58), 24.0, "", Color("c9c4dc")],
			[JOY_BUTTON_RIGHT_STICK, "stick", Vector2(100, 58), 26.0, "R", Color("f2c230")],
			[JOY_BUTTON_A, "btn", Vector2(180, -45), 33.0, "A", Color("2fa84f")],
			[JOY_BUTTON_X, "btn", Vector2(122, 2), 18.0, "B", Color("d9342b")],
			[JOY_BUTTON_B, "btn", Vector2(240, -66), 18.0, "X", Color("d8d6e2")],
			[JOY_BUTTON_Y, "btn", Vector2(168, -110), 18.0, "Y", Color("d8d6e2")],
			[JOY_BUTTON_BACK, "pill", Vector2(-48, -66), Vector2(16, 16), "-", Color("3a2f74")],
			[JOY_BUTTON_START, "pill", Vector2(48, -66), Vector2(16, 16), "+", Color("3a2f74")],
			[JOY_BUTTON_GUIDE, "home", Vector2(0, -110), 13.0, "HOME", Color("3a2f74")],
		]},
	# The cheap USB pads sold for Raspberry Pi kits: no sticks, two shoulder
	# buttons, Nintendo letters.
	"snes": {
		"name": "SNES-STYLE USB", "body": "snes", "col": Color("c9cad3"), "binds": STANDARD,
		"parts": [
			[JOY_BUTTON_LEFT_SHOULDER, "bumper", Vector2(-170, -138), Vector2(140, 22), "L", Color("8d8f9c")],
			[JOY_BUTTON_RIGHT_SHOULDER, "bumper", Vector2(170, -138), Vector2(140, 22), "R", Color("8d8f9c")],
			[-1, "dpad", Vector2(-165, 0), 36.0, "", Color("33363f")],
			[JOY_BUTTON_Y, "btn", Vector2(170, -55), 24.0, "X", Color("3f63c9")],
			[JOY_BUTTON_X, "btn", Vector2(115, 0), 24.0, "Y", Color("3aa64a")],
			[JOY_BUTTON_B, "btn", Vector2(225, 0), 24.0, "A", Color("d9342b")],
			[JOY_BUTTON_A, "btn", Vector2(170, 55), 24.0, "B", Color("e8b923")],
			[JOY_BUTTON_BACK, "pill", Vector2(-40, 30), Vector2(28, 12), "SELECT", Color("6d6f7c")],
			[JOY_BUTTON_START, "pill", Vector2(40, 30), Vector2(28, 12), "START", Color("6d6f7c")],
		]},
	# An 8-button arcade panel (two rows of four), as a "USB Gamepad"
	# encoder reports the buttons. The Raspberry Pi build was made with one.
	"arcade": {
		"name": "ARCADE STICK", "body": "arcade", "col": Color("2a2733"),
		"binds": {"p": [JOY_BUTTON_Y, JOY_BUTTON_A], "k": [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER],
			"h": [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER], "s": [LT, RT]},
		"rows": [["TOP ROW", [JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_X, LT]],
			["BOTTOM ROW", [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, RT]]],
		"parts": [
			[-1, "ball", Vector2(-200, 10), 34.0, "", Color("d9342b")],
			[JOY_BUTTON_Y, "btn", Vector2(-40, -40), 27.0, "", Color("55515f")],
			[JOY_BUTTON_A, "btn", Vector2(40, -55), 27.0, "", Color("55515f")],
			[JOY_BUTTON_X, "btn", Vector2(120, -55), 27.0, "", Color("55515f")],
			[LT, "btn", Vector2(200, -40), 27.0, "", Color("55515f")],
			[JOY_BUTTON_B, "btn", Vector2(-40, 40), 27.0, "", Color("55515f")],
			[JOY_BUTTON_LEFT_SHOULDER, "btn", Vector2(40, 25), 27.0, "", Color("55515f")],
			[JOY_BUTTON_RIGHT_SHOULDER, "btn", Vector2(120, 25), 27.0, "", Color("55515f")],
			[RT, "btn", Vector2(200, 40), 27.0, "", Color("55515f")],
			[JOY_BUTTON_BACK, "pill", Vector2(60, -125), Vector2(26, 12), "SELECT", Color("55515f")],
			[JOY_BUTTON_START, "pill", Vector2(150, -125), Vector2(26, 12), "START", Color("55515f")],
		]},
	# A controller Godot doesn't recognise: its buttons arrive as plain
	# numbers, so show the standard positions with numbers.
	"generic": {
		"name": "OTHER CONTROLLER", "body": "pad", "col": Color("a4a9b6"), "binds": STANDARD,
		"parts": [
			[LT, "trigger", Vector2(-185, -196), Vector2(80, 24), "LT", Color("4a4f58")],
			[RT, "trigger", Vector2(185, -196), Vector2(80, 24), "RT", Color("4a4f58")],
			[JOY_BUTTON_LEFT_SHOULDER, "bumper", Vector2(-185, -164), Vector2(120, 22), "LB", Color("4a4f58")],
			[JOY_BUTTON_RIGHT_SHOULDER, "bumper", Vector2(185, -164), Vector2(120, 22), "RB", Color("4a4f58")],
			[JOY_BUTTON_LEFT_STICK, "stick", Vector2(-180, -50), 36.0, "L", Color("4a4f58")],
			[-1, "dpad", Vector2(-95, 48), 30.0, "", Color("4a4f58")],
			[JOY_BUTTON_RIGHT_STICK, "stick", Vector2(95, 48), 32.0, "R", Color("4a4f58")],
			[JOY_BUTTON_Y, "btn", Vector2(180, -95), 21.0, "4", Color("4a4f58")],
			[JOY_BUTTON_X, "btn", Vector2(135, -52), 21.0, "3", Color("4a4f58")],
			[JOY_BUTTON_B, "btn", Vector2(225, -52), 21.0, "2", Color("4a4f58")],
			[JOY_BUTTON_A, "btn", Vector2(180, -9), 21.0, "1", Color("4a4f58")],
			[JOY_BUTTON_BACK, "pill", Vector2(-48, -58), Vector2(30, 14), "SELECT", Color("4a4f58")],
			[JOY_BUTTON_START, "pill", Vector2(48, -58), Vector2(30, 14), "START", Color("4a4f58")],
		]},
}

const _PS_NAMES := {"triangle": "TRIANGLE", "square": "SQUARE", "circle": "CIRCLE", "cross": "CROSS"}


# Which kind a controller is, from the name it reports. `known`: Godot
# recognises it; `pi`: the Raspberry Pi build, where a "USB Gamepad" is the
# arcade encoder it was made with.
static func detect(name: String, known: bool, pi: bool) -> String:
	var n := name.to_lower()
	if "saffun" in n or "gamecube" in n or "game cube" in n:
		return "gamecube"
	if "xbox" in n or "x-box" in n or "xinput" in n:
		return "xbox"
	for word in ["playstation", "dualsense", "dualshock", "ps3", "ps4", "ps5", "sony", "wireless controller"]:
		if word in n:
			return "playstation"
	for word in ["nintendo", "switch", "pro controller", "joy-con"]:
		if word in n:
			return "switch"
	if "snes" in n or "super famicom" in n:
		return "snes"
	if "usb gamepad" in n and pi:
		return "arcade"
	return "xbox" if known else "generic"


# What one input is called on this kind of controller: "A", "CIRCLE", "ZR".
static func label(type: String, id: int) -> String:
	for part in TYPES[type]["parts"]:
		if part[0] == id:
			return _PS_NAMES.get(part[4], part[4])
	return "?"


# The buttons that pick and go back in menus: [pick ids, back ids], whatever
# the fight buttons are. A diamond of four picks with the bottom button and
# goes back with the right one (on Nintendo letters that's B picks, A goes
# back); the GameCube picks with its big A. An arcade panel has no diamond,
# so its fight buttons do it (Punch, Heavy or Special picks; Kick goes back).
static func menu_buttons(type: String, binds: Dictionary) -> Array:
	match type:
		"gamecube":
			return [[JOY_BUTTON_A], [JOY_BUTTON_X]]
		"arcade":
			var pick: Array = binds.get("p", []) + binds.get("h", []) + binds.get("s", [])
			return [pick, (binds.get("k", []) as Array).duplicate()]
	return [[JOY_BUTTON_A], [JOY_BUTTON_B]]


const ACTION_NAMES := {"p": "PUNCH", "k": "KICK", "h": "HEAVY", "s": "SPECIAL", "": "NOTHING"}
# What a button can be set to on the CONTROLS screen, in order.
const CHOICES := ["p", "k", "h", "s", ""]
# Never changeable: they pause, resume and quit.
const FIXED := [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]


# One or two lines for the pause screen's move list saying which buttons
# attack, with `binds` (action -> input ids) on this kind of controller.
static func summary(type: String, binds: Dictionary) -> Array:
	if TYPES[type].has("rows"):
		# Arcade buttons have no letters: say it by rows.
		var lines := []
		for r in TYPES[type]["rows"]:
			lines.append(r[0] + ":  " + "   ".join(r[1].map(func(id: int) -> String:
				return ACTION_NAMES[action_in(binds, id)] if action_in(binds, id) != "" else "-")))
		return lines
	var words := []
	for a in ["p", "k", "h", "s"]:
		words.append("%s %s" % [ACTION_NAMES[a], buttons_text(type, binds, a)])
	return ["   ".join(words)]


# "Y / Z": the buttons that do action `a`, or "-" for none.
static func buttons_text(type: String, binds: Dictionary, a: String) -> String:
	var ids: Array = binds.get(a, [])
	if ids.is_empty():
		return "-"
	return " / ".join(ids.map(func(id: int) -> String: return label(type, id)))


# The action an input does with these binds ("p", "k", "h", "s"), or "".
static func action_in(binds: Dictionary, id: int) -> String:
	for a in binds:
		if id in binds[a]:
			return a
	return ""


# Inputs that can be given an action on this kind of controller: face,
# shoulder and trigger buttons (not Start/Select/Home, the D-pad or sticks).
static func assignable(type: String) -> Array:
	var ids := []
	for part in TYPES[type]["parts"]:
		if part[1] in ["btn", "ps", "bumper", "trigger"] and part[0] >= 0 and not (part[0] in FIXED):
			ids.append(part[0])
	return ids


# A copy of `binds` with input `id` doing `action` ("" = nothing) and no
# longer doing anything else. An action may have several buttons, or none.
static func reassign(binds: Dictionary, id: int, action: String) -> Dictionary:
	var out := {}
	for a in ["p", "k", "h", "s"]:
		out[a] = (binds.get(a, []) as Array).filter(func(x: int) -> bool: return x != id)
	if action != "":
		out[action].append(id)
	return out
