class_name ControlsScreen
extends Node2D

# The CONTROLS overlay, opened from the title menu and the pause menu. Two
# pages, picked on the top row:
#  - KEYBOARD: both players' keys side by side. Pick one and press the new
#    key; a key that's already taken swaps over (see Controls.bind).
#  - GAMEPADS: a drawing of each player's controller showing what every
#    button does; buttons light up when pressed. The kind of controller can
#    be changed (and is remembered for it); with no controller plugged in,
#    the kinds can still be looked through.
# Changes are saved at once. Emits `closed` when the player backs out; the
# screen that opened it frees it.

signal closed

const COL_X := [120.0, 680.0]
const COL_W := 480.0
const ROW_Y := 232.0
const ROW_H := 38.0
const PRESET_ROW := 8
const DONE_ROW := 9
const TAB_ROW := -1
# Rows of the GAMEPADS page.
const PAD_PLAYER_ROW := 0
const PAD_TYPE_ROW := 1
const PAD_DONE_ROW := 2

var page := 0  # 0 = KEYBOARD, 1 = GAMEPADS
var row := TAB_ROW
var col := 0
var pad_player := 0
var preview := 0  # index into Pads.ORDER when no controller is plugged in
var preset_sel := 0
var capturing := false
var wait := 3  # frames to ignore input, so the press that opened us doesn't count
var note := ""
var note_t := 0.0
var time := 0.0


func _ready() -> void:
	z_index = 100
	preset_sel = maxi(Controls.preset_index(), 0)
	# A Raspberry Pi is played with controllers, so start there.
	if Controls.pi:
		page = 1


func _device() -> int:
	return pad_player if pad_player in Input.get_connected_joypads() else -1


func _type() -> String:
	return Controls.pad_types[pad_player] if _device() >= 0 else Pads.ORDER[preview]


func _physics_process(delta: float) -> void:
	time += delta
	note_t = maxf(0.0, note_t - delta)
	queue_redraw()
	if wait > 0:
		wait -= 1
		return
	if capturing:
		return
	if page == 1:
		_pad_page()
		return
	var d := _dir()
	if d.y != 0:
		row = posmod(row + 1 + d.y, DONE_ROW + 2) - 1
		Sfx.play("move")
	if d.x != 0 and row == TAB_ROW:
		page = 1
		Sfx.play("move")
		return
	if d.x != 0:
		if row < PRESET_ROW:
			col = 1 - col
			Sfx.play("move")
		elif row == PRESET_ROW:
			preset_sel = posmod(preset_sel + d.x, Controls.PRESETS.size())
			Sfx.play("move")
	if Input.is_action_just_pressed("ui_cancel") or Controls.back():
		Sfx.play("back")
		closed.emit()
		return
	if not Controls.confirm():
		return
	if row == TAB_ROW:
		return
	Sfx.play("ok")
	if row < PRESET_ROW:
		capturing = true
		note = ""
	elif row == PRESET_ROW:
		Controls.use_preset(preset_sel)
		_say("%s KEYS IN USE" % Controls.PRESETS[preset_sel][0])
	else:
		closed.emit()


# The GAMEPADS page. Kick doesn't back out here (it's one of the buttons
# being tried): Select, Home, Esc or DONE do.
func _pad_page() -> void:
	var d := _dir()
	if d.y != 0:
		row = posmod(row + 1 + d.y, PAD_DONE_ROW + 2) - 1
		Sfx.play("move")
	if d.x != 0:
		match row:
			TAB_ROW:
				page = 0
			PAD_PLAYER_ROW:
				pad_player = 1 - pad_player
			PAD_TYPE_ROW:
				var i := posmod(Pads.ORDER.find(_type()) + d.x, Pads.ORDER.size())
				if _device() >= 0:
					Controls.set_pad_type(_device(), Pads.ORDER[i])
					_say("PLAYER %d'S CONTROLLER IS SET UP AS %s" % [pad_player + 1, Pads.TYPES[Pads.ORDER[i]]["name"]])
				else:
					preview = i
		Sfx.play("move")
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("resume") \
			or (row == PAD_DONE_ROW and Controls.confirm()):
		Sfx.play("back")
		closed.emit()


# Menu direction from the arrow keys, either gamepad, or either player's keys.
func _dir() -> Vector2i:
	var d := Controls.menu_dir()
	d.x += int(Input.is_action_just_pressed("ui_right")) - int(Input.is_action_just_pressed("ui_left"))
	d.y += int(Input.is_action_just_pressed("ui_down")) - int(Input.is_action_just_pressed("ui_up"))
	return Vector2i(clampi(d.x, -1, 1), clampi(d.y, -1, 1))


func _input(event: InputEvent) -> void:
	if not capturing or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	var code: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	capturing = false
	wait = 6
	if code == KEY_ESCAPE:
		Sfx.play("back")
		return
	var msg := Controls.bind(col, Controls.ACTIONS[row], code)
	if msg.begins_with("ESC"):
		Sfx.play("back")
	else:
		Sfx.play("ok")
		if Controls.preset_index() >= 0:
			preset_sel = Controls.preset_index()
	_say(msg)


func _say(msg: String) -> void:
	note = msg
	note_t = 4.0


func _draw() -> void:
	draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.02, 0.08, 0.96))
	UI.centered(self, 82, "CONTROLS", 70, UI.GOLD)
	for i in 2:
		var word: String = ["KEYBOARD", "GAMEPADS"][i]
		var on := page == i
		if on and row == TAB_ROW:
			word = "< %s >" % word
		UI.text(self, Vector2(UI.W * 0.5 + (i * 2 - 1) * 150 - 150, 134), word, 34 if on else 28,
			UI.GOLD if on else Color("6f7890"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	if page == 1:
		_draw_pad_page()
		return

	for i in 2:
		var x: float = COL_X[i]
		UI.text(self, Vector2(x, 186), "PLAYER %d" % (i + 1), 38, UI.P_COL[i].lightened(0.35), HORIZONTAL_ALIGNMENT_CENTER, COL_W)
		for r in Controls.ACTIONS.size():
			var y := ROW_Y + r * ROW_H
			var on := row == r and col == i
			if on:
				var box := Rect2(x - 14, y - 29, COL_W + 28, ROW_H - 2)
				draw_rect(box, Color(UI.GOLD, 0.16))
				draw_rect(box, UI.GOLD, false, 2.0)
			var name: String = Controls.ACTIONS[r]
			UI.text(self, Vector2(x, y), Controls.ACTION_NAMES[name], 28, UI.GOLD if on else UI.CREAM)
			var key := Controls.attack_label(i, name)
			if on and capturing:
				key = "PRESS A KEY" if fmod(time, 0.8) < 0.55 else ""
			UI.text(self, Vector2(x, y), key, 30, UI.GOLD if on else Color("ffe9a8"), HORIZONTAL_ALIGNMENT_RIGHT, COL_W)

	var on_p := row == PRESET_ROW
	var pname: String = Controls.PRESETS[preset_sel][0]
	UI.centered(self, 568, "LAYOUT:  < %s >" % pname, 36 if on_p else 30, UI.GOLD if on_p else Color("9aa4c0"))
	var using := Controls.preset_index()
	var status := "IN USE" if using == preset_sel else ("PUNCH / ENTER = USE THIS LAYOUT" if on_p else "")
	if using < 0 and not on_p:
		status = "YOUR OWN LAYOUT IS IN USE"
	UI.centered(self, 596, status, 20, Color("9aa4c0"))
	var on_d := row == DONE_ROW
	UI.centered(self, 642, "> DONE <" if on_d else "DONE", 36 if on_d else 30, UI.GOLD if on_d else UI.CREAM)

	if note_t > 0.0 and note != "":
		UI.centered(self, 678, note, 22, Color(Color("ffe9a8"), minf(1.0, note_t)))
	var hint := "PRESS THE NEW KEY        ESC = CANCEL" if capturing else "PUNCH / ENTER = CHANGE KEY        KICK / ESC = BACK"
	UI.centered(self, 708, hint, 20, Color("c8d0e8"))


func _draw_pad_page() -> void:
	var dev := _device()
	var type := _type()
	var on0 := row == PAD_PLAYER_ROW
	var who := ("< PLAYER %d >" if on0 else "PLAYER %d") % (pad_player + 1)
	var what := Input.get_joy_name(dev).to_upper().left(30) if dev >= 0 else "NO CONTROLLER  (A PREVIEW)"
	UI.centered(self, 186, "%s     %s" % [who, what], 30 if on0 else 26, UI.GOLD if on0 else UI.P_COL[pad_player].lightened(0.4))

	PadArt.draw(self, type, Vector2(UI.W * 0.5, 392), 0.88, dev)

	# Which button does what, in words too (not everyone can tell the
	# colours apart).
	var binds: Dictionary = Pads.TYPES[type]["binds"]
	if Pads.TYPES[type].has("rows"):
		# Arcade buttons have no letters: say it by rows.
		UI.centered(self, 562, Pads.TYPES[type]["rows"][0], 20, UI.CREAM)
		UI.centered(self, 586, Pads.TYPES[type]["rows"][1], 20, UI.CREAM)
		binds = {}
	var bits := []
	for a in ([] if binds.is_empty() else [["p", "PUNCH"], ["k", "KICK"], ["h", "HEAVY"], ["s", "SPECIAL"]]):
		var keys: String = " / ".join(binds[a[0]].map(func(id: int) -> String: return Pads.label(type, id)))
		bits.append([a[1] + " ", Pads.ACTION_COL[a[0]].lightened(0.25)])
		bits.append([(keys if keys != "" else "-") + "       ", UI.CREAM])
	var total := 0.0
	for b in bits:
		total += UI.width(b[0], 24)
	var x := (UI.W - total + UI.width("       ", 24)) * 0.5
	for b in bits:
		UI.text(self, Vector2(x, 584), b[0], 24, b[1])
		x += UI.width(b[0], 24)

	var on1 := row == PAD_TYPE_ROW
	UI.centered(self, 628, "TYPE:  < %s >" % Pads.TYPES[type]["name"], 32 if on1 else 28, UI.GOLD if on1 else Color("9aa4c0"))
	var status := "LOOK THROUGH THE TYPES, OR PLUG IN A CONTROLLER TO TRY IT"
	if dev >= 0:
		status = "YOU PICKED THIS TYPE FOR THIS CONTROLLER" if Controls.pad_choice.has(Input.get_joy_guid(dev)) else "FOUND AUTOMATICALLY.  LEFT / RIGHT IF IT LOOKS WRONG"
	if note_t > 0.0 and note != "":
		status = note
	UI.centered(self, 652, status, 18, Color("ffe9a8") if note_t > 0.0 else Color("9aa4c0"))
	var on2 := row == PAD_DONE_ROW
	UI.centered(self, 686, "> DONE <" if on2 else "DONE", 32 if on2 else 28, UI.GOLD if on2 else UI.CREAM)
	UI.centered(self, 712, "PRESS ANY BUTTON TO SEE IT LIGHT UP        SELECT / ESC = BACK", 18, Color("c8d0e8"))
