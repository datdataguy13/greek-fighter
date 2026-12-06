class_name TitleScreen
extends Node2D

const ITEMS := [["STORY MODE", "story"], ["2 PLAYER VERSUS", "2p"], ["1 PLAYER VS CPU", "cpu"], ["WATCH CPU VS CPU", "watch"]]
const ROW_Y := 322.0
const ROW_H := 42.0
# Rows after the game modes, in order: CPU LEVEL, MUSIC, CONTROLS, QUIT.
const LEVEL_ROW := 4
const MUSIC_ROW := 5
const CONTROLS_ROW := 6
const QUIT_ROW := 7

var game: Game
var sel := 0
var time := 0.0
var stage_id := "olympus"
var posers: Array = []
var items: Array = ITEMS.duplicate()
var tick := 0
var controls: ControlsScreen

# The Pi build paints the arena once onto a Layer that drifts, and repaints
# the two fighters every third frame, in turn (see VersusScreen).
var layered := not UI.AA
var backdrop: Layer
var poser_layers: Array[Layer] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	stage_id = StageArt.LIST[rng.randi() % StageArt.LIST.size()]["id"]
	var ids: Array = Looks.ORDER.duplicate()
	var a: String = ids.pop_at(rng.randi() % ids.size())
	posers = [a, ids[rng.randi() % ids.size()]]
	# A way out for gamepad-only setups like RetroPie (a browser tab has its own).
	if not OS.has_feature("web"):
		items.append(["QUIT", "quit"])
	for i in ITEMS.size():
		if ITEMS[i][1] == game.session["mode"]:
			sel = i
	if layered:
		backdrop = Layer.add(self, -5, _paint_backdrop.bind(310.0, 0.0))
		for i in 2:
			poser_layers.append(Layer.add(self, -3, _paint_poser.bind(i, Transform2D.IDENTITY)))
		_place_layers()
	Music.play("title")


func _physics_process(delta: float) -> void:
	time += delta
	tick += 1
	if layered:
		_place_layers()
	queue_redraw()
	if controls != null:
		return
	var d := Controls.menu_dir()
	if d.y != 0:
		sel = posmod(sel + d.y, items.size() + 3)
		Sfx.play("move")
	if sel == LEVEL_ROW and d.x != 0:
		var idx := posmod(game.session["level_idx"] + d.x, Game.LEVELS.size())
		game.session["level_idx"] = idx
		game.session["level"] = Game.LEVELS[idx][1]
		Sfx.play("move")
	if sel == MUSIC_ROW and (d.x != 0 or Controls.confirm()):
		Music.set_enabled(not Music.enabled)
		Sfx.play("move")
	if Controls.confirm() and sel == CONTROLS_ROW:
		Sfx.play("ok")
		controls = ControlsScreen.new()
		controls.closed.connect(_close_controls)
		add_child(controls)
		return
	if Controls.confirm() and sel == QUIT_ROW:
		get_tree().quit()
		return
	if Controls.confirm() and sel < ITEMS.size():
		game.session["mode"] = ITEMS[sel][1]
		Sfx.play("ok")
		game.goto("select")


func _close_controls() -> void:
	controls.queue_free()
	controls = null


func _poser_xf(i: int) -> Transform2D:
	var s: float = Looks.L[posers[i]].get("scale", 1.0) * 1.25
	return Transform2D(0.0, Vector2(s if i == 0 else -s, s), 0.0, Vector2(190.0 if i == 0 else UI.W - 190.0, 690.0))


func _place_layers() -> void:
	Layer.drift(backdrop, sin(time * 0.25) * 70.0, 1.12)
	for i in 2:
		poser_layers[i].transform = _poser_xf(i)
		if tick % 3 == i or tick <= 1:
			poser_layers[i].queue_redraw()


func _paint_backdrop(ci: CanvasItem, cam: float, at: float) -> void:
	StageArt.draw(ci, stage_id, cam, at)
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.05, 0.03, 0.12, 0.55))
	UI.halftone(ci, Rect2(0, 380, UI.W, 340), Color(0, 0, 0, 0.22))


# One of the two fighters posing; `xf` works as in VersusScreen._paint_fighter.
func _paint_poser(ci: CanvasItem, i: int, xf: Transform2D) -> void:
	Rig.draw_shadow(ci, xf.origin, 0.0, absf(xf.x.x))
	Rig.draw(ci, xf, Looks.L[posers[i]], Poses.idle(time + i), {"time": time})


func _draw() -> void:
	if not layered:
		_paint_backdrop(self, 310.0 + sin(time * 0.25) * 250.0, time)
		for i in 2:
			_paint_poser(self, i, _poser_xf(i))

	var bob := sin(time * 2.0) * 4.0
	draw_set_transform(Vector2(UI.W * 0.5, 190 + bob), -0.035, Vector2.ONE)
	var w := UI.width("GREEK FIGHTER", 170)
	UI.text(self, Vector2(-w * 0.5 + 8, 10), "GREEK FIGHTER", 170, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	UI.text(self, Vector2(-w * 0.5, 0), "GREEK FIGHTER", 170, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	UI.centered(self, 262, "GODS & HEROES THROW DOWN", 44, UI.CREAM)

	for i in ITEMS.size():
		var on := i == sel
		UI.centered(self, ROW_Y + i * ROW_H, ("> %s <" % ITEMS[i][0]) if on else ITEMS[i][0], 46 if on else 38, UI.GOLD if on else UI.CREAM)
	var lvl: String = Game.LEVELS[game.session["level_idx"]][0]
	_row(LEVEL_ROW, ROW_Y + LEVEL_ROW * ROW_H + 4.0, "CPU LEVEL:  < %s >" % lvl, true)
	_row(MUSIC_ROW, ROW_Y + MUSIC_ROW * ROW_H - 2.0, "MUSIC:  < %s >" % ("ON" if Music.enabled else "OFF"), true)
	_row(CONTROLS_ROW, ROW_Y + CONTROLS_ROW * ROW_H - 8.0, "CONTROLS", false)
	if items.size() > ITEMS.size():
		_row(QUIT_ROW, ROW_Y + QUIT_ROW * ROW_H - 14.0, "QUIT", false)

	var keys := "          ".join([0, 1].map(func(i: int) -> String:
		return "P%d:  %s  +  %s" % [i + 1, Controls.move_label(i),
			"  ".join(["p", "k", "h", "s"].map(func(a: String) -> String: return Controls.attack_label(i, a)))]))
	UI.centered(self, 664, keys + "          GAMEPADS WORK TOO", 22, Color("c8d0e8"))
	UI.centered(self, 696, "%s / ENTER = SELECT        %s = BACK        ESC = PAUSE" % [Controls.ok_label(), Controls.back_label()], 22, Color("9aa4c0"))
	# Which release this is, so players can tell if they are up to date.
	UI.text(self, Vector2(0, 696), "v" + str(ProjectSettings.get_setting("application/config/version", "?")), 20, Color("9aa4c0"), HORIZONTAL_ALIGNMENT_RIGHT, UI.W - 16)


# One of the smaller settings rows under the game modes. `arrows`: the row
# already shows < > for left/right, so it isn't wrapped in > < when picked.
func _row(idx: int, y: float, label: String, arrows: bool) -> void:
	var on := sel == idx
	UI.centered(self, y, ("> %s <" % label) if on and not arrows else label, 34 if on else 30, UI.GOLD if on else Color("9aa4c0"))
