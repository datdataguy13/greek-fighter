class_name CheatScreen
extends Node2D

# CHEAT CODE, from OPTIONS: spell a code on the grid with a controller, or
# just type it. Emits `closed` when the player backs out.

signal closed

const KEYS := ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J",
	"K", "L", "M", "N", "O", "P", "Q", "R", "S", "T",
	"U", "V", "W", "X", "Y", "Z", "0", "1", "2", "3",
	"4", "5", "6", "7", "8", "9", "DEL", "CLEAR", "ENTER", "BACK"]
const COLS := 10
const KW := 92.0
const KH := 74.0
const GAP := 10.0

var code := ""
var sel := 0
var wait := 3
var time := 0.0
var note := ""
var good := false
var shake := 0
var _typed: Array = []   # what the keyboard has sent since the last tick


func _ready() -> void:
	z_index = 95


# Typing: letters are also player 1's movement keys, so a tick with typing in
# it ignores the menu controls altogether.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_BACKSPACE, KEY_DELETE:
			_typed.append("DEL")
		KEY_ENTER, KEY_KP_ENTER:
			_typed.append("ENTER")
		KEY_ESCAPE:
			_typed.append("BACK")
		_:
			var ch := char(key.unicode).to_upper() if key.unicode > 0 else ""
			if ch != "" and ch in KEYS:
				_typed.append(ch)


func _physics_process(delta: float) -> void:
	time += delta
	shake = maxi(0, shake - 1)
	queue_redraw()
	if wait > 0:
		wait -= 1
		_typed.clear()
		return
	if not _typed.is_empty():
		var typed := _typed.duplicate()
		_typed.clear()
		for k: String in typed:
			if _press(k):
				return
		return
	var x0 := (UI.W - (COLS * KW + (COLS - 1) * GAP)) * 0.5
	for k in KEYS.size():
		if Touch.tap_in(Rect2(x0 + (k % COLS) * (KW + GAP), 306 + (k / COLS) * (KH + GAP), KW + GAP, KH + GAP)):
			sel = k
			Touch.pick()
	var d := Controls.menu_dir()
	if d != Vector2i.ZERO:
		var rows := KEYS.size() / COLS
		sel = posmod(sel / COLS + d.y, rows) * COLS + posmod(sel % COLS + d.x, COLS)
		Sfx.play("move")
	if Controls.confirm():
		_press(KEYS[sel])
	elif Controls.back():
		_press("DEL" if code != "" else "BACK")


# One key. True once the screen is closing.
func _press(key: String) -> bool:
	match key:
		"BACK":
			Sfx.play("back")
			closed.emit()
			return true
		"DEL":
			code = code.left(-1) if code != "" else ""
			Sfx.play("back")
		"CLEAR":
			code = ""
			Sfx.play("back")
		"ENTER":
			_enter()
		_:
			if code.length() < Cheats.LONGEST:
				code += key
				Sfx.play("move")
	return false


func _enter() -> void:
	if code == "":
		return
	var id := Cheats.try_code(code)
	good = id != ""
	if good:
		note = "%s HAS JOINED THE FIGHT!" % Roster.get_def(id)["name"].to_upper()
		Sfx.play("gong")
		Sfx.play("crowd", -8.0)
	else:
		note = "THE ORACLE HAS NO IDEA WHAT THAT MEANS."
		shake = 18
		Sfx.play("block")
	code = ""


func _draw() -> void:
	draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.02, 0.08, 0.95))
	UI.centered(self, 100, "CHEAT CODE", 80, UI.GOLD)
	var ox := sin(time * 60.0) * shake * 0.6
	var box := Rect2(UI.W * 0.5 - 300 + ox, 136, 600, 84)
	draw_rect(box, Color("141a30"))
	draw_rect(box, UI.GOLD, false, 4.0)
	var caret := "_" if fposmod(time, 0.8) < 0.45 else " "
	UI.text(self, Vector2(box.position.x, 197), code + caret, 56, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	if note != "":
		UI.centered(self, 268, note, 30, Color("7fe07f") if good else Color("ff9a5a"))
	var x0 := (UI.W - (COLS * KW + (COLS - 1) * GAP)) * 0.5
	for k in KEYS.size():
		var r := Rect2(x0 + (k % COLS) * (KW + GAP), 306 + (k / COLS) * (KH + GAP), KW, KH)
		var on := k == sel
		draw_rect(r, UI.GOLD if on else Color("23283c"))
		draw_rect(r, UI.INK, false, 4.0)
		var fs := 40 if KEYS[k].length() == 1 else 26
		UI.text(self, r.position + Vector2(0, KH * 0.5 + fs * 0.36), KEYS[k], fs, UI.INK if on else UI.CREAM,
			HORIZONTAL_ALIGNMENT_CENTER, KW, 0 if on else 4)
	UI.centered(self, 690, "TYPE IT, OR PICK LETTERS:   %s = PRESS      %s = DELETE / BACK" % [Controls.ok_label(), Controls.back_label()], 20, Color("9aa4c0"))
