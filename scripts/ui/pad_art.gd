class_name PadArt
extends RefCounted

# Draws a controller from Pads.TYPES in the game's comic style: ink
# outlines, a drop shadow, and each button filled with the colour of the
# action it does (Pads.ACTION_COL). With a `device`, buttons being pressed
# light up and the sticks lean the way they're pushed.

const SHADOW := Color(0, 0, 0, 0.35)
const GLOW := Color("fff1a8")


# `binds`: which inputs do what (action -> ids); `picked`: an input to ring
# in gold (the one being changed on the CONTROLS screen), or -1.
static func draw(ci: CanvasItem, type: String, at: Vector2, s: float, device: int = -1,
		binds: Dictionary = {}, picked: int = -1) -> void:
	var t: Dictionary = Pads.TYPES[type]
	if binds.is_empty():
		binds = t["binds"]
	ci.draw_set_transform(at, 0.0, Vector2(s, s))
	# Triggers and shoulder buttons sit behind the body.
	for part in t["parts"]:
		if part[1] in ["trigger", "bumper"]:
			_part(ci, type, part, device, binds, picked)
	_body(ci, t["body"], t["col"])
	for part in t["parts"]:
		if not (part[1] in ["trigger", "bumper"]):
			_part(ci, type, part, device, binds, picked)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# --- body shapes -----------------------------------------------------------

static func _body(ci: CanvasItem, kind: String, col: Color) -> void:
	var circles := []  # [centre, radius]
	var rects := []
	match kind:
		"pad":
			circles = [[Vector2(-200, 45), 108.0], [Vector2(200, 45), 108.0], [Vector2(-168, -68), 78.0], [Vector2(168, -68), 78.0]]
			rects = [Rect2(-175, -140, 350, 175)]
		"gc":
			circles = [[Vector2(-188, 52), 100.0], [Vector2(188, 52), 100.0], [Vector2(-165, -52), 82.0], [Vector2(165, -52), 82.0]]
			rects = [Rect2(-170, -128, 340, 150)]
		"snes":
			circles = [[Vector2(-165, 0), 122.0], [Vector2(165, 0), 122.0]]
			rects = [Rect2(-165, -122, 330, 244)]
		"arcade":
			rects = [Rect2(-290, -160, 580, 300)]
	for pass_i in 3:
		var grow: float = [5.0, 5.0, 0.0][pass_i]
		var off: Vector2 = [Vector2(7, 9), Vector2.ZERO, Vector2.ZERO][pass_i]
		var c: Color = [SHADOW, UI.INK, col][pass_i]
		for cr in circles:
			ci.draw_circle(cr[0] + off, cr[1] + grow, c)
		for r: Rect2 in rects:
			ci.draw_rect(Rect2(r.position + off - Vector2(grow, grow), r.size + Vector2(grow, grow) * 2.0), c)
	if kind == "arcade":
		# A bevelled top edge, so it reads as a panel rather than a box.
		ci.draw_rect(Rect2(-290, -160, 580, 14), col.lightened(0.15))


# --- parts -----------------------------------------------------------------

static func _part(ci: CanvasItem, _type: String, part: Array, device: int, binds: Dictionary, picked: int) -> void:
	var id: int = part[0]
	var kind: String = part[1]
	var p: Vector2 = part[2]
	var label: String = part[4]
	var base: Color = part[5]
	var act := Pads.action_in(binds, id) if id >= 0 else ""
	var fill: Color = Pads.ACTION_COL[act] if act != "" else base
	var lit := device >= 0 and id >= 0 and _pressed(device, id)
	if id >= 0 and id == picked:
		_ring(ci, kind, part)
	match kind:
		"btn", "ps", "home":
			var r: float = part[3]
			if lit:
				ci.draw_circle(p, r + 9.0, GLOW)
			ci.draw_circle(p + Vector2(2, 3), r + 3.0, SHADOW)
			ci.draw_circle(p, r + 3.0, UI.INK)
			ci.draw_circle(p, r, fill.lightened(0.35) if lit else fill)
			if kind == "ps":
				_ps_symbol(ci, p, r * 0.5, label)
			elif kind == "home":
				ci.draw_arc(p, r * 0.55, 0.0, TAU, 20, Color(1, 1, 1, 0.8), 2.0)
				_label(ci, p + Vector2(0, r + 18), label, 14)
			elif label != "":
				_label(ci, p + Vector2(0, r * 0.42), label, int(r * 1.15))
		"pill":
			var sz: Vector2 = part[3]
			var r2 := Rect2(p - sz * 0.5, sz)
			if lit:
				ci.draw_rect(r2.grow(7.0), GLOW)
			ci.draw_rect(r2.grow(3.0), UI.INK)
			ci.draw_rect(r2, fill.lightened(0.35) if lit else fill)
			_label(ci, p + Vector2(0, sz.y * 0.5 + 18), label, 14 if label.length() > 1 else 22)
		"bumper", "trigger":
			var sz2: Vector2 = part[3]
			var r3 := Rect2(p - sz2 * 0.5, sz2)
			if lit:
				ci.draw_rect(r3.grow(7.0), GLOW)
			ci.draw_rect(r3.grow(4.0), UI.INK)
			ci.draw_rect(r3, fill.lightened(0.35) if lit else fill)
			_label(ci, p + Vector2(0, 7), label, 18)
		"stick":
			var r4: float = part[3]
			var axes := [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] if label == "L" else [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]
			var lean := Vector2.ZERO
			if device >= 0:
				lean = Vector2(Input.get_joy_axis(device, axes[0]), Input.get_joy_axis(device, axes[1])) * r4 * 0.45
			ci.draw_circle(p, r4 + 4.0, UI.INK)
			ci.draw_circle(p, r4, base.darkened(0.45))
			if lit or lean.length() > r4 * 0.25:
				ci.draw_circle(p + lean, r4 * 0.8, GLOW)
			ci.draw_circle(p + lean, r4 * 0.72, UI.INK)
			ci.draw_circle(p + lean, r4 * 0.66, base.lightened(0.25) if lit else base)
		"dpad":
			var arm: float = part[3]
			var w := arm * 0.78
			var dirs := [[JOY_BUTTON_DPAD_UP, Vector2(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2(0, 1)],
				[JOY_BUTTON_DPAD_LEFT, Vector2(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2(1, 0)]]
			ci.draw_rect(Rect2(p - Vector2(w * 0.5 + 4, arm + 4), Vector2(w + 8, arm * 2 + 8)), UI.INK)
			ci.draw_rect(Rect2(p - Vector2(arm + 4, w * 0.5 + 4), Vector2(arm * 2 + 8, w + 8)), UI.INK)
			ci.draw_rect(Rect2(p - Vector2(w * 0.5, arm), Vector2(w, arm * 2)), base)
			ci.draw_rect(Rect2(p - Vector2(arm, w * 0.5), Vector2(arm * 2, w)), base)
			for d in dirs:
				if device >= 0 and Input.is_joy_button_pressed(device, d[0]):
					var c: Vector2 = p + d[1] * arm * 0.55
					ci.draw_rect(Rect2(c - Vector2(w, w) * 0.42, Vector2(w, w) * 0.84), GLOW)
		"ball":
			var r5: float = part[3]
			var lean2 := Vector2.ZERO
			if device >= 0:
				lean2 = Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
				for d2 in [[JOY_BUTTON_DPAD_UP, Vector2(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2(0, 1)],
						[JOY_BUTTON_DPAD_LEFT, Vector2(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2(1, 0)]]:
					if Input.is_joy_button_pressed(device, d2[0]):
						lean2 += d2[1]
			var top: Vector2 = p + lean2.limit_length(1.0) * r5 * 0.6
			ci.draw_circle(p, r5 * 0.9, UI.INK)
			ci.draw_line(p, top, UI.INK, 12.0)
			ci.draw_line(p, top, Color("9aa0ad"), 6.0)
			ci.draw_circle(top, r5 + 4.0, UI.INK)
			ci.draw_circle(top, r5, base)
			ci.draw_circle(top + Vector2(-r5 * 0.3, -r5 * 0.3), r5 * 0.28, Color(1, 1, 1, 0.45))
		"deco":
			var sz3: Vector2 = part[3]
			ci.draw_rect(Rect2(p - sz3 * 0.5, sz3).grow(3.0), UI.INK)
			ci.draw_rect(Rect2(p - sz3 * 0.5, sz3), base)


# A thick gold outline around the input being changed.
static func _ring(ci: CanvasItem, kind: String, part: Array) -> void:
	var p: Vector2 = part[2]
	if kind in ["btn", "ps", "home"]:
		ci.draw_arc(p, float(part[3]) + 13.0, 0.0, TAU, 32, UI.GOLD, 6.0)
	else:
		var sz: Vector2 = part[3]
		ci.draw_rect(Rect2(p - sz * 0.5, sz).grow(11.0), UI.GOLD, false, 6.0)


static func _pressed(device: int, id: int) -> bool:
	if id == Pads.LT:
		return Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if id == Pads.RT:
		return Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	return Input.is_joy_button_pressed(device, id)


static func _label(ci: CanvasItem, p: Vector2, s: String, size: int) -> void:
	UI.text(ci, Vector2(p.x - 100, p.y), s, size, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 200, maxi(2, size / 6))


# PlayStation's symbols, drawn rather than typed (the game's font doesn't
# have them).
static func _ps_symbol(ci: CanvasItem, p: Vector2, r: float, which: String) -> void:
	var c := Color(1, 1, 1, 0.95)
	match which:
		"triangle":
			var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.95, r * 0.7), p + Vector2(-r * 0.95, r * 0.7), p + Vector2(0, -r)])
			ci.draw_polyline(pts, c, 3.0)
		"square":
			ci.draw_rect(Rect2(p - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), c, false, 3.0)
		"circle":
			ci.draw_arc(p, r * 0.85, 0.0, TAU, 24, c, 3.0)
		"cross":
			ci.draw_line(p + Vector2(-r, -r) * 0.8, p + Vector2(r, r) * 0.8, c, 3.0)
			ci.draw_line(p + Vector2(r, -r) * 0.8, p + Vector2(-r, r) * 0.8, c, 3.0)
