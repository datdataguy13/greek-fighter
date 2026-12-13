class_name TournamentScreen
extends Node2D

# Tournament mode: set up 3 to 8 entrants (each a human or the CPU, each with
# a fighter and an outfit) and how hard the CPU fights, then play through the
# bracket. Up to 4 humans each keep their own controller; past that they pass
# controllers 1 and 2 around. Human matches are fought as
# usual; CPU-only matches can be watched or decided at once ("simulated":
# played out in the background at full speed). See Tournament for the rules.

const ROW_Y := 170.0
const ROW_H := 40.0
const FIRST := 2   # the first entrant's row, after ENTRANTS and CPU LEVEL
const SIM_BUDGET_US := 8000   # time spent per frame playing out a simulated match

var game: Game
var time := 0.0
var phase := "setup"   # setup, bracket, simulating, champion
var sel := 0
var choices: Array = []          # "random" and every fighter that's unlocked
var setup: Dictionary
var slots: Array[Portrait] = []
var rng := RandomNumberGenerator.new()
var note := ""                   # who just went through, after a simulated match
var note_t := 0
var sim: FightSim
var sim_cpus: Array = []
var champ_drawn := false


func _ready() -> void:
	rng.randomize()
	Music.play("select")
	choices = ["random"]
	for id: String in Looks.ORDER:
		if Progress.fighter_unlocked(id):
			choices.append(id)
	var s: Dictionary = game.session
	if not s.has("tour_setup"):
		var picks := []
		for k in Tournament.MAX:
			picks.append({"cpu": k >= 2, "pick": 0, "costume": 0})
		s["tour_setup"] = {"count": 4, "slots": picks}
	setup = s["tour_setup"]
	Layer.add(self, -5, _paint_backdrop)
	if s.has("tournament") and s["mode"] == "tournament":
		phase = "champion" if Tournament.next_match(s["tournament"]).is_empty() else "bracket"
		if phase == "champion":
			_crown()
	else:
		s.erase("tournament")
	for k in Tournament.MAX:
		var p := Portrait.new()
		p.size = Vector2(40, 40)
		p.position = Vector2(1010, ROW_Y + (k + FIRST) * ROW_H - 31)
		p.zoom = 0.6
		p.border_w = 3.0
		p.flip = true
		p.mark = "?"
		add_child(p)
		slots.append(p)
	_refresh_portraits()


func _paint_backdrop(ci: CanvasItem) -> void:
	StageArt.draw(ci, "olympia", 500.0, 0.0)
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.04, 0.03, 0.1, 0.78))
	UI.halftone(ci, Rect2(0, 0, UI.W, UI.H), Color(1, 1, 1, 0.04), 30.0)


func _refresh_portraits() -> void:
	for k in slots.size():
		var show: bool = phase == "setup" and k < setup["count"]
		slots[k].visible = show
		if show:
			var id: String = choices[setup["slots"][k]["pick"] % choices.size()]
			slots[k].set_look({} if id == "random" else Looks.dress(id, _costume(setup["slots"][k], id)))
			slots[k].bg = UI.P_COL[1].darkened(0.4) if setup["slots"][k]["cpu"] else UI.P_COL[0].darkened(0.35)


func _physics_process(delta: float) -> void:
	time += delta
	note_t = maxi(0, note_t - 1)
	match phase:
		"setup":
			_setup_input()
		"bracket":
			_bracket_input()
		"simulating":
			_simulate()
		"champion":
			_champion_input()
	queue_redraw()


# --- setup -----------------------------------------------------------------

func _rows() -> int:
	return setup["count"] + FIRST + 2   # ENTRANTS, CPU LEVEL, each entrant, START, BACK


# The entrant on row `sel`, or {} on the other rows.
func _slot_at(row: int) -> Dictionary:
	var k := row - FIRST
	return setup["slots"][k] if k >= 0 and k < setup["count"] else {}


# The outfit a slot will wear: the one picked, if this fighter has it.
func _costume(slot: Dictionary, id: String) -> int:
	var c: int = slot.get("costume", 0)
	return c if c < Looks.ALL_COSTUMES and Progress.costume_unlocked(id, c) else 0


# The slot's next outfit that's open for its fighter, `step` along.
func _next_costume(slot: Dictionary, id: String, step: int) -> int:
	var c := _costume(slot, id)
	for k in Looks.ALL_COSTUMES:
		c = posmod(c + step, Looks.ALL_COSTUMES)
		if Progress.costume_unlocked(id, c):
			return c
	return 0


func _setup_input() -> void:
	var d := Controls.menu_dir()
	var n: int = setup["count"]
	var slot := _slot_at(sel)
	if d.y != 0:
		sel = posmod(sel + d.y, _rows())
		Sfx.play("move")
	if d.x != 0:
		if sel == 0:
			setup["count"] = clampi(n + d.x, Tournament.MIN, Tournament.MAX)
			Sfx.play("move")
		elif sel == 1:
			var idx := posmod(int(game.session["level_idx"]) + d.x, Game.LEVELS.size())
			game.session["level_idx"] = idx
			game.session["level"] = Game.LEVELS[idx][1]
			Sfx.play("move")
		elif not slot.is_empty():
			slot["pick"] = posmod(slot["pick"] + d.x, choices.size())
			Sfx.play("move")
		_refresh_portraits()
	# Special: the next outfit (any player's Special button or key).
	if not slot.is_empty() and (Controls.just(0, "s") or Controls.just(1, "s")):
		var id: String = choices[slot["pick"] % choices.size()]
		if id != "random":
			slot["costume"] = _next_costume(slot, id, 1)
			Sfx.play("move")
			_refresh_portraits()
	if Controls.confirm():
		if not slot.is_empty():
			slot["cpu"] = not slot["cpu"]
			Sfx.play("ok")
			_refresh_portraits()
		elif sel == n + FIRST:
			Sfx.play("ok")
			_begin()
		elif sel == n + FIRST + 1:
			Sfx.play("back")
			game.goto("title")
	elif Controls.back():
		Sfx.play("back")
		game.goto("title")


# Draws the bracket: random fighters are picked now, and the Fates shuffle
# the order.
func _begin() -> void:
	var entrants: Array = []
	var humans := 0
	var used_names := {}
	var total_humans := _humans()
	for k in setup["count"]:
		var slot: Dictionary = setup["slots"][k]
		var id: String = choices[slot["pick"] % choices.size()]
		var costume := _costume(slot, id)
		if id == "random":
			id = choices[1 + rng.randi() % (choices.size() - 1)]
			costume = rng.randi() % Looks.COSTUME_COUNT
		var name := ""
		var pad := -1
		if slot["cpu"]:
			name = Roster.get_def(id)["name"]
			used_names[name] = used_names.get(name, 0) + 1
			if used_names[name] > 1:
				name += " " + ["", "", "II", "III", "IV", "V", "VI", "VII", "VIII"][used_names[name]]
		else:
			humans += 1
			name = "Player %d" % humans
			pad = Tournament.pad_for(humans - 1, total_humans)
		entrants.append({"name": name, "cpu": slot["cpu"], "id": id, "costume": costume, "pad": pad})
	for i in range(entrants.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Dictionary = entrants[i]
		entrants[i] = entrants[j]
		entrants[j] = tmp
	game.session["tournament"] = Tournament.make(entrants)
	game.session["mode"] = "tournament"
	phase = "bracket"
	sel = 0
	_refresh_portraits()
	Sfx.play("gong", -6.0)


# --- the bracket -------------------------------------------------------------

func _bracket_items() -> Array:
	var t: Dictionary = game.session["tournament"]
	var rm := Tournament.next_match(t)
	if rm.is_empty():
		return []
	var mt: Array = t["rounds"][rm[0]][rm[1]]
	var all_cpu: bool = t["entrants"][mt[0]]["cpu"] and t["entrants"][mt[1]]["cpu"]
	return ["WATCH", "SIMULATE", "QUIT TOURNAMENT"] if all_cpu else ["FIGHT!", "QUIT TOURNAMENT"]


func _bracket_input() -> void:
	var items := _bracket_items()
	var d := Controls.menu_dir()
	if d.y != 0 or d.x != 0:
		sel = posmod(sel + d.y + d.x, items.size())
		Sfx.play("move")
	if not Controls.confirm():
		return
	Sfx.play("ok")
	var s: Dictionary = game.session
	var rm := Tournament.next_match(s["tournament"])
	match items[sel]:
		"FIGHT!", "WATCH":
			Tournament.start_match(s, rm)
			s["stage"] = StageArt.LIST[rng.randi() % StageArt.LIST.size()]["id"]
			game.goto("fight")
		"SIMULATE":
			Tournament.start_match(s, rm)
			_start_sim()
		"QUIT TOURNAMENT":
			s.erase("tournament")
			game.goto("title")


func _start_sim() -> void:
	var s: Dictionary = game.session
	if sim != null:
		sim.dispose()
	var rules := {"seed": rng.randi(), "stage": StageArt.LIST[rng.randi() % StageArt.LIST.size()]["id"],
		"gods": Progress.option("gods"), "hazards": Progress.option("hazards")}
	sim = FightSim.new(Roster.dressed(s["ids"][0], s["costumes"][0]), Roster.dressed(s["ids"][1], s["costumes"][1]), rules)
	sim_cpus = [Cpu.new(rng.randi(), s["level"]), Cpu.new(rng.randi(), s["level"])]
	phase = "simulating"


# Plays the simulated match on, a slice of time each frame, so a slow
# machine (the Pi) never stalls.
func _simulate() -> void:
	var t0 := Time.get_ticks_usec()
	while sim.phase != FightSim.Phase.OVER and Time.get_ticks_usec() - t0 < SIM_BUDGET_US:
		sim.step(sim_cpus[0].think(sim, 0), sim_cpus[1].think(sim, 1))
	if sim.phase != FightSim.Phase.OVER:
		return
	if sim.match_winner < 0:
		_start_sim()   # a draw: they go again
		return
	var s: Dictionary = game.session
	note = "%s GOES THROUGH!" % String(Tournament.entrant(s, sim.match_winner)["name"]).to_upper()
	note_t = 150
	Tournament.record(s, sim.match_winner)
	sim.dispose()
	sim = null
	Sfx.play("gong", -8.0, 1.2)
	sel = 0
	phase = "bracket"
	if Tournament.next_match(s["tournament"]).is_empty():
		_crown()


func _exit_tree() -> void:
	if sim != null:
		sim.dispose()


# --- the champion ------------------------------------------------------------

func _crown() -> void:
	phase = "champion"
	sel = 0
	var t: Dictionary = game.session["tournament"]
	if t.get("crowned", false):
		return
	t["crowned"] = true
	var w: int = Tournament.champion(t)
	var e: Dictionary = t["entrants"][w]
	if not e["cpu"]:
		Progress.record_champion(e["id"])
	var beaten: Array = []
	for k: int in t["beaten"][w]:
		beaten.append(t["entrants"][k])
	var song := Chronicle.tournament(e["name"], e["id"], beaten, t["entrants"].size())
	Progress.add_chronicle(song["title"], song["lines"])
	game.session["pending_chronicle"] = song
	Music.play("victory")


func _champion_input() -> void:
	var items := ["HEAR THE ODE", "NEW TOURNAMENT", "MAIN MENU"]
	var d := Controls.menu_dir()
	if d.y != 0:
		sel = posmod(sel + d.y, items.size())
		Sfx.play("move")
	if not Controls.confirm():
		return
	Sfx.play("ok")
	match items[sel]:
		"HEAR THE ODE":
			game.session["after_chronicle"] = "tournament"
			game.goto("chronicle")
		"NEW TOURNAMENT":
			game.session.erase("tournament")
			phase = "setup"
			sel = 0
			_refresh_portraits()
			Music.play("select")
		"MAIN MENU":
			game.session.erase("tournament")
			game.goto("title")


# --- drawing -----------------------------------------------------------------

func _draw() -> void:
	match phase:
		"setup":
			_draw_setup()
		"bracket", "simulating":
			_draw_bracket()
		"champion":
			_draw_champion()


func _humans() -> int:
	var n := 0
	for k in setup["count"]:
		n += int(not setup["slots"][k]["cpu"])
	return n


const LEVEL_COLS := [Color("8ad06a"), Color("ffd23f"), Color("ff6a4a")]


func _draw_setup() -> void:
	UI.centered(self, 70, "TOURNAMENT", 76, UI.GOLD)
	var total := _humans()
	var sub := "3 TO 8 FIGHTERS, ONE CROWN OF OLIVE.  EVERY HUMAN KEEPS THEIR OWN CONTROLLER."
	if total > Tournament.PADS:
		sub = "MORE THAN %d HUMANS: PASS CONTROLLERS 1 AND 2 AROUND, LEFT AND RIGHT." % Tournament.PADS
	UI.centered(self, 112, sub, 22, Color("c8d0e8"))
	var n: int = setup["count"]
	_setup_row(0, ROW_Y, "ENTRANTS:   < %d >" % n)
	var lvl: int = game.session["level_idx"]
	_setup_row(1, ROW_Y + ROW_H, "CPU LEVEL:   < %s >" % Game.LEVELS[lvl][0], LEVEL_COLS[lvl])
	var humans := 0
	var cpus := 0
	for k in n:
		var slot: Dictionary = setup["slots"][k]
		var id: String = choices[slot["pick"] % choices.size()]
		var who := ""
		var kind := "CPU"
		if slot["cpu"]:
			cpus += 1
			who = "CPU %d" % cpus
		else:
			humans += 1
			who = "PLAYER %d" % humans
			var pad := Tournament.pad_for(humans - 1, total)
			kind = "CONTROLLER %d" % (pad + 1) if pad >= 0 else "PASS PAD"
		var fighter := "RANDOM" if id == "random" else String(Roster.get_def(id)["name"]).to_upper()
		var outfit := "RANDOM OUTFIT" if id == "random" else Looks.costume_name(id, _costume(slot, id)).to_upper()
		_entrant_row(k + FIRST, ROW_Y + (k + FIRST) * ROW_H, who, kind, fighter, outfit, slot["cpu"])
	_setup_row(n + FIRST, ROW_Y + (n + FIRST) * ROW_H + 14.0, "START TOURNAMENT")
	_setup_row(n + FIRST + 1, ROW_Y + (n + FIRST + 1) * ROW_H + 14.0, "BACK")
	var hint := "LEFT / RIGHT: FIGHTER     SPECIAL: OUTFIT     %s: HUMAN OR CPU" % Controls.ok_label()
	if sel == 0:
		hint = "LEFT / RIGHT: HOW MANY ENTRANTS"
	elif sel == 1:
		hint = "LEFT / RIGHT: HOW HARD EVERY CPU ENTRANT FIGHTS"
	elif _slot_at(sel).is_empty():
		hint = "UP / DOWN: CHOOSE     %s: PICK" % Controls.ok_label()
	UI.centered(self, 700, hint, 20, Color("9aa4c0"))


func _setup_row(idx: int, y: float, label: String, col := Color(0, 0, 0, 0)) -> void:
	var on := idx == sel
	var c := UI.GOLD if on else UI.CREAM
	if col.a > 0.0:
		c = col if on else col.lerp(UI.CREAM, 0.4)
	UI.text(self, Vector2(0, y), ("> %s <" % label) if on and not label.contains("<") else label, 34 if on else 28, c, HORIZONTAL_ALIGNMENT_CENTER, UI.W)


func _entrant_row(idx: int, y: float, who: String, kind: String, fighter: String, outfit: String, cpu: bool) -> void:
	var on := idx == sel
	var col := UI.GOLD if on else UI.CREAM
	if on:
		draw_rect(Rect2(96, y - 31, 970, 38), Color(1, 1, 1, 0.08))
	UI.text(self, Vector2(112, y), who, 28, UI.P_COL[1 if cpu else 0].lightened(0.35))
	UI.text(self, Vector2(262, y), kind, 20, Color("9ad0ff") if cpu else Color("ffd0a0"))
	UI.text(self, Vector2(430, y), "< %s >" % fighter, 28, col)
	UI.text(self, Vector2(720, y - 2), outfit, 20, Color("e8c8ff") if on else Color("b8b0c8"), HORIZONTAL_ALIGNMENT_LEFT, 280)


func _box_pos(t: Dictionary, r: int, m: int) -> Vector2:
	var cols := Tournament.rounds_count(t)
	var col_w := minf(300.0, (UI.W - 120.0) / (cols + 1))
	var count: int = t["rounds"][r].size()
	var top := 150.0
	var h := 430.0
	return Vector2(40.0 + r * col_w, top + (m + 0.5) * h / count)


func _name_of(t: Dictionary, idx: int) -> String:
	if idx == Tournament.BYE:
		return "(BYE)"
	if idx == Tournament.TBD:
		return "..."
	var e: Dictionary = t["entrants"][idx]
	return "%s  (%s)" % [String(e["name"]).to_upper(), String(Roster.get_def(e["id"])["name"]).to_upper()] if not e["cpu"] else String(e["name"]).to_upper()


func _draw_bracket() -> void:
	var t: Dictionary = game.session["tournament"]
	UI.centered(self, 64, "THE BRACKET", 64, UI.GOLD)
	var rm := Tournament.next_match(t)
	var cols := Tournament.rounds_count(t)
	var col_w := minf(300.0, (UI.W - 120.0) / (cols + 1))
	var bw := col_w - 30.0
	for r in cols:
		UI.text(self, Vector2(40.0 + r * col_w, 128), Tournament.round_name(t, r), 22, Color("9ad0ff"), HORIZONTAL_ALIGNMENT_LEFT, bw, 3)
		for m in t["rounds"][r].size():
			var mt: Array = t["rounds"][r][m]
			var p := _box_pos(t, r, m)
			var next: bool = rm.size() == 2 and rm[0] == r and rm[1] == m
			var rect := Rect2(p.x, p.y - 30, bw, 60)
			draw_rect(rect, Color(0.1, 0.1, 0.2, 0.9))
			draw_rect(rect, UI.GOLD if next else UI.INK, false, 4.0 if next else 3.0)
			for k in 2:
				var who: int = mt[k]
				var won: bool = mt[2] >= 0 and mt[2] == who
				var lost: bool = mt[2] >= 0 and mt[2] != who
				var col := UI.GOLD if won else (Color("6a6a7a") if lost else UI.CREAM)
				var size := 18 if bw < 200.0 else 20
				UI.text(self, Vector2(p.x + 8, p.y - 8 + k * 26), _name_of(t, who), size, col, HORIZONTAL_ALIGNMENT_LEFT, bw - 12, 2)
			# A line on to where the winner goes next.
			var out := Vector2(p.x + bw, p.y)
			if r + 1 < cols:
				var q := _box_pos(t, r + 1, m / 2)
				draw_line(out, Vector2(out.x + 15, out.y), Color("9aa4c0"), 3.0)
				draw_line(Vector2(out.x + 15, out.y), Vector2(out.x + 15, q.y), Color("9aa4c0"), 3.0)
				draw_line(Vector2(out.x + 15, q.y), Vector2(q.x, q.y), Color("9aa4c0"), 3.0)
	# The crown, at the end.
	var fin := _box_pos(t, cols - 1, 0)
	var cx := fin.x + col_w
	UI.text(self, Vector2(cx, fin.y - 10), "CHAMPION", 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	var champ := Tournament.champion(t)
	UI.text(self, Vector2(cx, fin.y + 22), _name_of(t, champ) if champ >= 0 else "?", 22, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, UI.W - cx - 20, 2)

	if phase == "simulating":
		var dots := ".".repeat(1 + int(time * 3.0) % 3)
		UI.centered(self, 640, "THE FATES DECIDE" + dots, 44, UI.GOLD)
		return
	if note_t > 0:
		UI.centered(self, 600, note, 36, Color("9ad0ff"))
	if rm.size() == 2:
		var sides := Tournament.sides_for(t, rm)
		UI.centered(self, 618, "NEXT:  %s   VS   %s" % [_name_of(t, sides[0]), _name_of(t, sides[1])], 26, UI.CREAM)
		var pads := Controls.seating(Tournament.seats_for(t, sides))
		var who: Array = []
		for side in 2:
			var e: Dictionary = t["entrants"][sides[side]]
			if not e["cpu"]:
				who.append("%s: CONTROLLER %d (%s)" % [String(e["name"]).to_upper(), pads[side] + 1, ["LEFT", "RIGHT"][side]])
		if not who.is_empty():
			UI.centered(self, 646, "    ".join(who), 20, Color("ffd0a0"))
		var items := _bracket_items()
		var x := UI.W * 0.5 - (items.size() - 1) * 140.0
		for k in items.size():
			var on := k == sel
			UI.text(self, Vector2(x + k * 280.0 - 140.0, 680), ("> %s <" % items[k]) if on else items[k], 32 if on else 26,
				UI.GOLD if on else UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 280)


func _draw_champion() -> void:
	var t: Dictionary = game.session["tournament"]
	var e: Dictionary = t["entrants"][Tournament.champion(t)]
	var def: Dictionary = Roster.get_def(e["id"])
	# Confetti of olive leaves and gold.
	for k in 40:
		var x := fposmod(k * 97.0 + sin(time + k) * 40.0, UI.W)
		var y := fposmod(time * (60.0 + (k % 5) * 20.0) + k * 53.0, UI.H)
		draw_rect(Rect2(x, y, 10, 6), [UI.GOLD, Color("7ad05a"), UI.CREAM][k % 3])
	var look := Looks.dress(e["id"], e["costume"])
	var s: float = look.get("scale", 1.0) * 1.45
	var xf := Transform2D(0.0, Vector2(s, s), 0.0, Vector2(320, 640))
	Rig.draw_shadow(self, xf.origin, 0.0, s)
	var pose: Dictionary = Poses.pose(def.get("win", "win")).duplicate()
	pose["hip"] = pose["hip"] + Vector2(0, sin(time * 3.0) * 2.0)
	Rig.draw(self, xf, look, pose, {"time": time})
	UI.text(self, Vector2(560, 180), "CHAMPION!", 110, UI.GOLD)
	UI.text(self, Vector2(560, 250), String(e["name"]).to_upper(), 54, UI.CREAM)
	UI.text(self, Vector2(560, 290), "%s  -  %s" % [String(def["name"]).to_upper(), String(def["title"]).to_upper()], 26, Color("9ad0ff"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	UI.text(self, Vector2(560, 340), "WINS THE CROWN OF OLIVE, OUT OF %d ENTRANTS." % t["entrants"].size(), 24, Color("e8e0d0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	var items := ["HEAR THE ODE", "NEW TOURNAMENT", "MAIN MENU"]
	for k in items.size():
		var on := k == sel
		UI.text(self, Vector2(560, 440 + k * 52.0), ("> %s <" % items[k]) if on else items[k], 40 if on else 34, UI.GOLD if on else UI.CREAM)
