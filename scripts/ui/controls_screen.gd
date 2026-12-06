class_name ControlsScreen
extends Node2D

# The CONTROLS overlay, opened from the title menu and the pause menu: both
# players' keyboard keys side by side. Pick one and press the new key; a key
# that's already taken swaps over (see Controls.bind). Keys are saved as soon
# as they change. Emits `closed` when the player backs out; the screen that
# opened it frees it.

signal closed

const COL_X := [120.0, 680.0]
const COL_W := 480.0
const ROW_Y := 232.0
const ROW_H := 38.0
const PRESET_ROW := 8
const DONE_ROW := 9

var row := 0
var col := 0
var preset_sel := 0
var capturing := false
var wait := 3  # frames to ignore input, so the press that opened us doesn't count
var note := ""
var note_t := 0.0
var time := 0.0


func _ready() -> void:
	z_index = 100
	preset_sel = maxi(Controls.preset_index(), 0)


func _physics_process(delta: float) -> void:
	time += delta
	note_t = maxf(0.0, note_t - delta)
	queue_redraw()
	if wait > 0:
		wait -= 1
		return
	if capturing:
		return
	var d := _dir()
	if d.y != 0:
		row = posmod(row + d.y, DONE_ROW + 1)
		Sfx.play("move")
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
	Sfx.play("ok")
	if row < PRESET_ROW:
		capturing = true
		note = ""
	elif row == PRESET_ROW:
		Controls.use_preset(preset_sel)
		_say("%s KEYS IN USE" % Controls.PRESETS[preset_sel][0])
	else:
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
	UI.centered(self, 92, "CONTROLS", 76, UI.GOLD)
	UI.centered(self, 130, "KEYBOARD KEYS.  GAMEPADS ARE SET UP FOR YOU.", 22, Color("9aa4c0"))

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
