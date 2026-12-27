class_name OptionsScreen
extends Node2D

# The OPTIONS overlay from the title menu: CPU difficulty, music, the gods
# meddling in fights, arena hazards, and the CONTROLS page. Settings are
# saved at once (Progress, Music). Emits `closed` when the player backs out.

signal closed

const ROWS := ["CPU LEVEL", "MUSIC", "DIVINE MEDDLING", "STAGE HAZARDS", "CONTROLS", "CHEAT CODE", "BACK"]
const NOTES := {
	"CPU LEVEL": "How hard the computer fights, in every mode.",
	"MUSIC": "",
	"DIVINE MEDDLING": "Now and then a god drops in: Zeus throws thunder, Poseidon floods the floor, Ares doubles the damage...",
	"STAGE HAZARDS": "Each arena fights back: the Minotaur charges, Troy's archers fire, and fighters can be slammed into the walls.",
	"CONTROLS": "Keyboard keys and controller buttons.",
	"CHEAT CODE": "Heard a rumour? Tell it to the Oracle.",
	"BACK": "",
}

var game: Game
var sel := 0
var wait := 3
var controls: ControlsScreen
var cheat: CheatScreen


func _ready() -> void:
	z_index = 90


func _value(row: String) -> String:
	match row:
		"CPU LEVEL":
			return Game.LEVELS[game.session["level_idx"]][0]
		"MUSIC":
			return "ON" if Music.enabled else "OFF"
		"DIVINE MEDDLING":
			return "ON" if Progress.option("gods") else "OFF"
		"STAGE HAZARDS":
			return "ON" if Progress.option("hazards") else "OFF"
	return ""


func _physics_process(_delta: float) -> void:
	queue_redraw()
	if controls != null or cheat != null:
		return
	if wait > 0:
		wait -= 1
		return
	var hit := Touch.row(220.0, 56.0, ROWS.size(), 200.0, 1080.0)
	if hit >= 0:
		sel = hit
		Touch.pick()
	var d := Controls.menu_dir()
	if d.y != 0:
		sel = posmod(sel + d.y, ROWS.size())
		Sfx.play("move")
	var row: String = ROWS[sel]
	var press := Controls.confirm()
	if d.x != 0 or (press and _value(row) != ""):
		var step := d.x if d.x != 0 else 1
		match row:
			"CPU LEVEL":
				var idx := posmod(game.session["level_idx"] + step, Game.LEVELS.size())
				game.session["level_idx"] = idx
				game.session["level"] = Game.LEVELS[idx][1]
			"MUSIC":
				Music.set_enabled(not Music.enabled)
			"DIVINE MEDDLING":
				Progress.set_option("gods", not Progress.option("gods"))
			"STAGE HAZARDS":
				Progress.set_option("hazards", not Progress.option("hazards"))
		Sfx.play("move")
		return
	if press and row == "CONTROLS":
		Sfx.play("ok")
		controls = ControlsScreen.new()
		controls.closed.connect(_close_controls)
		add_child(controls)
	elif press and row == "CHEAT CODE":
		Sfx.play("ok")
		cheat = CheatScreen.new()
		cheat.closed.connect(_close_cheat)
		add_child(cheat)
	elif (press and row == "BACK") or Controls.back():
		Sfx.play("back")
		closed.emit()


func _close_cheat() -> void:
	cheat.queue_free()
	cheat = null
	wait = 3


func _close_controls() -> void:
	controls.queue_free()
	controls = null


func _draw() -> void:
	if controls != null or cheat != null:
		return
	draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.02, 0.08, 0.9))
	UI.centered(self, 120, "OPTIONS", 90, UI.GOLD)
	for k in ROWS.size():
		var row: String = ROWS[k]
		var on := k == sel
		var v := _value(row)
		var text := "%s:   < %s >" % [row, v] if v != "" else (("> %s <" % row) if on else row)
		UI.centered(self, 220 + k * 56.0, text, 44 if on else 36, UI.GOLD if on else UI.CREAM)
	var note: String = NOTES[ROWS[sel]]
	var y := 620.0
	for line in UI.wrap(note, 22, 900.0):
		UI.centered(self, y, line, 22, Color("9ad0ff"))
		y += 28.0
	UI.centered(self, 700, "UP / DOWN: CHOOSE     LEFT / RIGHT: CHANGE     %s: BACK" % Controls.back_label(), 20, Color("9aa4c0"))
