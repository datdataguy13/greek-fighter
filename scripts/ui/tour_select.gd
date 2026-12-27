class_name TourSelectScreen
extends Node2D

# Who's in the tournament: up to 4 players, all choosing at once from the
# fighter grid. Pressing OK on a controller (or on a side of the keyboard)
# joins as that controller's player, and it stays theirs for the whole
# tournament: controller 3 is always PLAYER 3. Once everyone who joined is
# ready, OK goes on to TournamentScreen, where the CPU entrants are set up and
# anything here can still be changed.

const PANEL := Rect2(20, 84, 298, 384)   # the first player's; the rest follow to the right
const PANEL_STEP := 314.0
const FEET_Y := 420.0

var game: Game
var defs: Array = []
var cols := 9
var state := ["out", "out", "out", "out"]   # then "pick", "dress" and "ready"
var cur := [0, 0, 0, 0]
var costume := [0, 0, 0, 0]
var locked_note := 0
var level_flash := 0.0
var time := 0.0
var tick := 0
var rng := RandomNumberGenerator.new()
var fighters: Array[Layer] = []
var painted_key := ["", "", "", ""]
var front: Layer


func _ready() -> void:
	rng.randomize()
	Music.play("select")
	defs = Roster.all() + Progress.guests().map(func(id: String) -> Dictionary: return Roster.get_def(id))
	cols = maxi(9, ceili((defs.size() + 1) / 2.0))
	cur = [0, cols - 1, cols, defs.size() - 1]
	_recall()
	Layer.add(self, 0, _paint_backdrop)
	for i in Tournament.PADS:
		# Clipped, so a long spear stays in its own panel.
		var frame := Control.new()
		frame.clip_contents = true
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.position = _panel(i).position
		frame.size = PANEL.size
		add_child(frame)
		fighters.append(Layer.add(frame, 0, _paint_fighter.bind(i)))
	for k in defs.size():
		var p := Portrait.new()
		p.size = Vector2(SelectScreen.TILE, SelectScreen.TILE)
		p.position = _tile_pos(k)
		p.zoom = 1.3
		var open := Progress.fighter_unlocked(defs[k]["id"])
		p.bg = Color("3a4468") if open else Color("23283c")
		p.mark = "" if open else "?"
		p.set_look(defs[k]["look"] if open else {})
		add_child(p)
	front = Layer.add(self, 0, _paint_front)
	Input.joy_connection_changed.connect(_on_pad)


# The players from the last time round: still ready when coming back from the
# tournament's own screen, otherwise just where their cursors were.
func _recall() -> void:
	var back: bool = game.session.get("tour_back", false)
	game.session.erase("tour_back")
	if not game.session.has("tour_setup"):
		return
	var setup: Dictionary = game.session["tour_setup"]
	var choices := TournamentScreen.choice_list()
	var slots: Array = setup["slots"].slice(0, setup["count"])
	var pads := Tournament.assign_pads(slots)
	for k in slots.size():
		var pad: int = pads[k]
		if pad < 0:
			continue
		var id: String = choices[slots[k]["pick"] % choices.size()]
		cur[pad] = defs.size()   # RANDOM
		for d in defs.size():
			if defs[d]["id"] == id:
				cur[pad] = d
		if back:
			var c: int = slots[k].get("costume", 0)
			state[pad] = "ready"
			costume[pad] = c if id != "random" and Progress.costume_unlocked(id, c) else 0


# A controller that's unplugged takes its player with it (players 1 and 2
# still have the keyboard).
func _on_pad(device: int, connected: bool) -> void:
	if not connected and device >= 2 and device < Tournament.PADS:
		state[device] = "out"


func _panel(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(i * PANEL_STEP, 0), PANEL.size)


func _tile_pos(k: int) -> Vector2:
	var step := SelectScreen.TILE + SelectScreen.GAP
	var x0 := (UI.W - (cols * step - SelectScreen.GAP)) * 0.5
	return Vector2(x0 + (k % cols) * step, SelectScreen.GRID_Y + (k / cols) * step)


func _count(what: String) -> int:
	return state.count(what)


func _everyone_ready() -> bool:
	return _count("ready") > 0 and _count("ready") + _count("out") == state.size()


func _open(k: int) -> bool:
	return k < defs.size() and Progress.fighter_unlocked(defs[k]["id"])


# --- input -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	time += delta
	tick += 1
	locked_note = maxi(0, locked_note - 1)
	level_flash = maxf(0.0, level_flash - delta * 2.5)
	_taps()
	for i in Tournament.PADS:
		if Controls.just(i, "s"):
			var idx := posmod(int(game.session["level_idx"]) + 1, Game.LEVELS.size())
			game.session["level_idx"] = idx
			game.session["level"] = Game.LEVELS[idx][1]
			level_flash = 1.0
			Sfx.play("move")
	var all_ready := _everyone_ready()   # before this tick's presses
	var nobody := _count("out") == state.size()
	for i in Tournament.PADS:
		var ok := Controls.confirm(i)
		var back := Controls.back(i)
		var d := Controls.menu_dir(i)
		match state[i]:
			"out":
				if ok:
					state[i] = "pick"
					Sfx.play("gong", -10.0, 1.0 + i * 0.12)
				elif back and nobody:
					Sfx.play("back")
					game.goto("title")
					return
			"pick":
				if d != Vector2i.ZERO:
					var col := posmod(cur[i] % cols + d.x, cols)
					var row := posmod(cur[i] / cols + d.y, 2)
					cur[i] = mini(row * cols + col, defs.size())
					Sfx.play("move")
				if ok:
					_choose(i)
				elif back:
					state[i] = "out"
					Sfx.play("back")
			"dress":
				if d.x != 0:
					costume[i] = _free_costume(i, costume[i] + d.x, d.x)
					Sfx.play("move")
				if ok:
					# Someone else may have locked in the same outfit meanwhile.
					costume[i] = _free_costume(i, costume[i], 1)
					state[i] = "ready"
					Sfx.play("ok")
				elif back:
					state[i] = "pick"
					Sfx.play("back")
			"ready":
				if ok and all_ready and _everyone_ready():
					_go_on()
					return
				elif back:
					state[i] = "pick"
					Sfx.play("back")
	_update_fighters()
	front.queue_redraw()


# A finger is player 1: tap to join, then a fighter, again to pick them.
func _taps() -> void:
	if not Touch.tapped():
		return
	if state[0] in ["out", "ready"]:
		if state[0] == "out" or _everyone_ready():
			Touch.pick()
		return
	for k in defs.size() + 1:
		var step := SelectScreen.TILE + SelectScreen.GAP
		if Touch.tap_in(Rect2(_tile_pos(k), Vector2(step, step))):
			if k == cur[0]:
				Touch.pick()
			elif state[0] == "pick":
				cur[0] = k
				Sfx.play("move")


func _choose(i: int) -> void:
	if cur[i] == defs.size():
		# RANDOM: the Fates choose the fighter and the outfit.
		var open := range(defs.size()).filter(_open)
		cur[i] = open[rng.randi() % open.size()]
		costume[i] = _free_costume(i, rng.randi() % Looks.free_outfits(defs[cur[i]]["id"]), 1)
		state[i] = "ready"
		Sfx.play("ok")
	elif _open(cur[i]):
		costume[i] = _free_costume(i, 0, 1)
		state[i] = "dress"
		Sfx.play("ok")
	else:
		locked_note = 150
		Sfx.play("back")


# Costume `c` or the next one along that's been earned and that no other
# ready player is wearing on the same fighter.
func _free_costume(i: int, c: int, step: int) -> int:
	var id: String = defs[cur[i]]["id"]
	var n := Looks.outfits(id)
	for tries in n:
		c = posmod(c, n)
		var taken := false
		for j in Tournament.PADS:
			taken = taken or (j != i and state[j] == "ready" and cur[j] == cur[i] and costume[j] == c)
		if not taken and Progress.costume_unlocked(id, c):
			return c
		c += step
	return 0


# The players become the first entrants; the CPU ones set up before stay.
func _go_on() -> void:
	var setup := TournamentScreen.setup_for(game.session)
	var choices := TournamentScreen.choice_list()
	var slots: Array = []
	for i in Tournament.PADS:
		if state[i] == "ready":
			var id: String = defs[cur[i]]["id"] if cur[i] < defs.size() else "random"
			slots.append({"cpu": false, "pick": maxi(0, choices.find(id)), "costume": costume[i], "pad": i})
	var humans := slots.size()
	for slot: Dictionary in setup["slots"]:
		if slot["cpu"] and slots.size() < Tournament.MAX:
			slots.append(slot)
	while slots.size() < Tournament.MAX:
		slots.append({"cpu": true, "pick": 0, "costume": 0})
	setup["slots"] = slots
	setup["count"] = clampi(maxi(setup["count"], humans), Tournament.MIN, Tournament.MAX)
	game.session["tour_picked"] = true
	Sfx.play("ok")
	game.goto("tournament")


# --- drawing -----------------------------------------------------------------

func _update_fighters() -> void:
	for i in Tournament.PADS:
		var key := "%s %s %s" % [state[i], cur[i], costume[i]]
		# Phones and the Pi repaint one fighter a frame, in turn.
		if key != painted_key[i] or (state[i] != "out" and (UI.AA or tick % 4 == i)):
			painted_key[i] = key
			fighters[i].queue_redraw()


func _paint_fighter(ci: CanvasItem, i: int) -> void:
	if state[i] == "out":
		return
	var hidden := not _open(cur[i])
	var def: Dictionary = defs[int(time * 7.0 + i * 6) % (Roster.all().size() - Progress.SECRET.size())] if hidden else defs[cur[i]]
	var look := Looks.dress(def["id"], 0 if hidden or state[i] == "pick" else costume[i])
	var s: float = look.get("scale", 1.0) * 0.88
	if look.has("beast"):
		s *= 0.6
	var xf := Transform2D(0.0, Vector2(s, s), 0.0, Vector2(PANEL.size.x * 0.5 - 14.0, FEET_Y - PANEL.position.y))
	var opts := {"time": time}
	if hidden:
		opts = {"time": time, "flash": 1.0, "flash_col": Color("120e20")}
	Rig.draw_shadow(ci, xf.origin, 0.0, s)
	Rig.draw(ci, xf, look, Poses.pose(def.get("win", "win")) if state[i] == "ready" else Poses.idle(time + i), opts)


func _paint_backdrop(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color("1c2340"))
	UI.halftone(ci, Rect2(0, 0, UI.W, UI.H), Color(1, 1, 1, 0.05), 30.0)
	UI.text(ci, Vector2(24, 60), "TOURNAMENT", 54, UI.GOLD)
	UI.text(ci, Vector2(24 + UI.width("TOURNAMENT", 54) + 28, 58), "CHOOSE YOUR FIGHTERS", 34, UI.CREAM)
	for i in Tournament.PADS:
		UI.panel(ci, _panel(i), UI.PLAYER_COL[i].darkened(0.62))
	var p := _tile_pos(defs.size())
	var tile := Vector2(SelectScreen.TILE, SelectScreen.TILE)
	ci.draw_rect(Rect2(p, tile), Color("23283c"))
	UI.text(ci, p + Vector2(0, 66), "?", 64, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, tile.x)
	UI.text(ci, p + Vector2(0, 90), "RANDOM", 18, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, tile.x, 3)
	ci.draw_rect(Rect2(p, tile), UI.INK, false, 4.0)


func _paint_front(ci: CanvasItem) -> void:
	for i in Tournament.PADS:
		_paint_panel(ci, i)
	# Each player's frame on their tile, one inside the other where they share it.
	for i in Tournament.PADS:
		if state[i] == "out":
			continue
		var p := _tile_pos(cur[i])
		var depth := 0
		for j in i:
			depth += int(state[j] != "out" and cur[j] == cur[i])
		var grow := 6.0 - depth * 6.0
		ci.draw_rect(Rect2(p, Vector2(SelectScreen.TILE, SelectScreen.TILE)).grow(grow), UI.PLAYER_COL[i], false, 5.0)
		var tag := p + Vector2(4 + (i % 2) * 58, 22 + (i / 2) * 66)
		UI.text(ci, tag, "P%d" % (i + 1), 22, UI.PLAYER_COL[i].lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	SelectScreen.draw_level(ci, game.session["level_idx"], level_flash)
	if _everyone_ready():
		var r := Rect2(290, 556, 700, 74)
		UI.panel(ci, r, Color("2a1a10"), UI.GOLD)
		var who := maxi(0, state.find("ready"))
		UI.text(ci, Vector2(r.position.x, 604), "%s  =  ON TO THE TOURNAMENT" % Controls.ok_name(who), 38, UI.GOLD.lerp(Color.WHITE, 0.3 + 0.3 * sin(time * 6.0)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var hint := "PICK A FIGHTER WITH YOUR OWN CONTROLLER.  IT STAYS YOURS FOR THE WHOLE TOURNAMENT."
	if locked_note > 0:
		hint = "THAT FIGHTER IS LOCKED.  SEE THE HALL OF HEROES FOR HOW TO UNLOCK THEM."
	elif _everyone_ready():
		hint = "ANYONE ELSE CAN STILL JOIN.  THE CPU FIGHTERS COME NEXT."
	UI.centered(ci, 712, hint, 20, Color("9aa4c0"))


func _paint_panel(ci: CanvasItem, i: int) -> void:
	var r := _panel(i)
	var x := r.position.x
	var w := r.size.x
	var mid := HORIZONTAL_ALIGNMENT_CENTER
	var col: Color = UI.PLAYER_COL[i]
	ci.draw_rect(r, col if state[i] != "out" else UI.INK, false, 5.0)
	UI.text(ci, Vector2(x + 12, 118), "PLAYER %d" % (i + 1), 30, col.lightened(0.45))
	UI.text(ci, Vector2(x, 114), Controls.device_name(i), 16, Color("c8d0e8"), HORIZONTAL_ALIGNMENT_RIGHT, w - 12, 3)
	if state[i] == "out":
		var ok := Controls.ok_name(i)
		if ok == "":
			UI.text(ci, Vector2(x, 290), "PLUG IN A CONTROLLER", 24, Color("7a84a0"), mid, w)
		else:
			UI.text(ci, Vector2(x, 270), "PRESS  %s" % ok, 40, UI.CREAM.lerp(col, 0.3 + 0.3 * sin(time * 4.0)), mid, w)
			UI.text(ci, Vector2(x, 308), "TO JOIN", 28, UI.CREAM, mid, w)
		return
	var name := "RANDOM"
	if cur[i] < defs.size():
		name = String(defs[cur[i]]["name"]).to_upper() if _open(cur[i]) else "LOCKED"
	UI.text(ci, Vector2(x, 156), name, 36, UI.CREAM, mid, w)
	if state[i] == "pick":
		return
	var outfit := Looks.costume_name(defs[cur[i]]["id"], costume[i]).to_upper()
	if state[i] == "dress":
		outfit = "<  %s  >" % outfit
	var fs := 24
	while fs > 14 and UI.width(outfit, fs) > w - 24.0:
		fs -= 1
	UI.text(ci, Vector2(x, 456), outfit, fs, UI.GOLD if state[i] == "dress" else Color("e8e0d0"), mid, w)
	if state[i] == "ready":
		UI.text(ci, Vector2(x, 428), "READY!", 38, UI.GOLD, mid, w)
