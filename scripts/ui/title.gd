class_name TitleScreen
extends Node2D

# [label, what it opens, a line about it]: a game mode (via fighter select),
# a screen, or one of the two sub-menus ("@arcade", "@versus").
const MENUS := {
	"main": [["ARCADE", "@arcade", "Story mode and the Labours of Heracles"],
		["VERSUS", "@versus", "Fight a friend, the CPU, or a whole bracket"],
		["TRAINING", "training", "Practise on a dummy, with hitboxes and frame data"],
		["WATCH CPU VS CPU", "watch", "Sit back and let the gods fight it out"],
		["HALL OF HEROES", "hall", "Unlocks, endings, chronicles and records"],
		["OPTIONS", "options", "CPU level, music, gods, hazards and controls"]],
	"arcade": [["STORY MODE", "story", "Ten fights, a rival, a final battle and an ending"],
		["LABOURS OF HERACLES", "labours", "Twelve trials, five monsters, and something worse"],
		["OPTIONS", "options", "CPU level, music, gods, hazards and controls"],
		["BACK", "@main", ""]],
	"versus": [["1 PLAYER VS CPU", "cpu", "You against the computer"],
		["2 PLAYER VERSUS", "2p", "You against a friend"],
		["TOURNAMENT", "tournament", "3 to 8 fighters, players and CPU, in a knockout bracket"],
		["OPTIONS", "options", "CPU level, music, gods, hazards and controls"],
		["BACK", "@main", ""]],
}
const TITLES := {"arcade": "ARCADE", "versus": "VERSUS"}
const ROW_Y := 336.0
const ROW_H := 42.0

var game: Game
var sel := 0
var time := 0.0
var stage_id := "olympus"
var posers: Array = []
var menu := "main"
var items: Array = []
var back_sel := 0   # where the cursor was on the main menu
static var _shown := false   # the game has been to the title screen before
var tick := 0
var options: OptionsScreen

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
	# Back from a game: open the menu it was started from, on that row.
	var mode: String = game.session["mode"] if _shown else ""
	_shown = true
	for m: String in MENUS:
		for i in MENUS[m].size():
			if MENUS[m][i][1] == mode:
				_open(m)
				sel = i
	if items.is_empty():
		_open("main")
	if OS.has_environment("GF_MENU"):   # screenshots: open a sub-menu
		_open(OS.get_environment("GF_MENU"))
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
	if options != null:
		return
	var hit := Touch.row(ROW_Y + (44.0 if menu != "main" else 0.0), ROW_H, items.size(), 300.0, 980.0)
	if hit >= 0:
		sel = hit
		Touch.pick()
	var d := Controls.menu_dir()
	if d.y != 0:
		sel = posmod(sel + d.y, items.size())
		Sfx.play("move")
	if Controls.back() and menu != "main":
		Sfx.play("back")
		_open("main")
		return
	if not Controls.confirm():
		return
	var what: String = items[sel][1]
	Sfx.play("ok")
	if what.begins_with("@"):
		_open(what.substr(1))
		return
	match what:
		"quit":
			get_tree().quit()
		"options":
			options = OptionsScreen.new()
			options.game = game
			options.closed.connect(_close_options)
			add_child(options)
		"hall":
			game.goto("hall")
		"tournament":
			game.session["mode"] = what
			game.goto("tour_select")
		_:
			game.session["mode"] = what
			game.goto("select")


func _open(name: String) -> void:
	if name != "main":
		for i in MENUS["main"].size():
			if MENUS["main"][i][1] == "@" + name:
				back_sel = i
	var from := menu
	menu = name
	items = MENUS[name].duplicate()
	if name == "main":
		# A way out for gamepad-only setups like RetroPie (a browser tab has its own).
		if not OS.has_feature("web"):
			items.append(["EXIT TO EMULATIONSTATION" if Controls.pi else "QUIT", "quit", ""])
		sel = back_sel if from != "main" else 0
	else:
		# One phone has room for one pair of thumbs.
		if Touch.active and Input.get_connected_joypads().is_empty():
			items = items.filter(func(it: Array) -> bool: return it[1] != "2p")
		sel = 0


func _close_options() -> void:
	options.queue_free()
	options = null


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

	var top := ROW_Y
	if menu != "main":
		# A sub-menu: its name over the choices.
		UI.centered(self, ROW_Y - 6, TITLES[menu], 34, Color("9ab0e0"))
		top += 44.0
	for i in items.size():
		var on := i == sel
		var quiet: bool = items[i][1] in ["@main", "quit", "options", "hall"]
		var col := UI.GOLD if on else (Color("b8c0d8") if quiet else UI.CREAM)
		UI.centered(self, top + i * ROW_H, ("> %s <" % items[i][0]) if on else items[i][0], 42 if on else 34, col)
	var note: String = items[sel][2]
	if note != "":
		UI.centered(self, 628, note, 26, Color("e8d8b0"))

	if Touch.active:
		UI.centered(self, 690, "TAP A CHOICE, OR USE THE PAD AND OK", 24, Color("c8d0e8"))
		_draw_version()
		return
	var keys := "          ".join([0, 1].map(func(i: int) -> String:
		return "P%d:  %s  +  %s" % [i + 1, Controls.move_label(i),
			"  ".join(["p", "k", "h", "s"].map(func(a: String) -> String: return Controls.attack_label(i, a)))]))
	UI.centered(self, 664, keys + "          GAMEPADS WORK TOO", 22, Color("c8d0e8"))
	UI.centered(self, 696, "%s / ENTER = SELECT        %s = BACK        ESC = PAUSE" % [Controls.ok_label(), Controls.back_label()], 22, Color("9aa4c0"))
	_draw_version()


func _draw_version() -> void:
	# Which release this is, so players can tell if they are up to date.
	UI.text(self, Vector2(0, 696), "v" + str(ProjectSettings.get_setting("application/config/version", "?")), 20, Color("9aa4c0"), HORIZONTAL_ALIGNMENT_RIGHT, UI.W - 16)

