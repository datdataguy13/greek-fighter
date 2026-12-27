class_name TournamentScreen
extends Node2D

# Tournament mode. The players pick their fighters on TourSelectScreen first;
# here they can still be changed. Set up 3 to 8 entrants (each a human or the CPU, each with
# a fighter and an outfit), the size of the field (a 16 bracket is filled up
# with CPU fighters), how hard the CPU fights and whether the beasts may
# enter, then play through the bracket. Up to 4 humans each keep their own controller; past that they pass
# controllers 1 and 2 around. Human matches are fought as
# usual; CPU-only matches can be watched or decided at once ("simulated":
# played out in the background at full speed). See Tournament for the rules.

const ROW_Y := 146.0
const ROW_H := 36.0
const FIRST := 4   # the first entrant's row, after ENTRANTS, SIZE, CPU LEVEL and BEASTS
const SIM_BUDGET_US := 8000   # time spent per frame playing out a simulated match
const LEVEL_COLS := [Color("8ad06a"), Color("ffd23f"), Color("ff6a4a")]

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
var sim_all := false             # keep simulating CPU matches until a human's is next
var who_am_i := -1               # the controller asking which player it is
var who_t := 0
var reward: Reward                # an outfit the champion just earned
var champ_sim: FightSim          # a beast champion's pose comes from a fighter


static func choice_list() -> Array:
	var out: Array = ["random"]
	for id: String in Looks.ORDER:
		if Progress.fighter_unlocked(id):
			out.append(id)
	return out + Progress.guests()


# The set-up kept in the session, made the first time it's asked for.
static func setup_for(s: Dictionary) -> Dictionary:
	if not s.has("tour_setup"):
		var picks := []
		for k in Tournament.MAX:
			picks.append({"cpu": k >= 2, "pick": 0, "costume": 0})
		s["tour_setup"] = {"count": 4, "slots": picks}
		s["tour_setup"]["size"] = Tournament.SIZES[0]
		s["tour_setup"]["beasts"] = false
	return s["tour_setup"]


func _ready() -> void:
	rng.randomize()
	Music.play("select")
	choices = choice_list()
	var s: Dictionary = game.session
	setup = setup_for(s)
	if s.has("tour_picked"):
		s.erase("tour_picked")
		sel = setup["count"] + FIRST   # START: everything else is optional
	Layer.add(self, -5, _paint_backdrop)
	if s.has("tournament") and s["mode"] == "tournament":
		phase = "champion" if Tournament.next_match(s["tournament"]).is_empty() else "bracket"
		if phase == "champion":
			_crown()
	else:
		s.erase("tournament")
	for k in Tournament.MAX:
		var p := Portrait.new()
		p.size = Vector2(34, 34)
		p.position = Vector2(1016, ROW_Y + (k + FIRST) * ROW_H - 27)
		p.zoom = 0.52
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


# What a slot can be: "random" and the unlocked fighters, plus the beasts
# for a CPU slot when they're allowed in.
func _choices(slot: Dictionary) -> Array:
	return choices + Beasts.IDS if slot["cpu"] and setup["beasts"] else choices


func _pick(slot: Dictionary) -> String:
	var c := _choices(slot)
	return c[slot["pick"] % c.size()]


func _look(id: String, c: int) -> Dictionary:
	return Roster.get_def(id)["look"] if Roster.is_beast(id) else Looks.dress(id, c)


func _refresh_portraits() -> void:
	var numbers := Tournament.player_numbers(setup["slots"].slice(0, setup["count"]))
	for k in slots.size():
		var show: bool = phase == "setup" and k < setup["count"]
		slots[k].visible = show
		if show:
			var slot: Dictionary = setup["slots"][k]
			var id := _pick(slot)
			slots[k].set_look({} if id == "random" else _look(id, _costume(slot, id)))
			slots[k].bg = Color("3a4058") if slot["cpu"] else _player_col(numbers[k]).darkened(0.35)


func _player_col(number: int) -> Color:
	return UI.PLAYER_COL[(number - 1) % UI.PLAYER_COL.size()]


func _physics_process(delta: float) -> void:
	time += delta
	who_t = maxi(0, who_t - 1)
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
	return setup["count"] + FIRST + 2   # the settings, each entrant, START, BACK


# The entrant on row `sel`, or {} on the other rows.
func _slot_at(row: int) -> Dictionary:
	var k := row - FIRST
	return setup["slots"][k] if k >= 0 and k < setup["count"] else {}


# The outfit a slot will wear: the one picked, if this fighter has it.
func _costume(slot: Dictionary, id: String) -> int:
	if Roster.is_beast(id):
		return 0
	var c: int = slot.get("costume", 0)
	return c if c < Looks.ALL_COSTUMES and Progress.costume_unlocked(id, c) else 0


# The slot's next outfit that's open for its fighter, `step` along.
func _next_costume(slot: Dictionary, id: String, step: int) -> int:
	var c := _costume(slot, id)
	for k in Looks.outfits(id):
		c = posmod(c + step, Looks.outfits(id))
		if Progress.costume_unlocked(id, c):
			return c
	return 0


# How many entrants the bracket will hold.
func _field_size() -> int:
	return maxi(setup["count"], setup["size"])


func _setup_input() -> void:
	var d := Controls.menu_dir(Controls.ANYONE)
	var n: int = setup["count"]
	# A tap highlights a row, a second one is OK.
	var hit := Touch.row(ROW_Y, ROW_H, _rows())
	if hit == sel and hit >= 0:
		Touch.pick()
	elif hit >= 0:
		sel = hit
		Sfx.play("move")
	var slot := _slot_at(sel)
	if d.y != 0:
		sel = posmod(sel + d.y, _rows())
		Sfx.play("move")
	if d.x != 0:
		match sel:
			0:
				setup["count"] = clampi(n + d.x, Tournament.MIN, Tournament.MAX)
			1:
				var i := posmod(Tournament.SIZES.find(setup["size"]) + d.x, Tournament.SIZES.size())
				setup["size"] = Tournament.SIZES[i]
			2:
				var idx := posmod(int(game.session["level_idx"]) + d.x, Game.LEVELS.size())
				game.session["level_idx"] = idx
				game.session["level"] = Game.LEVELS[idx][1]
			3:
				setup["beasts"] = not setup["beasts"]
			_:
				if not slot.is_empty():
					slot["pick"] = posmod(slot["pick"] + d.x, _choices(slot).size())
		if sel < FIRST or not slot.is_empty():
			Sfx.play("move")
		_refresh_portraits()
	# Special: the next outfit (any player's Special button or key).
	if not slot.is_empty() and range(Controls.PADS).any(func(i: int) -> bool: return Controls.just(i, "s")):
		var id := _pick(slot)
		if id != "random" and not Roster.is_beast(id):
			slot["costume"] = _next_costume(slot, id, 1)
			Sfx.play("move")
			_refresh_portraits()
	if Controls.confirm(Controls.ANYONE):
		if not slot.is_empty():
			slot["cpu"] = not slot["cpu"]
			slot.erase("pad")   # a new player gets the first free controller
			if not slot["cpu"]:
				slot["pick"] = slot["pick"] % choices.size()   # people don't play the beasts
			Sfx.play("ok")
			_refresh_portraits()
		elif sel == 3:
			setup["beasts"] = not setup["beasts"]
			Sfx.play("ok")
			_refresh_portraits()
		elif sel == n + FIRST:
			Sfx.play("ok")
			_begin()
		elif sel == n + FIRST + 1:
			_to_select()
	elif Controls.back(Controls.ANYONE):
		_to_select()


# Back to the fighter grid, with everyone still ready.
func _to_select() -> void:
	Sfx.play("back")
	game.session["tour_back"] = true
	game.goto("tour_select")


# Draws the bracket: random fighters are picked now, a 16 tournament is
# filled up with CPU fighters, and the Fates shuffle the order (humans are
# the top seeds, spread across the bracket).
func _begin() -> void:
	var picked: Array = []
	var slots: Array = setup["slots"].slice(0, setup["count"])
	var pads := Tournament.assign_pads(slots)
	var numbers := Tournament.player_numbers(slots)
	for k in setup["count"]:
		var slot: Dictionary = setup["slots"][k]
		var id := _pick(slot)
		var costume := _costume(slot, id)
		if id == "random":
			var c := _choices(slot)
			id = c[1 + rng.randi() % (c.size() - 1)]
			costume = 0 if Roster.is_beast(id) else rng.randi() % Looks.free_outfits(id)
		var name := ""
		if not slot["cpu"]:
			name = "Player %d" % numbers[k]
		picked.append({"name": name, "cpu": slot["cpu"], "id": id, "costume": costume, "pad": pads[k]})
	var pool: Array = choices.slice(1) + (Beasts.IDS if setup["beasts"] else [])
	game.session["tournament"] = Tournament.make(Tournament.field(picked, _field_size(), pool, rng))
	game.session["mode"] = "tournament"
	phase = "bracket"
	sel = 0
	_refresh_portraits()
	Sfx.play("gong", -6.0)


# --- the bracket -------------------------------------------------------------

func _all_cpu(t: Dictionary, rm: Array) -> bool:
	var mt: Array = t["rounds"][rm[0]][rm[1]]
	return t["entrants"][mt[0]]["cpu"] and t["entrants"][mt[1]]["cpu"]


func _bracket_items() -> Array:
	var t: Dictionary = game.session["tournament"]
	var rm := Tournament.next_match(t)
	if rm.is_empty():
		return []
	if _all_cpu(t, rm):
		return ["WATCH", "SIMULATE", "SIMULATE ALL", "QUIT TOURNAMENT"]
	return ["FIGHT!", "QUIT TOURNAMENT"]


func _bracket_input() -> void:
	var items := _bracket_items()
	var step := 280.0 if items.size() < 4 else 300.0
	var left := UI.W * 0.5 - items.size() * step * 0.5
	for k in items.size():
		if Touch.tap_in(Rect2(left + k * step, 646, step, 60)):
			sel = k
			Touch.pick()
	# Special: which player is this controller?
	for i in Controls.PADS:
		if Controls.just(i, "s"):
			who_am_i = i
			who_t = 150
			Sfx.play("move")
	var d := Controls.menu_dir(Controls.ANYONE)
	if d.y != 0 or d.x != 0:
		sel = posmod(sel + d.y + d.x, items.size())
		Sfx.play("move")
	if not Controls.confirm(Controls.ANYONE):
		return
	Sfx.play("ok")
	var s: Dictionary = game.session
	var rm := Tournament.next_match(s["tournament"])
	match items[sel]:
		"FIGHT!", "WATCH":
			Tournament.start_match(s, rm)
			s["stage"] = StageArt.LIST[rng.randi() % StageArt.LIST.size()]["id"]
			game.goto("fight")
		"SIMULATE", "SIMULATE ALL":
			sim_all = items[sel] == "SIMULATE ALL"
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
	var rm := Tournament.next_match(s["tournament"])
	# SIMULATE ALL: straight on to the next CPU match, until a human's is up.
	if sim_all and not rm.is_empty() and _all_cpu(s["tournament"], rm):
		Tournament.start_match(s, rm)
		_start_sim()
		return
	sim_all = false
	Sfx.play("gong", -8.0, 1.2)
	sel = 0
	phase = "bracket"
	if rm.is_empty():
		_crown()


func _exit_tree() -> void:
	if sim != null:
		sim.dispose()
	if champ_sim != null:
		champ_sim.dispose()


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
		reward = Reward.claim(e["id"])
	var beaten: Array = []
	for k: int in t["beaten"][w]:
		beaten.append(t["entrants"][k])
	var song := Chronicle.tournament(e["name"], e["id"], beaten, t["entrants"].size())
	Progress.add_chronicle(song["title"], song["lines"])
	game.session["pending_chronicle"] = song
	Music.play("victory")


func _champion_input() -> void:
	if reward != null:
		reward.step()
		if not reward.seen():
			return
	var items := ["HEAR THE ODE", "NEW TOURNAMENT", "MAIN MENU"]
	var hit := Touch.row(440.0, 52.0, items.size(), 540.0)
	if hit >= 0:
		sel = hit
		Touch.pick()
	var d := Controls.menu_dir(Controls.ANYONE)
	if d.y != 0:
		sel = posmod(sel + d.y, items.size())
		Sfx.play("move")
	if not Controls.confirm(Controls.ANYONE):
		return
	Sfx.play("ok")
	match items[sel]:
		"HEAR THE ODE":
			game.session["after_chronicle"] = "tournament"
			game.goto("chronicle")
		"NEW TOURNAMENT":
			game.session.erase("tournament")
			if champ_sim != null:
				champ_sim.dispose()
				champ_sim = null
			_to_select()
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


func _draw_setup() -> void:
	UI.centered(self, 62, "TOURNAMENT", 72, UI.GOLD)
	var total := _humans()
	var sub := "UP TO 8 ENTRANTS OF YOUR OWN, ONE CROWN OF OLIVE.  EVERY HUMAN KEEPS THEIR OWN CONTROLLER."
	if total > Tournament.PADS:
		sub = "MORE THAN %d HUMANS: PASS CONTROLLERS 1 AND 2 AROUND, LEFT AND RIGHT." % Tournament.PADS
	UI.centered(self, 100, sub, 21, Color("c8d0e8"))
	var n: int = setup["count"]
	_setup_row(0, ROW_Y, "ENTRANTS:   < %d >" % n)
	var size := "< UP TO 8 >" if setup["size"] <= Tournament.MAX else "< %d >" % setup["size"]
	var extra := _field_size() - n
	_setup_row(1, ROW_Y + ROW_H, "SIZE:   %s" % size + ("    + %d CPU" % extra if extra > 0 else ""))
	var lvl: int = game.session["level_idx"]
	_setup_row(2, ROW_Y + ROW_H * 2, "CPU LEVEL:   < %s >" % Game.LEVELS[lvl][0], LEVEL_COLS[lvl])
	_setup_row(3, ROW_Y + ROW_H * 3, "BEASTS:   < %s >" % ("ON" if setup["beasts"] else "OFF"),
		Color("ff8a5a") if setup["beasts"] else Color(0, 0, 0, 0))
	var slots: Array = setup["slots"].slice(0, n)
	var pads := Tournament.assign_pads(slots)
	var numbers := Tournament.player_numbers(slots)
	var cpus := 0
	for k in n:
		var slot: Dictionary = setup["slots"][k]
		var id := _pick(slot)
		var who := ""
		var kind := "CPU"
		if slot["cpu"]:
			cpus += 1
			who = "CPU %d" % cpus
		else:
			who = "PLAYER %d" % numbers[k]
			kind = Controls.device_name(pads[k]) if pads[k] >= 0 else "PASS PAD"
		var fighter := "RANDOM" if id == "random" else String(Roster.get_def(id)["name"]).to_upper()
		var outfit := "RANDOM OUTFIT"
		if Roster.is_beast(id):
			outfit = "BEAST"
		elif id != "random":
			outfit = Looks.costume_name(id, _costume(slot, id)).to_upper()
		_entrant_row(k + FIRST, ROW_Y + (k + FIRST) * ROW_H, who, kind, fighter, outfit, numbers[k])
	_setup_row(n + FIRST, ROW_Y + (n + FIRST) * ROW_H + 10.0, "START TOURNAMENT")
	_setup_row(n + FIRST + 1, ROW_Y + (n + FIRST + 1) * ROW_H + 10.0, "BACK")
	var hint := "LEFT / RIGHT: FIGHTER     SPECIAL: OUTFIT     %s: HUMAN OR CPU" % Controls.ok_label()
	match sel:
		0:
			hint = "LEFT / RIGHT: HOW MANY ENTRANTS YOU SET UP"
		1:
			hint = "UP TO 8: JUST YOUR ENTRANTS.   16: CPU FIGHTERS FILL THE REST OF THE BRACKET."
		2:
			hint = "LEFT / RIGHT: HOW HARD EVERY CPU ENTRANT FIGHTS"
		3:
			hint = "ON: THE LION, HYDRA, BOAR, BULL AND CERBERUS CAN ENTER AS CPU FIGHTERS"
		_:
			if _slot_at(sel).is_empty():
				hint = "UP / DOWN: CHOOSE     %s: PICK" % Controls.ok_label()
	UI.centered(self, 700, hint, 20, Color("9aa4c0"))


func _setup_row(idx: int, y: float, label: String, col := Color(0, 0, 0, 0)) -> void:
	var on := idx == sel
	var c := UI.GOLD if on else UI.CREAM
	if col.a > 0.0:
		c = col if on else col.lerp(UI.CREAM, 0.4)
	UI.text(self, Vector2(0, y), ("> %s <" % label) if on and not label.contains("<") else label, 30 if on else 26, c, HORIZONTAL_ALIGNMENT_CENTER, UI.W)


func _entrant_row(idx: int, y: float, who: String, kind: String, fighter: String, outfit: String, number: int) -> void:
	var on := idx == sel
	var col := UI.GOLD if on else UI.CREAM
	if on:
		draw_rect(Rect2(96, y - 28, 970, 34), Color(1, 1, 1, 0.08))
	UI.text(self, Vector2(112, y), who, 26, _player_col(number).lightened(0.4) if number > 0 else Color("b8c0d8"))
	UI.text(self, Vector2(262, y), kind, 19, Color("ffd0a0") if number > 0 else Color("9ad0ff"))
	UI.text(self, Vector2(430, y), "< %s >" % fighter, 26, col)
	UI.text(self, Vector2(720, y - 2), outfit, 19, Color("e8c8ff") if on else Color("b8b0c8"), HORIZONTAL_ALIGNMENT_LEFT, 280)


# A bracket of 16 or more is drawn from both sides towards the final in the
# middle; a smaller one runs left to right.
func _two_sided(t: Dictionary) -> bool:
	return Tournament.rounds_count(t) >= 4


func _col_w(t: Dictionary) -> float:
	var cols := Tournament.rounds_count(t)
	if _two_sided(t):
		return (UI.W - 60.0) / (cols * 2 - 1)
	return minf(300.0, (UI.W - 120.0) / (cols + 1))


func _box_w(t: Dictionary) -> float:
	return _col_w(t) - (22.0 if _two_sided(t) else 30.0)


# Where match [r, m]'s box sits: its left edge and middle, and which way its
# winner goes on (1 right, -1 left, 0 the final).
func _box_at(t: Dictionary, r: int, m: int) -> Array:
	var cols := Tournament.rounds_count(t)
	var col_w := _col_w(t)
	var count: int = t["rounds"][r].size()
	var top := 150.0
	var h := 430.0
	if not _two_sided(t):
		return [Vector2(40.0 + r * col_w, top + (m + 0.5) * h / count), 1 if r + 1 < cols else 0]
	if r == cols - 1:
		return [Vector2(30.0 + (cols - 1) * col_w + 11.0, top + h * 0.5), 0]
	var half := count / 2
	var left := m < half
	var i := m if left else m - half
	var col := r if left else cols * 2 - 2 - r
	return [Vector2(30.0 + col * col_w + 11.0, top + (i + 0.5) * h / half), 1 if left else -1]


func _name_of(t: Dictionary, idx: int, short := false) -> String:
	if idx == Tournament.BYE:
		return "(BYE)"
	if idx == Tournament.TBD:
		return "..."
	var e: Dictionary = t["entrants"][idx]
	var fighter := String(Roster.get_def(e["id"])["name"]).to_upper()
	if e["cpu"]:
		return String(e["name"]).to_upper()
	if short:
		return "%s %s" % [String(e["name"]).to_upper().replace("PLAYER ", "P"), fighter]
	return "%s  (%s)" % [String(e["name"]).to_upper(), fighter]


func _draw_bracket() -> void:
	var t: Dictionary = game.session["tournament"]
	UI.centered(self, 64, "THE BRACKET", 64, UI.GOLD)
	var rm := Tournament.next_match(t)
	var cols := Tournament.rounds_count(t)
	var two := _two_sided(t)
	var bw := _box_w(t)
	var line := Color("9aa4c0")
	for r in cols:
		var heads: Array = [_box_at(t, r, 0)]
		if two and r < cols - 1:
			heads.append(_box_at(t, r, t["rounds"][r].size() - 1))
		for hd: Array in heads:
			UI.text(self, Vector2(hd[0].x, 128), Tournament.round_name(t, r), 20 if two else 22, Color("9ad0ff"),
				HORIZONTAL_ALIGNMENT_CENTER if two else HORIZONTAL_ALIGNMENT_LEFT, bw if two else -1, 3)
		for m in t["rounds"][r].size():
			var mt: Array = t["rounds"][r][m]
			var at := _box_at(t, r, m)
			var p: Vector2 = at[0]
			var dir: int = at[1]
			var next: bool = rm.size() == 2 and rm[0] == r and rm[1] == m
			var rect := Rect2(p.x, p.y - 26 if two else p.y - 30, bw, 52 if two else 60)
			draw_rect(rect, Color(0.1, 0.1, 0.2, 0.9))
			draw_rect(rect, UI.GOLD if next else UI.INK, false, 4.0 if next else 3.0)
			for k in 2:
				var who: int = mt[k]
				var won: bool = mt[2] >= 0 and mt[2] == who
				var lost: bool = mt[2] >= 0 and mt[2] != who
				var col := UI.GOLD if won else (Color("6a6a7a") if lost else UI.CREAM)
				if two:
					var label := _name_of(t, who, true)
					UI.text(self, Vector2(p.x + 6, p.y - 6 + k * 22), label, 16 if label.length() <= 16 else 14, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 2)
				else:
					UI.text(self, Vector2(p.x + 8, p.y - 8 + k * 26), _name_of(t, who), 18 if bw < 200.0 else 20, col, HORIZONTAL_ALIGNMENT_LEFT, bw - 12, 2)
			# A line on to where the winner goes next.
			if dir == 0:
				continue
			var q: Vector2 = _box_at(t, r + 1, m / 2)[0]
			var gap := (_col_w(t) - bw) * 0.5
			var out := Vector2(p.x + bw, p.y) if dir > 0 else p
			var into := Vector2(q.x, q.y) if dir > 0 else Vector2(q.x + bw, q.y)
			var mid := out.x + gap * dir
			if two and r + 1 == cols - 1:
				into = Vector2(q.x, q.y - 8) if dir > 0 else Vector2(q.x + bw, q.y - 8)
			draw_line(out, Vector2(mid, out.y), line, 3.0)
			draw_line(Vector2(mid, out.y), Vector2(mid, into.y), line, 3.0)
			draw_line(Vector2(mid, into.y), into, line, 3.0)
	# The crown, at the end (under the final, on a two-sided bracket).
	var fin: Vector2 = _box_at(t, cols - 1, 0)[0]
	var champ := Tournament.champion(t)
	var champ_name := _name_of(t, champ, two) if champ >= 0 else "?"
	if two:
		UI.text(self, Vector2(fin.x - 40, fin.y + 62), "CHAMPION", 24, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, bw + 80, 3)
		UI.text(self, Vector2(fin.x - 60, fin.y + 88), champ_name, 18, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, bw + 120, 2)
	else:
		var cx := fin.x + _col_w(t)
		UI.text(self, Vector2(cx, fin.y - 10), "CHAMPION", 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		UI.text(self, Vector2(cx, fin.y + 22), champ_name, 22, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, UI.W - cx - 20, 2)

	if phase == "simulating":
		var dots := ".".repeat(1 + int(time * 3.0) % 3)
		UI.centered(self, 640, "THE FATES DECIDE" + dots, 44, UI.GOLD)
		if sim_all:
			UI.centered(self, 680, "%s  VS  %s" % [_name_of(t, t["sides"][0]), _name_of(t, t["sides"][1])], 22, Color("9ad0ff"))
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
				var own: bool = e.get("pad", -1) == pads[side]
				who.append("%s: %s (%s)" % [String(e["name"]).to_upper(),
					"YOUR OWN CONTROLLER" if own else "USE CONTROLLER %d" % (pads[side] + 1), ["LEFT", "RIGHT"][side]])
		if not who.is_empty():
			UI.centered(self, 646, "    ".join(who), 20, Color("ffd0a0"))
		var items := _bracket_items()
		var step := 280.0 if items.size() < 4 else 300.0
		var x := UI.W * 0.5 - (items.size() - 1) * step * 0.5
		for k in items.size():
			var on := k == sel
			UI.text(self, Vector2(x + k * step - step * 0.5, 680), ("> %s <" % items[k]) if on else items[k], 30 if on else 24,
				UI.GOLD if on else UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, step)
		_draw_who_am_i(t)


# "Which one am I?": Special on any controller says whose it is.
func _draw_who_am_i(t: Dictionary) -> void:
	var people: Array = t["entrants"].filter(func(e: Dictionary) -> bool: return not e["cpu"])
	if people.size() < 2 or people[0]["pad"] < 0:
		return
	if who_t <= 0:
		if not Touch.active:
			UI.centered(self, 712, "NOT SURE WHICH PLAYER YOU ARE?  PRESS SPECIAL.", 18, Color("9aa4c0"))
		return
	var label := "NOBODY'S PLAYING WITH THIS CONTROLLER"
	var col := Color("9aa4c0")
	for e: Dictionary in people:
		if e["pad"] == who_am_i:
			label = "YOU ARE %s:  %s" % [String(e["name"]).to_upper(), String(Roster.get_def(e["id"])["name"]).to_upper()]
			col = UI.PLAYER_COL[who_am_i]
	var r := Rect2(240, 300, 800, 96)
	UI.panel(self, r, col.darkened(0.55), col.lightened(0.3), 6.0)
	UI.text(self, Vector2(r.position.x, 364), label, 46 if UI.width(label, 46) < 760.0 else 32, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func _draw_champion() -> void:
	var t: Dictionary = game.session["tournament"]
	var e: Dictionary = t["entrants"][Tournament.champion(t)]
	var def: Dictionary = Roster.get_def(e["id"])
	# Confetti of olive leaves and gold.
	for k in 40:
		var x := fposmod(k * 97.0 + sin(time + k) * 40.0, UI.W)
		var y := fposmod(time * (60.0 + (k % 5) * 20.0) + k * 53.0, UI.H)
		draw_rect(Rect2(x, y, 10, 6), [UI.GOLD, Color("7ad05a"), UI.CREAM][k % 3])
	if def["look"].has("beast"):
		_draw_beast_champion(def, _look(e["id"], e["costume"]))
	else:
		var look := Looks.dress(e["id"], e["costume"])
		if reward != null:
			look = reward.look(look)
		var s: float = look.get("scale", 1.0) * 1.45
		var xf := Transform2D(0.0, Vector2(s, s), 0.0, Vector2(320, 640))
		Rig.draw_shadow(self, xf.origin, 0.0, s)
		var pose: Dictionary = Poses.pose(def.get("win", "win")).duplicate()
		pose["hip"] = pose["hip"] + Vector2(0, sin(time * 3.0) * 2.0)
		Rig.draw(self, xf, look, pose, reward.opts(time) if reward != null else {"time": time})
	if reward != null:
		reward.draw(self, Rect2(560, 584, 620, 106))
	UI.text(self, Vector2(560, 180), "CHAMPION!", 110, UI.GOLD)
	UI.text(self, Vector2(560, 250), String(e["name"]).to_upper(), 54, UI.CREAM)
	UI.text(self, Vector2(560, 290), "%s  -  %s" % [String(def["name"]).to_upper(), String(def["title"]).to_upper()], 26, Color("9ad0ff"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	UI.text(self, Vector2(560, 340), "WINS THE CROWN OF OLIVE, OUT OF %d ENTRANTS." % t["entrants"].size(), 24, Color("e8e0d0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	var items := ["HEAR THE ODE", "NEW TOURNAMENT", "MAIN MENU"]
	for k in items.size():
		var on := k == sel
		UI.text(self, Vector2(560, 440 + k * 52.0), ("> %s <" % items[k]) if on else items[k], 40 if on else 34, UI.GOLD if on else UI.CREAM)


# A beast that wins it all, roaring in its victory pose (BeastArt poses come
# from a fighter, so it stands in a fight that never starts).
func _draw_beast_champion(def: Dictionary, look: Dictionary) -> void:
	if champ_sim == null:
		champ_sim = FightSim.new(def, Roster.get_def("jason"))
		champ_sim.f[0].st = FighterSim.St.WIN
	var s: float = def.get("size", 1.0)
	var xf := Transform2D(0.0, Vector2(s, s), 0.0, Vector2(280, 640))
	Rig.draw_shadow(self, xf.origin, 0.0, s * 1.6)
	Rig.draw(self, xf, look, BeastArt.pose(champ_sim.f[0], champ_sim, time), {"time": time})
