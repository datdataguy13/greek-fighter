class_name SelectScreen
extends Node2D

# Fighter select. In 2-player mode each player moves their own cursor; against
# the CPU, player 1 picks both fighters one after the other. The last tile
# is RANDOM: it picks a fighter when it is chosen.

const COLS := 8
const TILE := 96.0
const GAP := 12.0
const GRID_Y := 486.0

var game: Game
var defs: Array = []
var cur := [0, COLS - 1]
var locked := [false, false]
var time := 0.0
var done_t := 0
var tiles: Array[Portrait] = []
var story := false
var rng := RandomNumberGenerator.new()
var tick := 0

# The Pi build paints the background once onto a Layer and each player's
# fighter on its own Layer, repainted every third frame in turn or at once
# when the pick changes (see VersusScreen).
var layered := not UI.AA
var pick_layers: Array[Layer] = []
var painted_key := ["", ""]


func _ready() -> void:
	defs = Roster.all()
	rng.randomize()
	story = game.session["mode"] == "story"
	Music.play("select")
	for i in 2:
		for k in defs.size():
			if defs[k]["id"] == game.session["ids"][i]:
				cur[i] = k
	for k in defs.size():
		var p := Portrait.new()
		p.size = Vector2(TILE, TILE)
		p.position = _tile_pos(k)
		p.zoom = 1.3
		p.bg = Color("3a4468")
		p.set_look(defs[k]["look"])
		add_child(p)
		tiles.append(p)
	if layered:
		Layer.add(self, -5, _paint_backdrop)
		for i in 2:
			pick_layers.append(Layer.add(self, -3, _paint_pick.bind(i, Transform2D.IDENTITY)))
		_place_layers()


func _tile_pos(k: int) -> Vector2:
	var x0 := (UI.W - (COLS * TILE + (COLS - 1) * GAP)) * 0.5
	return Vector2(x0 + (k % COLS) * (TILE + GAP), GRID_Y + (k / COLS) * (TILE + GAP))


# Which controller drives each cursor right now (-1 = nobody yet).
func _driver(i: int) -> int:
	if game.session["mode"] == "2p":
		return i
	if i == 0:
		return 0
	if story:
		return -1
	return 0 if locked[0] else -1


func _physics_process(delta: float) -> void:
	time += delta
	if locked[0] and (locked[1] or story):
		done_t += 1
		if done_t > 40:
			game.session["ids"] = [defs[cur[0]]["id"], defs[cur[1]]["id"]]
			if story:
				var rng := RandomNumberGenerator.new()
				rng.randomize()
				Story.begin(game.session, rng)
				game.goto("story_intro")
			else:
				game.goto("stage")
		_place_layers()
		queue_redraw()
		return
	for i in [1, 0]:
		var pad := _driver(i)
		if pad < 0:
			continue
		if game.session["mode"] != "2p" and i == 0 and locked[0]:
			continue
		if locked[i]:
			if Controls.back(pad):
				locked[i] = false
				Sfx.play("back")
			continue
		var d := Controls.menu_dir(pad)
		if d != Vector2i.ZERO:
			var col := posmod(cur[i] % COLS + d.x, COLS)
			var row := posmod(cur[i] / COLS + d.y, 2)
			cur[i] = mini(row * COLS + col, defs.size())  # defs.size() is RANDOM
			Sfx.play("move")
		if Controls.confirm(pad):
			if cur[i] == defs.size():
				cur[i] = rng.randi() % defs.size()
			locked[i] = true
			Sfx.play("ok")
			if game.session["mode"] != "2p":
				break
		elif Controls.back(pad):
			if game.session["mode"] != "2p" and i == 1:
				locked[0] = false
			else:
				game.goto("title")
			Sfx.play("back")
			return
	_place_layers()
	queue_redraw()


# Which fighter each side shows (on the RANDOM tile, a dark silhouette that
# flicks through the roster), and whether it shows at all yet.
func _pick(i: int) -> Dictionary:
	var rnd: bool = cur[i] == defs.size()
	var def: Dictionary = defs[int(time * 7.0 + i * 6) % defs.size()] if rnd else defs[cur[i]]
	return {"def": def, "rnd": rnd, "active": _driver(i) >= 0 or locked[i]}


func _pick_xf(i: int) -> Transform2D:
	var s: float = _pick(i)["def"]["look"].get("scale", 1.0) * 1.12
	return Transform2D(0.0, Vector2(s if i == 0 else -s, s), 0.0, Vector2(150.0 if i == 0 else UI.W - 150.0, 440))


func _place_layers() -> void:
	tick += 1
	if not layered:
		return
	for i in 2:
		var pk := _pick(i)
		var key := "%s %s %s %s" % [pk["def"]["id"], pk["rnd"], pk["active"], locked[i]]
		pick_layers[i].transform = _pick_xf(i)
		if key != painted_key[i] or tick % 3 == i:
			painted_key[i] = key
			pick_layers[i].queue_redraw()


func _paint_pick(ci: CanvasItem, i: int, xf: Transform2D) -> void:
	var pk := _pick(i)
	if not pk["active"]:
		return
	var opts := {"time": time}
	if pk["rnd"]:
		opts = {"time": time, "flash": 1.0, "flash_col": Color("120e20")}
	var pose := Poses.pose("win") if locked[i] else Poses.idle(time + i)
	Rig.draw_shadow(ci, xf.origin, 0.0, absf(xf.x.x))
	Rig.draw(ci, xf, pk["def"]["look"], pose, opts)


func _paint_backdrop(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color("1c2340"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(560, 0), Vector2(720, UI.H), Vector2(0, UI.H)]), Color("5a1a24"))
	UI.halftone(ci, Rect2(0, 0, UI.W, UI.H), Color(1, 1, 1, 0.05), 30.0)
	ci.draw_line(Vector2(560, 0), Vector2(720, UI.H), UI.INK, 8.0)
	UI.centered(ci, 62, "CHOOSE YOUR FIGHTER", 60, UI.GOLD)
	_draw_random_tile(ci)


func _stat(def: Dictionary) -> Array:
	var n: Dictionary = def["normals"]
	var has_zone := false
	for m in def["specials"].values():
		if m["ai"] == "zone":
			has_zone = true
	return [
		["POWER", inverse_lerp(66.0, 106.0, n["5H"]["dmg"])],
		["SPEED", inverse_lerp(3.2, 5.6, def["walk"])],
		["HEALTH", inverse_lerp(820.0, 1200.0, def["hp"])],
		["RANGE", clampf(inverse_lerp(140.0, 270.0, n["5H"]["box"].end.x) * 0.7 + (0.3 if has_zone else 0.0), 0.0, 1.0)],
	]


func _draw() -> void:
	if not layered:
		_paint_backdrop(self)
	var two_p: bool = game.session["mode"] == "2p"
	for i in 2:
		var pk := _pick(i)
		var def: Dictionary = pk["def"]
		var rnd: bool = pk["rnd"]
		var active: bool = pk["active"]
		var left := i == 0
		if not layered:
			_paint_pick(self, i, _pick_xf(i))
		var tx := 300.0 if left else UI.W - 300.0 - 330.0
		var align := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		var who := ("P%d" % (i + 1)) if (two_p or i == 0) else "CPU"
		if game.session["mode"] == "watch":
			who = "CPU %d" % (i + 1)
		if story and i == 1:
			UI.text(self, Vector2(tx, 128), "STORY MODE", 30, UI.GOLD, align, 330)
			UI.text(self, Vector2(tx, 196), "10 FIGHTS", 66, UI.CREAM, align, 330)
			var yy2 := 236.0
			for line in ["Battle across Greece, from the", "Cyclops' cave to Mount Olympus.", "",
					"Every fighter has a rival waiting,", "a final battle to win, and an", "ending of their own."]:
				UI.text(self, Vector2(tx, yy2), line, 22, Color("e8e0d0"), align, 330, 2)
				yy2 += 26.0
			UI.text(self, Vector2(tx, yy2 + 20.0), "LOSE A FIGHT? YOU CAN CONTINUE.", 20, Color("9ad0ff"), align, 330, 2)
			continue
		UI.text(self, Vector2(tx, 128), who, 30, UI.P_COL[i].lightened(0.35), align, 330)
		if not active:
			UI.text(self, Vector2(tx, 250), "...", 60, Color("9aa4c0"), align, 330)
			continue
		if rnd:
			UI.text(self, Vector2(tx, 188), "RANDOM", 66, UI.CREAM, align, 330)
			UI.text(self, Vector2(tx, 220), "ANY FIGHTER", 24, UI.GOLD, align, 330, 3)
			UI.text(self, Vector2(tx, 276), "Can't decide? Let the Fates", 19, Color("e8e0d0"), align, 330, 2)
			UI.text(self, Vector2(tx, 298), "choose for you.", 19, Color("e8e0d0"), align, 330, 2)
			UI.text(self, Vector2(tx, 380), "?", 90, UI.GOLD, align, 330)
			continue
		UI.text(self, Vector2(tx, 188), def["name"].to_upper(), 66, UI.CREAM, align, 330)
		UI.text(self, Vector2(tx, 220), def["title"].to_upper(), 24, UI.GOLD, align, 330, 3)
		UI.text(self, Vector2(tx, 246), def["style"].to_upper(), 20, Color("9ad0ff"), align, 330, 3)
		var yy := 276.0
		for line in def["tagline"].split(". "):
			UI.text(self, Vector2(tx, yy), line.trim_suffix(".") + ".", 19, Color("e8e0d0"), align, 330, 2)
			yy += 22.0
		yy += 10.0
		for st in _stat(def):
			var bx := tx + 86.0 if left else tx + 330.0 - 86.0 - 150.0
			UI.text(self, Vector2(tx, yy + 12), st[0], 18, Color("c8d0e8"), align, 330, 2)
			draw_rect(Rect2(bx - 2, yy - 2, 154, 16), UI.INK)
			draw_rect(Rect2(bx, yy, 150, 12), Color("23283c"))
			draw_rect(Rect2(bx, yy, 150.0 * clampf(st[1], 0.08, 1.0), 12), UI.P_COL[i].lightened(0.2))
			yy += 22.0
		if locked[i]:
			UI.text(self, Vector2(tx, 452), "READY!", 40, UI.GOLD, align, 330)

	# Cursor frames sit just outside each tile so they show around the portraits.
	for i in 2:
		if _driver(i) < 0 and not locked[i]:
			continue
		var p := _tile_pos(cur[i])
		var grow := 5.0 + (0.0 if locked[i] else sin(time * 10.0) * 2.0)
		var inset := 0.0 if i == 0 else 5.0
		draw_rect(Rect2(p - Vector2(grow + inset, grow + inset), Vector2(TILE, TILE) + Vector2(grow + inset, grow + inset) * 2.0), UI.P_COL[i], false, 6.0)
		var tag := ("P%d" % (i + 1)) if (two_p or i == 0) else "CPU"
		UI.text(self, p + Vector2(0 if i == 0 else TILE - 44, -10), tag, 22, UI.P_COL[i].lightened(0.35), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	UI.centered(self, 712, "PUNCH = SELECT      KICK = BACK", 20, Color("9aa4c0"))


func _draw_random_tile(ci: CanvasItem) -> void:
	var p := _tile_pos(defs.size())
	ci.draw_rect(Rect2(p, Vector2(TILE, TILE)), Color("23283c"))
	UI.halftone(ci, Rect2(p, Vector2(TILE, TILE)), Color(1, 1, 1, 0.10), 16.0)
	UI.text(ci, p + Vector2(0, 66), "?", 64, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, TILE)
	UI.text(ci, p + Vector2(0, 90), "RANDOM", 18, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, TILE, 3)
	ci.draw_rect(Rect2(p, Vector2(TILE, TILE)), UI.INK, false, 4.0)
