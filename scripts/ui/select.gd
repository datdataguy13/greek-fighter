class_name SelectScreen
extends Node2D

# Fighter select. In 2-player mode each player moves their own cursor; against
# the CPU, player 1 picks both fighters one after the other. Choosing a
# fighter then opens their wardrobe: left and right flick through their
# three costumes on the big preview, and a second press locks it in. The
# last tile is RANDOM: it picks a fighter and a costume when it is chosen.

const TILE := 96.0
const GAP := 12.0    # less once the grid fills up (gap_for)
const GRID_Y := 486.0

var game: Game
var defs: Array = []
var cols := 9        # one more once a guest has been invited (Guests)
var cur := [0, 8]
var locked := [false, false]
var dressing := [false, false]   # choosing a costume for the fighter under the cursor
var costume := [0, 0]
var time := 0.0
var done_t := 0
var tiles: Array[Portrait] = []
var story := false
var solo := false     # story and the labours: player 1 picks only their own fighter
var labours := false
var locked_note := 0  # frames left showing why a fighter can't be picked
var level_flash := 0.0   # the difficulty badge lights up when it changes
var rng := RandomNumberGenerator.new()
var tick := 0

# The Pi build paints the background once onto a Layer and each player's
# fighter on its own Layer, repainted every third frame in turn or at once
# when the pick changes (see VersusScreen).
var layered := not UI.AA
var pick_layers: Array[Layer] = []
var painted_key := ["", ""]


func _ready() -> void:
	story = game.session["mode"] == "story"
	defs = Roster.all()
	if not story:
		defs = defs + Progress.guests().map(func(id: String) -> Dictionary: return Roster.get_def(id))
	cols = maxi(9, ceili((defs.size() + 1) / 2.0))
	rng.randomize()
	labours = game.session["mode"] == "labours"
	solo = story or labours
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
		var open := Progress.fighter_unlocked(defs[k]["id"])
		p.set_look(defs[k]["look"] if open else {})
		if not open:
			p.bg = Color("23283c")
			p.mark = "?"
		add_child(p)
		tiles.append(p)
	if layered:
		Layer.add(self, -5, _paint_backdrop)
		for i in 2:
			pick_layers.append(Layer.add(self, -3, _paint_pick.bind(i, Transform2D.IDENTITY)))
		_place_layers()


func _tile_pos(k: int) -> Vector2:
	return tile_pos(k, cols)


static func gap_for(n: int) -> float:
	return minf(GAP, (UI.W - 40.0 - n * TILE) / (n - 1))


static func tile_pos(k: int, n: int) -> Vector2:
	var step := TILE + gap_for(n)
	return Vector2((UI.W - (n * step - gap_for(n))) * 0.5 + (k % n) * step, GRID_Y + (k / n) * (TILE + GAP))


# Which controller drives each cursor right now (-1 = nobody yet).
func _driver(i: int) -> int:
	if game.session["mode"] == "2p":
		return i
	if i == 0:
		return 0
	if solo:
		return -1
	return 0 if locked[0] else -1


func _physics_process(delta: float) -> void:
	time += delta
	locked_note = maxi(0, locked_note - 1)
	if locked[0] and (locked[1] or solo):
		done_t += 1
		if done_t > 40:
			game.session["ids"] = [defs[cur[0]]["id"], defs[cur[1]]["id"]]
			game.session["costumes"] = costume.duplicate()
			if story:
				var rng := RandomNumberGenerator.new()
				rng.randomize()
				Story.begin(game.session, rng)
				game.goto("story_intro")
			elif labours:
				game.session.erase("labour")
				Labours.begin(game.session, 0)
				game.goto("labours")
			else:
				game.goto("stage")
		_place_layers()
		queue_redraw()
		return
	# SPECIAL changes how hard the CPU fights, from either controller.
	if _vs_cpu() and (Controls.just(0, "s") or Controls.just(1, "s")):
		var idx := posmod(int(game.session["level_idx"]) + 1, Game.LEVELS.size())
		game.session["level_idx"] = idx
		game.session["level"] = Game.LEVELS[idx][1]
		level_flash = 1.0
		Sfx.play("move")
	level_flash = maxf(0.0, level_flash - delta * 2.5)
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
		# A tap shows a fighter, the next picks them, and one more their outfit.
		if i == 0 or game.session["mode"] != "2p":
			for k in defs.size() + 1:
				if Touch.tap_in(Rect2(_tile_pos(k), Vector2(TILE + gap_for(cols), TILE + GAP))):
					if k == cur[i]:
						Touch.pick()
					elif not dressing[i]:
						cur[i] = k
						Sfx.play("move")
		if dressing[i]:
			var dx := Controls.menu_dir(pad).x
			if dx != 0:
				costume[i] = _free_costume(i, costume[i] + dx, dx)
				Sfx.play("move")
			if Controls.confirm(pad):
				dressing[i] = false
				locked[i] = true
				Sfx.play("ok")
				if game.session["mode"] != "2p":
					break
			elif Controls.back(pad):
				dressing[i] = false
				Sfx.play("back")
			continue
		var d := Controls.menu_dir(pad)
		if d != Vector2i.ZERO:
			var col := posmod(cur[i] % cols + d.x, cols)
			var row := posmod(cur[i] / cols + d.y, 2)
			cur[i] = mini(row * cols + col, defs.size())  # defs.size() is RANDOM
			Sfx.play("move")
		if Controls.confirm(pad):
			Sfx.play("ok")
			if cur[i] < defs.size() and not Progress.fighter_unlocked(defs[cur[i]]["id"]):
				Sfx.play("back")
				locked_note = 150
				continue
			if cur[i] == defs.size():
				# RANDOM leaves the outfit to the Fates as well.
				var open := []
				for k in defs.size():
					if Progress.fighter_unlocked(defs[k]["id"]):
						open.append(k)
				cur[i] = open[rng.randi() % open.size()]
				costume[i] = _free_costume(i, rng.randi() % Looks.free_outfits(defs[cur[i]]["id"]), 1)
				locked[i] = true
				if game.session["mode"] != "2p":
					break
			else:
				costume[i] = _free_costume(i, 0, 1)
				dressing[i] = true
		elif Controls.back(pad):
			if game.session["mode"] != "2p" and i == 1:
				locked[0] = false
			else:
				game.goto("title")
			Sfx.play("back")
			return
	_place_layers()
	queue_redraw()


# Costume `c` (wrapped around), or the next one along in direction `step`
# if it hasn't been earned yet (Progress), or if the other side has already
# locked in the same fighter in it, so a mirror match never has two
# identical fighters.
# Whether there's a CPU to set the difficulty for (everything but 2 player versus).
func _vs_cpu() -> bool:
	return game.session["mode"] != "2p"


# The CPU's difficulty, top right, and which button changes it.
static func draw_level(ci: CanvasItem, idx: int, flash: float) -> void:
	var name: String = Game.LEVELS[idx][0]
	var col: Color = [Color("8ad06a"), UI.GOLD, Color("ff6a4a")][idx]
	var r := Rect2(UI.W - 214, 14, 196, 58)
	ci.draw_rect(r, Color(0.06, 0.05, 0.1, 0.75))
	ci.draw_rect(r, col.lerp(Color.WHITE, flash * 0.6), false, 3.0 + flash * 3.0)
	UI.text(ci, Vector2(r.position.x, 38), "CPU: " + name, 26, col.lerp(Color.WHITE, flash), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 4)
	UI.text(ci, Vector2(r.position.x, 62), "SPECIAL = CHANGE" if Touch.active else "SPECIAL  %s  = CHANGE" % Controls.attack_label(0, "s"), 16, Color("c8d0e8"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 2)


func _free_costume(i: int, c: int, step: int) -> int:
	var j := 1 - i
	var id: String = defs[cur[i]]["id"] if cur[i] < defs.size() else ""
	var n := Looks.outfits(id) if id != "" else Looks.ALL_COSTUMES
	for tries in n:
		c = posmod(c, n)
		var taken: bool = locked[j] and cur[j] == cur[i] and costume[j] == c
		if not taken and (id == "" or Progress.costume_unlocked(id, c)):
			return c
		c += step
	return 0


# Which fighter each side shows (on the RANDOM tile, a dark silhouette that
# flicks through the roster) and in what, and whether it shows at all yet.
func _pick(i: int) -> Dictionary:
	var rnd: bool = cur[i] == defs.size() or not Progress.fighter_unlocked(defs[cur[i]]["id"])
	var def: Dictionary = defs[int(time * 7.0 + i * 6) % (Roster.all().size() - Progress.SECRET.size())] if rnd else defs[cur[i]]
	var c: int = costume[i] if (dressing[i] or locked[i]) and not rnd else 0
	return {"def": def, "rnd": rnd, "costume": c, "look": Looks.dress(def["id"], c),
		"active": _driver(i) >= 0 or locked[i] or dressing[i]}


func _pick_xf(i: int) -> Transform2D:
	var look: Dictionary = _pick(i)["def"]["look"]
	var s: float = look.get("scale", 1.0) * 1.12
	if look.has("beast"):
		s *= 0.68   # a long body, kept clear of the words beside it
	return Transform2D(0.0, Vector2(s if i == 0 else -s, s), 0.0, Vector2(150.0 if i == 0 else UI.W - 150.0, 440))


func _place_layers() -> void:
	tick += 1
	if not layered:
		return
	for i in 2:
		var pk := _pick(i)
		var key := "%s %s %s %s %s" % [pk["def"]["id"], pk["costume"], pk["rnd"], pk["active"], locked[i]]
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
	var pose := Poses.pose(pk["def"].get("win", "win")) if locked[i] else Poses.idle(time + i)
	Rig.draw_shadow(ci, xf.origin, 0.0, absf(xf.x.x))
	Rig.draw(ci, xf, pk["look"], pose, opts)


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
		elif game.session["mode"] == "training" and i == 1:
			who = "DUMMY"
		if labours and i == 1:
			UI.text(self, Vector2(tx, 128), "THE LABOURS", 30, UI.GOLD, align, 330)
			UI.text(self, Vector2(tx, 196), "OF HERACLES", 58, UI.CREAM, align, 330)
			var yl := 236.0
			for line in ["Twelve challenge fights, each with", "a twist: a lion no blade can cut,", "a Hydra that heals, a floor that", "floods, a bull that charges...",
					"", "Pick the hero to take them on."]:
				UI.text(self, Vector2(tx, yl), line, 22, Color("e8e0d0"), align, 330, 2)
				yl += 26.0
			UI.text(self, Vector2(tx, yl + 20.0), "FINISH ALL TWELVE. THEN BEWARE.", 20, Color("ff9a5a"), align, 330, 2)
			continue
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
		if rnd and cur[i] < defs.size():
			var sid: String = defs[cur[i]]["id"]
			UI.text(self, Vector2(tx, 188), "LOCKED", 66, Color("9aa4c0"), align, 330)
			UI.text(self, Vector2(tx, 220), "A SECRET FIGHTER", 24, UI.GOLD, align, 330, 3)
			var yy3 := 276.0
			for line in UI.wrap(Progress.unlock_hint(sid) + ".", 19, 330.0):
				UI.text(self, Vector2(tx, yy3), line, 19, Color("e8e0d0"), align, 330, 2)
				yy3 += 22.0
			UI.text(self, Vector2(tx, 380), "?", 90, UI.GOLD, align, 330)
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
		if dressing[i] or locked[i]:
			_draw_wardrobe(i, def, tx, yy, align)
		else:
			_draw_stats(i, def, tx, yy, left, align)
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
	var hint := "%s = SELECT      %s = BACK" % [Controls.ok_label(), Controls.back_label()]
	if locked_note > 0:
		hint = "THAT FIGHTER IS LOCKED.  SEE THE HALL OF HEROES FOR HOW TO UNLOCK THEM."
	if dressing[0] or dressing[1]:
		hint = "LEFT / RIGHT = OUTFIT      %s = SELECT      %s = BACK" % [Controls.ok_label(), Controls.back_label()]
	UI.centered(self, 712, hint, 20, Color("9aa4c0"))
	if _vs_cpu():
		draw_level(self, game.session["level_idx"], level_flash)


func _draw_stats(i: int, def: Dictionary, tx: float, yy: float, left: bool, align: HorizontalAlignment) -> void:
	for st in _stat(def):
		var bx := tx + 86.0 if left else tx + 330.0 - 86.0 - 150.0
		UI.text(self, Vector2(tx, yy + 12), st[0], 18, Color("c8d0e8"), align, 330, 2)
		draw_rect(Rect2(bx - 2, yy - 2, 154, 16), UI.INK)
		draw_rect(Rect2(bx, yy, 150, 12), Color("23283c"))
		draw_rect(Rect2(bx, yy, 150.0 * clampf(st[1], 0.08, 1.0), 12), UI.P_COL[i].lightened(0.2))
		yy += 22.0


# The costume being chosen: its name between arrows, and a pip for each of
# the fighter's costumes with the current one lit.
func _draw_wardrobe(i: int, def: Dictionary, tx: float, yy: float, align: HorizontalAlignment) -> void:
	var c: int = costume[i]
	UI.text(self, Vector2(tx, yy + 14), "OUTFIT", 18, Color("c8d0e8"), align, 330, 2)
	var name := Looks.costume_name(def["id"], c).to_upper()
	if dressing[i]:
		name = "<  %s  >" % name
	var fs := 30
	while fs > 18 and UI.width(name, fs) > 330.0:
		fs -= 2
	UI.text(self, Vector2(tx, yy + 50), name, fs, UI.CREAM, align, 330, 4)
	var n := Looks.outfits(def["id"])
	var x0 := tx if align == HORIZONTAL_ALIGNMENT_LEFT else tx + 330.0 - (n * 22.0 - 8.0)
	var earned := 0
	for k in n:
		var r := Rect2(x0 + k * 22.0, yy + 64, 14, 14)
		var open := Progress.costume_unlocked(def["id"], k)
		earned += int(open and k >= Looks.COSTUME_COUNT)
		var fill: Color = UI.P_COL[i].lightened(0.3) if k == c else (Color("23283c") if open else Color("0e1018"))
		if k >= Looks.COSTUME_COUNT and k != c and open:
			fill = Color("8a6a2a") if k == Progress.GILDED else Color("8a8a8a")
		draw_rect(r, fill)
		draw_rect(r, UI.INK, false, 3.0)
	if dressing[i] and earned < n - Looks.COSTUME_COUNT:
		UI.text(self, Vector2(tx, yy + 100), "MORE OUTFITS TO EARN: SEE THE HALL OF HEROES", 15, Color("9aa4c0"), align, 330, 2)


func _draw_random_tile(ci: CanvasItem) -> void:
	var p := _tile_pos(defs.size())
	ci.draw_rect(Rect2(p, Vector2(TILE, TILE)), Color("23283c"))
	UI.halftone(ci, Rect2(p, Vector2(TILE, TILE)), Color(1, 1, 1, 0.10), 16.0)
	UI.text(ci, p + Vector2(0, 66), "?", 64, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, TILE)
	UI.text(ci, p + Vector2(0, 90), "RANDOM", 18, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, TILE, 3)
	ci.draw_rect(Rect2(p, Vector2(TILE, TILE)), UI.INK, false, 4.0)
