class_name Touch
extends CanvasLayer

# On-screen controls for phones and tablets: a thumb pad on the left, buttons
# on the right. They press player 1's actions (see Controls), so the rest of
# the game can't tell them from a keyboard. Menus can also be tapped directly
# (row, tap_in, pick, tapped).
#
# They appear at the first touch (at once on a phone) and go away when a key
# or a gamepad button is pressed. While they are up, the game no longer has
# to be 16:9: a wide phone gets room for the thumbs at both sides, and a phone
# held upright gets the controls below the picture.
#
# GF_TOUCH=1 turns them on with the mouse as the finger, for a computer.

const PUNCH := Color("4aa3ff")
const KICK := Color("52c46a")
const HEAVY := Color("e8483a")
const SPECIAL := Color("f5b52a")
const PLAIN := Color("9aa4c0")
const DEAD_ZONE := 0.24   # of the pad's radius
const SLOP := 1.25        # buttons answer a little outside their edge
const NO_TAP := Vector2(-99999, -99999)

# Is the player using a touchscreen right now?
static var active := OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile") \
	or OS.has_environment("GF_TOUCH")
# This tick's tap, in the game's own 1280 x 720 coordinates.
static var tap := NO_TAP
static var _pick := false

var game: Game
var painter := Node2D.new()
var offset_xy := Vector2.ZERO   # where the game's top left corner is on the screen
var view := Vector2(UI.W, UI.H)
var pt := 1.0                   # game units per point (a point is about 1/160 inch)
var stick := Vector2.ZERO
var stick_r := 100.0
var buttons: Array = []         # {"id", "at", "r", "text", "col", "acts"}
var fingers := {}               # finger index -> "stick" or a button's id ("" = nothing)
var stick_dir := Vector2i.ZERO
var latched := {}               # pressed since the last tick, even if already let go
var held := {}                  # actions this node is holding down
var next_tap := NO_TAP
var mode := ""
var was_active := false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100   # before the screens read their input
	painter.draw.connect(_paint)
	add_child(painter)
	if OS.has_environment("GF_TOUCH"):
		Input.emulate_touch_from_mouse = true
	get_viewport().size_changed.connect(_layout)
	_layout()


# --- for the screens ---------------------------------------------------------

# Which row of a list was tapped, or -1. `y` is the first row's text baseline.
static func row(y: float, gap: float, count: int, x0 := 0.0, x1 := UI.W) -> int:
	if tap == NO_TAP or tap.x < x0 or tap.x > x1:
		return -1
	var k := floori((tap.y - (y - 12.0)) / gap + 0.5)
	return k if k >= 0 and k < count else -1


static func tap_in(r: Rect2) -> bool:
	return tap != NO_TAP and r.has_point(tap)


static func tapped() -> bool:
	return tap != NO_TAP


# Counts as "select" for the rest of this tick (Controls.confirm).
static func pick() -> void:
	_pick = true


static func picked() -> bool:
	return _pick


# --- layout ------------------------------------------------------------------

func _layout() -> void:
	var win := get_window()
	var want := Window.CONTENT_SCALE_ASPECT_EXPAND if active else Window.CONTENT_SCALE_ASPECT_KEEP
	if win.content_scale_aspect != want:
		win.content_scale_aspect = want
	view = get_viewport().get_visible_rect().size
	offset_xy = Vector2.ZERO
	if active:
		var spare := view - Vector2(UI.W, UI.H)
		# Upright, the picture sits towards the top, clear of the thumbs.
		offset_xy = (Vector2(spare.x * 0.5, spare.y * (0.3 if spare.y > 60.0 else 0.5))).round()
	get_viewport().canvas_transform = Transform2D(0.0, offset_xy)
	for c in game.get_children():
		if c is CanvasLayer and c != self:
			c.offset = offset_xy
	var dpr := maxf(1.0, DisplayServer.screen_get_scale())
	pt = view.x / maxf(1.0, win.size.x / dpr)
	# Never so big that the two hands meet or the pad fills the height.
	pt = minf(pt, minf(view.x / 380.0, view.y / 300.0))
	_place()
	painter.queue_redraw()


func _upright() -> bool:
	return view.y > view.x


func _place() -> void:
	buttons = []
	# Smaller in menus, where it mostly stands in for tapping.
	stick_r = (62.0 if mode == "fight" else 44.0) * pt
	var edge := 14.0 * pt
	var base_y := view.y - edge
	if _upright():
		# Below the picture, where thumbs reach.
		base_y = minf(view.y - 40.0 * pt, offset_xy.y + UI.H + 300.0 * pt)
	stick = Vector2(edge + stick_r, base_y - stick_r - 8.0 * pt)
	if mode == "fight":
		var r := 30.0 * pt
		var d := 47.0 * pt
		var c := Vector2(view.x - edge - r - d, base_y - r - d)
		_button("p", c + Vector2(-d, 0), r, "PUNCH", PUNCH, ["p1_p", "p1_ok"])
		_button("k", c + Vector2(0, d), r, "KICK", KICK, ["p1_k", "p1_back"])
		_button("h", c + Vector2(d, 0), r, "HEAVY", HEAVY, ["p1_h"])
		_button("s", c + Vector2(0, -d), r, "SPECIAL", SPECIAL, ["p1_s"])
	elif mode.begins_with("menu"):
		var r := 34.0 * pt
		var small := 27.0 * pt
		var at := Vector2(view.x - edge - r, base_y - r)
		_button("ok", at, r, "OK", KICK, ["p1_ok"])
		at.y -= r + small + 12.0 * pt
		_button("back", at, small, "BACK", HEAVY, ["p1_back"])
		if mode == "menu+s":
			at.y -= small * 2.0 + 12.0 * pt
			_button("s", at, small, "SPECIAL", SPECIAL, ["p1_s"])
	if mode in ["fight", "watch"]:
		var r := 20.0 * pt
		var at := Vector2(view.x - edge - r, edge + r)
		if _upright():
			at = Vector2(view.x * 0.5, offset_xy.y + UI.H + 40.0 * pt)
		elif offset_xy.x < r * 2.0 + edge:
			at.y = offset_xy.y + 170.0 + r   # below the portrait and health bar
		_button("pause", at, r, "II", PLAIN, ["pause"])
	elif not game.screen is FightScreen and OS.has_feature("web_android") and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		var r := 20.0 * pt
		_button("full", Vector2(edge + r, edge + r), r, "FULL", PLAIN, [])


func _button(id: String, at: Vector2, r: float, text: String, col: Color, acts: Array) -> void:
	buttons.append({"id": id, "at": at, "r": r, "text": text, "col": col, "acts": acts})


# What the controls are for on the screen that's up.
func _mode() -> String:
	var s := game.screen
	if s is FightScreen:
		return s.touch_mode()
	if (s is SelectScreen and s._vs_cpu()) or (s is TournamentScreen and s.phase == "setup"):
		return "menu+s"
	return "menu"


# --- fingers -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.pressed:
		_set_active(false)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if not active:
				_set_active(true)
				return   # the first touch only brings the controls up
			_down(event.index, event.position)
		else:
			_up(event.index)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		_move(event.index, event.position)


func _set_active(on: bool) -> void:
	if active == on:
		return
	active = on
	fingers.clear()
	stick_dir = Vector2i.ZERO
	latched.clear()
	_layout()


func _down(finger: int, at: Vector2) -> void:
	var b := _button_at(at)
	if not b.is_empty():
		fingers[finger] = b["id"]
		_latch(b)
	elif mode != "watch" and at.distance_to(stick) < stick_r * 1.45:
		fingers[finger] = "stick"
		_steer(at)
	else:
		fingers[finger] = ""
		next_tap = at - offset_xy
	painter.queue_redraw()


func _move(finger: int, at: Vector2) -> void:
	if fingers[finger] == "stick":
		_steer(at)
	elif mode == "fight" and fingers[finger] != "":
		# A thumb can slide from one attack to the next.
		var b := _button_at(at)
		if not b.is_empty() and b["id"] != fingers[finger] and b["id"] != "pause":
			fingers[finger] = b["id"]
			_latch(b)
			painter.queue_redraw()


func _up(finger: int) -> void:
	if fingers.get(finger, "") == "stick":
		stick_dir = Vector2i.ZERO
	# Browsers only allow full screen as a finger lifts.
	if fingers.get(finger, "") == "full":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	fingers.erase(finger)
	painter.queue_redraw()


func _latch(b: Dictionary) -> void:
	for a: String in b["acts"]:
		latched[a] = true


func _button_at(at: Vector2) -> Dictionary:
	var best := {}
	var near := SLOP
	for b: Dictionary in buttons:
		var d: float = at.distance_to(b["at"]) / b["r"]
		if d < near:
			near = d
			best = b
	return best


# Which way the thumb points: eight ways in a fight, four in the menus.
func _steer(at: Vector2) -> void:
	var v := at - stick
	var dir := Vector2i.ZERO
	if v.length() > stick_r * DEAD_ZONE:
		var step := PI / 4.0 if mode == "fight" else PI / 2.0
		var a := roundf(v.angle() / step) * step
		dir = Vector2i(roundi(cos(a)), roundi(sin(a)))
	if dir != stick_dir:
		stick_dir = dir
		for a: String in _dir_actions():
			latched[a] = true
		painter.queue_redraw()


func _dir_actions() -> Array:
	var out := []
	if stick_dir.x != 0:
		out.append("p1_right" if stick_dir.x > 0 else "p1_left")
	if stick_dir.y != 0:
		out.append("p1_down" if stick_dir.y > 0 else "p1_up")
	return out


# --- each tick ---------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	tap = next_tap if active else NO_TAP
	next_tap = NO_TAP
	_pick = false
	var want := latched.duplicate()
	latched.clear()
	if active:
		var now := _mode()
		if now != mode:
			mode = now
			# A thumb still down on an old button doesn't press a new one.
			for f: int in fingers:
				if fingers[f] != "stick":
					fingers[f] = ""
			want.clear()
			_place()
			painter.queue_redraw()
		for a: String in _dir_actions():
			want[a] = true
		for b: Dictionary in buttons:
			if b["id"] in fingers.values():
				for a: String in b["acts"]:
					want[a] = true
	for a: String in held.keys():
		if not want.has(a):
			Input.action_release(a)
			held.erase(a)
	for a: String in want:
		if not held.has(a):
			Input.action_press(a)
			held[a] = true


# --- drawing -----------------------------------------------------------------

func _paint() -> void:
	if not active:
		return
	var p := painter
	# Around the picture: covers anything drawn past its edges.
	var g := Rect2(offset_xy, Vector2(UI.W, UI.H))
	var side := Color("120e1c")
	if g.position.x > 0.0:
		p.draw_rect(Rect2(0, 0, g.position.x, view.y), side)
		p.draw_rect(Rect2(g.end.x, 0, view.x - g.end.x, view.y), side)
	if g.position.y > 0.0:
		p.draw_rect(Rect2(0, 0, view.x, g.position.y), side)
		p.draw_rect(Rect2(0, g.end.y, view.x, view.y - g.end.y), side)
	if mode != "watch":
		_paint_stick(p)
	for b: Dictionary in buttons:
		var on: bool = b["id"] in fingers.values()
		var r: float = b["r"]
		var col: Color = b["col"]
		p.draw_circle(b["at"], r, Color(col.darkened(0.55) if not on else col, 0.62), true, -1.0, true)
		p.draw_arc(b["at"], r, 0.0, TAU, 48, Color(col, 0.95), 2.5 * pt, true)
		var size := int(minf(r * 0.62, r * 1.62 / maxf(1.0, UI.width(b["text"], 100) / 100.0)))
		UI.text(p, b["at"] + Vector2(-r, size * 0.36), b["text"], size, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, maxi(3, size / 7))


func _paint_stick(p: Node2D) -> void:
	p.draw_circle(stick, stick_r, Color(0.1, 0.09, 0.18, 0.5), true, -1.0, true)
	p.draw_arc(stick, stick_r, 0.0, TAU, 64, Color(UI.CREAM, 0.55), 2.5 * pt, true)
	for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var lit := (d.x != 0.0 and int(d.x) == stick_dir.x) or (d.y != 0.0 and int(d.y) == stick_dir.y)
		var n := d.orthogonal() * stick_r * 0.15
		p.draw_colored_polygon(PackedVector2Array([stick + d * stick_r * 0.88, stick + d * stick_r * 0.68 + n, stick + d * stick_r * 0.68 - n]),
			UI.GOLD if lit else Color(UI.CREAM, 0.6))
	var knob := stick + Vector2(stick_dir).normalized() * stick_r * 0.42
	p.draw_circle(knob, stick_r * 0.36, Color(UI.GOLD if stick_dir != Vector2i.ZERO else UI.CREAM, 0.7), true, -1.0, true)
