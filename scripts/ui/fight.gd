class_name FightScreen
extends Node2D

# The match itself: steps the FightSim from player/CPU input, then draws the
# stage, fighters, projectiles, effects and HUD from the sim's state.

const FLOOR := StageArt.FLOOR
const BAR_W := 470.0
const BAR_X := 120.0
const BAR_Y := 36.0
const BAR_H := 30.0
const PAUSE_ITEMS := ["RESUME", "CONTROLS", "QUIT TO MENU"]
# On a computer or the Pi the pause menu can also close the game (on the Pi
# that's the way back to EmulationStation); a browser tab closes itself.
const EXIT_ITEMS := ["EXIT GAME", "EXIT TO EMULATIONSTATION"]
const OVER_ITEMS := ["REMATCH", "CHANGE FIGHTERS", "MAIN MENU"]
const CONTINUE_SECS := 10
# The round after a draw that couldn't decide the match.
const TIEBREAK_LINES := ["READY AGAIN?", "HUNGRY FOR MORE?", "ONCE MORE, WITH FEELING", "THE GODS DEMAND MORE",
	"NO TIES ON OLYMPUS", "SECOND HELPINGS?", "AGAIN! AGAIN!", "THE CROWD WANTS BLOOD"]

# The sound layered on a special or super hit, by the attacker's element.
const ELEMENT_SFX := {"lightning": "zap", "water": "splash", "soulfire": "ghost", "divine": "chime",
	"fire": "crackle", "moon": "chime", "wind": "wind", "bronze": "metal", "earth": "rumble",
	"stone": "grind", "witchfire": "crackle", "flora": "wind", "time": "chime", "ice": "glass"}
# Projectiles: the sound when thrown, when a delayed one strikes, and when a
# falling one hits the ground. A delayed strike's throw plays "charge".
const PROJ_SFX := {"bolt": "thunder_small", "wave": "wave", "bigwave": "wave", "soul": "ghost",
	"spear": "wind", "arrow": "twang", "megarrow": "twang", "moonbeam": "chime", "caduceus": "spin",
	"axe": "spin", "apple": "bloop", "boulder": "wind", "venom": "spit", "potion": "bloop",
	"horse": "rumble", "argo": "wave", "chariot": "fire", "sickle": "spin", "pomegranate": "bloop",
	"roar": "roar", "mud": "splash", "hellfire": "fire", "trough": "wind", "puck": "hit_light", "gadfly": "buzz", "serpents": "spit", "argus": "chime", "hamster": "squeak",
	"teddy": "squeak", "syringe": "spit", "unicorn": "neigh"}
const STRIKE_SFX := {"skybolt": "thunder", "megabolt": "thunder", "hands": "ghost", "pillar": "fire",
	"spartoi": "rumble", "flames": "fire", "thorns": "crackle", "bloom": "crackle", "serpent": "spit"}
const SPLASH_SFX := {"boulder": "rumble", "potion": "glass", "apple": "bloop", "venom": "spit", "arrow": "land", "mud": "splash", "trough": "rumble"}
# Arenas with an audience that cheers a knockout.
const CROWDS := ["olympia", "troy"]
# Arena hazards (Arena): the sound as each one strikes, and a god's arrival.
const HAZARD_SFX := {"skybolt": "thunder", "hands": "ghost", "flames": "fire", "volley": "twang", "birds": "caw",
	"minotaur": "rumble", "boulder": "wind", "discus": "spin", "bigwave": "wave", "orthrus": "roar", "mare": "rumble", "bull": "rumble", "pile": "bloop"}
# The stables' cows still stand there with stage hazards off; they just don't kick.
const IDLE_COWS := [{"wind": 0, "kick": 0}, {"wind": 0, "kick": 0}]
const GOD_SFX := {"zeus": "thunder", "poseidon": "wave", "hermes": "wind", "ares": "fire",
	"athena": "chime", "apollo": "charge", "hades": "ghost"}

var game: Game
var sim: FightSim
var views := [FighterView.new(), FighterView.new()]
var cpus: Array = [null, null]
var portraits: Array[Portrait] = []
var stage_id := "olympus"
var cam_x := 310.0
var shake := 0.0
var time := 0.0
var fx: Array = []
var hp_lag := [1.0, 1.0]
var combos := [{"n": 0, "dmg": 0, "t": 0}, {"n": 0, "dmg": 0, "t": 0}]
var ko_flash := 0.0
var half_step := false
var paused := false
var controls: ControlsScreen  # the CONTROLS overlay, open from the pause menu
var menu_sel := 0
var over_t := 0
var quote := ""
var super_name := ""
var rng := RandomNumberGenerator.new()
var story := false
var over_items: Array = OVER_ITEMS
var tiebreak_line := ""
var gave_up := -1  # frames since the continue countdown ran out
# The face-off before the first round: [[side, line], ...] (Banter.faceoff).
var talk: Array = []
var talk_i := 0
var talk_t := 0
# A line each fighter is saying mid-fight: {"text", "t", "life"}.
var barks := [{}, {}]
var voice_cool := [0, 0]
var mode := "2p"
var training := false
var trainer: Training
var strip: Array = []    # its on-screen move list: [name, command, colour]
var labour := false
var tour := false
var pause_items: Array = PAUSE_ITEMS.duplicate()
var over_note := ""       # a line under the winner's quote (labours, tournaments)
# A god's or a hazard's announcement: {"text", "col", "t", "big"}.
var announce := {}
var hazard_side := 0      # where a charging hazard will come in from (-1 left, 1 right)
var feast_t := -1         # frames since Diomedes fell to his own mares (Fx.feast), or -1
# A challenge (Progress.challenger): who is about to storm in after this match,
# and whether this match is that fight. When it follows a journey's last fight
# (session["encore"]), the journey's ending comes after it.
var challenge_at := 130   # frames into the result before they arrive
const CURTAIN := 12       # frames of their entrance until the arena is hidden
const TOUCHDOWN := 46     # ...until they reach the middle of the screen
const CHALLENGE_ROWS := [654.0, 42.0]   # its menu: first row's baseline, gap (drawn and tapped)
const TRAINING_ROWS := [174.0, 42.0]
const CHALLENGE_READY := 74   # ...until the menu can be used
var challenger := ""
var challenged := false
var encore := false
var perfects := [0, 0]    # rounds won without being touched, this match

# The Pi build draws the stage, the shadows (and super-move dimming) and each
# fighter on their own Layers, below this node's effects and HUD. Each tick
# the fighters' Layers move to where they stand, but only one of the stage,
# fighter 1 and fighter 2 is repainted, in turn (GF_CYCLE changes how many
# ticks a full turn takes). Painting is most of a frame's cost on a Pi.
var cycle := int(OS.get_environment("GF_CYCLE")) if OS.has_environment("GF_CYCLE") else 3
var tick := 0
var stage_layer: Layer
var shade_layer: Layer
var _stage_cam := 0.0
var _off := Vector2.ZERO


func _ready() -> void:
	var s: Dictionary = game.session
	mode = s["mode"]
	story = mode == "story"
	training = mode == "training"
	labour = mode == "labours"
	tour = mode == "tournament"
	if story:
		Story.setup_fight(s)
	elif labour:
		Labours.setup_fight(s)
	challenged = mode == "cpu" and Banter.CHALLENGE.has(s["ids"][1]) and not Progress.fighter_unlocked(s["ids"][1])
	encore = challenged and s.get("encore", false)
	s.erase("encore")
	stage_id = s["stage"]
	Music.play(StageArt.song(stage_id))
	rng.randomize()
	_new_sim()
	if mode == "cpu" or story or labour:
		cpus[1] = Cpu.new(rng.randi(), s["level"])
	elif mode == "watch":
		cpus = [Cpu.new(rng.randi(), s["level"]), Cpu.new(rng.randi(), s["level"])]
	elif tour:
		for i in 2:
			if s["sides_cpu"][i]:
				cpus[i] = Cpu.new(rng.randi(), s["level"])
		Controls.seat(s.get("seats", [0, 1]))
	elif training:
		trainer = Training.new(rng.randi(), s["level"])
		pause_items = []
	if not OS.has_feature("web") and not training:
		pause_items.append(EXIT_ITEMS[1] if Controls.pi else EXIT_ITEMS[0])
	Input.joy_connection_changed.connect(_on_pad_changed)
	if not UI.AA:
		stage_layer = _layer(-4, func(ci: CanvasItem) -> void: _paint_stage(ci, _stage_cam))
		stage_layer.part = "stage"
		shade_layer = _layer(-3, _paint_shade)
		for i in 2:
			var l: Layer = views[i].make_layer()
			l.z_index = -2 + i
			l.part = "fighters"
			add_child(l)
	for i in 2:
		var p := Portrait.new()
		p.size = Vector2(88, 88)
		p.position = Vector2(20, 14) if i == 0 else Vector2(UI.W - 108, 14)
		p.flip = i == 1
		p.zoom = 1.25
		p.bg = UI.P_COL[i].darkened(0.35)
		p.set_look(sim.f[i].def["look"])
		add_child(p)
		portraits.append(p)
	for i in 2:
		views[i].update(sim.f[i], sim, 0.0)
	if not story and not training and not OS.has_environment("GF_NO_TALK"):
		talk = Banter.faceoff(sim.f[0].def["id"], sim.f[1].def["id"], rng)
		if challenged:
			talk = Banter.CHALLENGE[s["ids"][1]]["talk"].duplicate()
		var scripted: Array = Labours.LIST[s["labour"]["idx"]].get("talk", []) if labour else []
		if not scripted.is_empty():
			talk = scripted[rng.randi() % scripted.size()].duplicate()
	if not UI.AA:
		_update_layers()


# A fresh match between the session's two fighters, under this mode's rules.
func _new_sim() -> void:
	var s: Dictionary = game.session
	var cs: Array = s.get("costumes", [0, 0])
	var defs := [Roster.dressed(s["ids"][0], cs[0]), Roster.dressed(s["ids"][1], cs[1])]
	var rules := {"seed": rng.randi(), "stage": stage_id}
	if training:
		var full: bool = trainer.full_meter if trainer != null else true
		rules.merge({"training": true, "meter_full": [full, full]})
	elif labour:
		defs[1] = Labours.opp_def(s, defs[1])
		rules.merge(Labours.rules(s), true)
	else:
		rules.merge({"gods": Progress.option("gods"), "hazards": Progress.option("hazards")})
	if sim != null:
		sim.dispose()
	sim = FightSim.new(defs[0], defs[1], rules)


# A human player's controller went away mid-fight: stop until it's back.
func _on_pad_changed(device: int, connected: bool) -> void:
	var side: int = Controls.seats.find(device)
	if connected or side < 0 or cpus[side] != null or paused or sim.phase == FightSim.Phase.OVER:
		return
	paused = true
	menu_sel = 0


func _layer(z: int, paint: Callable) -> Layer:
	var l := Layer.new()
	l.z_index = z
	l.paint = paint
	add_child(l)
	return l


func _exit_tree() -> void:
	sim.dispose()
	Controls.seat([0, 1])


func _label(i: int) -> String:
	if training and i == 1:
		return "DUMMY"
	if cpus[i] != null:
		return "CPU"
	# In a tournament PLAYER 3 is still PLAYER 3 when they fight on the left.
	return String(Tournament.entrant(game.session, i)["name"]).to_upper() if tour else "P%d" % (i + 1)


# Which on-screen buttons a touchscreen needs right now (see Touch).
func touch_mode() -> String:
	if controls != null or paused or sim.phase == FightSim.Phase.OVER or talk_i < talk.size():
		return "menu"
	return "watch" if cpus[0] != null else "fight"


# --- update ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_step(delta)
	PerfLog.logic_us += Time.get_ticks_usec() - t0


func _step(delta: float) -> void:
	time += delta
	if controls != null:
		queue_redraw()
		return
	if gave_up >= 0:
		gave_up += 1
		if gave_up > 150:
			game.goto("title")
			return
	elif sim.phase == FightSim.Phase.OVER:
		over_t += 1
		if challenger != "":
			_challenge_step(over_t - challenge_at)
			if over_t > challenge_at + CHALLENGE_READY:
				_menu(over_items)
		elif over_t > 50:
			_menu(over_items)
		if _counting() and (over_t - 50) % 60 == 0:
			if _count_left() <= 0:
				gave_up = 0
				Sfx.play("ko", -6.0)
			else:
				Sfx.play("move", -4.0, 0.8)
	elif (not paused and Input.is_action_just_pressed("pause")) or (paused and (Input.is_action_just_pressed("resume") or Controls.back())):
		paused = not paused
		menu_sel = 0
		Sfx.play("ok" if paused else "back")
		if paused:
			# The press that opened the menu must not also pick an item.
			queue_redraw()
			return
	if paused:
		if training:
			_training_menu()
		else:
			_menu(pause_items)
		queue_redraw()
		return
	if talk_i < talk.size():
		_faceoff()
		return

	# Half-speed for the first moments after a knockout.
	half_step = not half_step
	var slow := sim.phase == FightSim.Phase.KO and sim.end_how == "ko" and sim.phase_t < 46
	if not slow or half_step:
		var in0: int = cpus[0].think(sim, 0) if cpus[0] != null else Controls.read(0)
		var in1: int = cpus[1].think(sim, 1) if cpus[1] != null else Controls.read(1)
		if training:
			in1 = trainer.dummy_input(sim, 1)
			trainer.record_input(in0)
		sim.step(in0, in1)
		_handle_events()
		if training:
			trainer.after_step(sim)
		if sim.f.size() == 2:
			for i in 2:
				views[i].update(sim.f[i], sim, time)
		_cues()

	var target := clampf((sim.f[0].x + sim.f[1].x) * 0.5 - UI.W * 0.5, 0.0, FightSim.STAGE_W - UI.W)
	cam_x = lerpf(cam_x, target, 0.18)
	shake *= 0.84
	if not announce.is_empty():
		announce["t"] += 1
		if announce["t"] > announce["life"]:
			announce = {}
	ko_flash = maxf(0.0, ko_flash - 0.06)
	_feast()
	for i in range(fx.size() - 1, -1, -1):
		fx[i]["t"] += 1
		if fx[i]["t"] >= fx[i]["life"]:
			fx.remove_at(i)
	for i in 2:
		var ratio := float(sim.f[i].hp) / sim.f[i].max_hp
		if sim.f[i].combo == 0:
			hp_lag[i] = maxf(ratio, hp_lag[i] - 0.012)
		hp_lag[i] = maxf(hp_lag[i], ratio)
		combos[i]["t"] = maxi(0, combos[i]["t"] - 1)
		voice_cool[i] = maxi(0, voice_cool[i] - 1)
		if not barks[i].is_empty():
			barks[i]["t"] += 1
			if barks[i]["t"] >= barks[i]["life"]:
				barks[i] = {}
		var mouth := 2 if sim.f[i].st in [FighterSim.St.HITSTUN, FighterSim.St.LAUNCH, FighterSim.St.DOWN, FighterSim.St.KO] else (3 if sim.f[i].st == FighterSim.St.WIN else 0)
		# Each portrait is a whole fighter drawing; only rebuild it when the face changes.
		if mouth != portraits[i].mouth:
			portraits[i].mouth = mouth
			portraits[i].queue_redraw()
	if not UI.AA:
		_update_layers()
	queue_redraw()


# The mares get their dinner.
func _feast() -> void:
	if feast_t < 0:
		return
	feast_t += 1
	var x := sim.f[1].x
	match feast_t:
		30:
			Sfx.play("neigh", -5.0)
		45, 60, 75:
			Sfx.play("rumble", -10.0, 1.3)
		90:
			Sfx.play("neigh", -7.0, 0.85)
			shake = maxf(shake, 10.0)
			_add_fx("word", x, -210.0, 50, {"word": "CHOMP!", "col": Color("ff9a2e"), "rot": -0.12})
		110, 128:
			Sfx.play("grind", -8.0, 1.4)
			shake = maxf(shake, 6.0)
		138:
			Sfx.play("bloop", -4.0, 0.7)
			_add_fx("word", x + 60.0, -230.0, 60, {"word": "PTOO!", "col": UI.GOLD, "size": 0.8, "rot": 0.1})
		172:
			Sfx.play("metal", -8.0, 1.5)


func _add_fx(kind: String, x: float, y: float, life: int, extra: Dictionary = {}) -> void:
	var e := {"kind": kind, "wx": x, "wy": y, "t": 0, "life": life, "rot": rng.randf_range(-0.4, 0.4), "col": Color("ff9a2e"), "size": 1.0}
	e.merge(extra, true)
	fx.append(e)


# The face-off: each line shows in a speech bubble over its speaker for a
# moment (longer lines stay longer); Punch / Enter skips to the next.
func _faceoff() -> void:
	talk_t += 1
	for i in 2:
		views[i].update(sim.f[i], sim, time)
	var text: String = talk[talk_i][1]
	if talk_t == 1:
		var who: int = talk[talk_i][0]
		_say(who, "v_hup", -14.0)
	if talk_t > _talk_frames(text) or (talk_t > 12 and (Controls.confirm() or Touch.tapped())):
		talk_i += 1
		talk_t = 0
	if not UI.AA:
		_update_layers()
	queue_redraw()


static func _talk_frames(text: String) -> int:
	return clampi(70 + text.length() * 3, 110, 260)


# Sounds and lines tied to moments in a round rather than to sim events.
func _cues() -> void:
	var t := sim.phase_t
	match sim.phase:
		FightSim.Phase.INTRO:
			if t == 2:
				Sfx.play("st_round", -7.0)
			elif t == 70:
				Sfx.play("st_fight", -5.0)
		FightSim.Phase.KO:
			if sim.round_winner < 0 or sim.end_how == "":
				return
			var w := sim.f[sim.round_winner]
			if t == 92:
				_say(w.idx, "v_win", -7.0)
				var ratio := float(w.hp) / w.max_hp
				if w.hp == w.max_hp:
					_bark(w.idx, Banter.line(w.def["id"], "perfect"))
				elif ratio < 0.2:
					_bark(w.idx, Banter.line(w.def["id"], "comeback"))
			elif t == 100 and w.hp == w.max_hp:
				Sfx.play("st_perfect", -6.0)
				perfects[w.idx] += 1


func _bark(who: int, text: String, life: int = 150) -> void:
	if text != "":
		barks[who] = {"text": text, "t": 0, "life": life}


# A grunt or cry from fighter `who`, unless they made one a moment ago.
func _voice(who: int, sound: String, chance: float = 1.0, cool: int = 18, volume_db: float = -9.0) -> void:
	if voice_cool[who] > 0 or rng.randf() > chance:
		return
	voice_cool[who] = cool
	_say(who, sound, volume_db)


# A fighter's voice; beasts roar instead of shouting, laughing or talking.
func _say(who: int, sound: String, volume_db: float) -> void:
	var def: Dictionary = sim.f[who].def
	if def.get("beast", false) and sound in ["v_hup", "v_yell", "v_win", "v_ko"]:
		sound = "roar"
		volume_db -= 2.0
	Sfx.voice(who, sound, def["voice"], volume_db)


func _announce(text: String, col: Color, life: int, big: bool) -> void:
	announce = {"text": text, "col": col, "t": 0, "life": life, "big": big}


func _handle_events() -> void:
	for e in sim.events:
		var who: int = e["who"]
		if training:
			trainer.on_event(e)
		match e["t"]:
			"hit" when e.get("hazard", false):
				views[who].hit_flash()
				_add_fx("spark", e["x"], e["y"], 16, {"size": 1.5})
				shake = maxf(shake, 12.0)
				Sfx.play("hit_heavy", -5.0)
				if sim.f[who].hp > 0:
					_voice(who, "v_hurt", 1.0, 24)
			"god":
				var g: Dictionary = Arena.GODS[e["id"]]
				if e["stage"] == "warn":
					_announce(g["warn"], g["col"], Arena.WARN, false)
					Sfx.play("rumble", -12.0, 1.2)
				elif e["stage"] == "act":
					_announce(g["act"], g["col"], 100, true)
					Sfx.play(GOD_SFX[e["id"]], -5.0)
					Sfx.play("st_round", -12.0, 1.3)
					shake = maxf(shake, 8.0)
					if e["id"] in ["athena", "apollo"]:
						for i in 2:
							_add_fx("elem", sim.f[i].x, -150.0 * sim.f[i].sz, 30, {"elem": "divine", "size": 1.3})
			"hazard":
				hazard_side = e["side"]
				var warn: String = Arena.HAZARD_WARN[e["kind"]]
				if e["kind"] == "mares":
					warn = warn % Arena.MARES[e["mare"]].to_upper()
				_announce(warn, Color("ff9a5a"), 80, false)
				if e["kind"] != "pile":
					Sfx.play("gong", -10.0, 1.5)
				if e["kind"] == "minotaur":
					Sfx.play("v_yell", -6.0, 0.45)
				elif e["kind"] == "mares":
					Sfx.play("neigh", -5.0, [1.0, 1.12, 0.94, 0.8][e["mare"]])
				elif e["kind"] == "barn":
					Sfx.play("moo", -4.0, 0.7)
				elif e["kind"] == "birds":
					Sfx.play("caw", -6.0)
			"tamed":
				var name: String = Arena.MARES[e["mare"]].to_upper()
				_announce("ALL FOUR ARE TAME!" if e["left"] == 0 else "%s IS TAME!" % name, Color("7fe07f"), 100, true)
				_add_fx("word", e["x"], -300.0 * sim.f[who].sz, 40, {"word": "CHOMP!", "col": Color("ff9a2e"), "rot": 0.15})
				if sim.f[who].hp > 0:
					_bark(who, Banter.line(sim.f[who].def["id"], "tamed_%d" % (Arena.MARES.size() - e["left"])), 130)
			"shy":
				_add_fx("word", e["x"] + sim.f[who].facing * 90.0, -250.0, 40, {"word": "BACK, GIRL!", "size": 0.55, "col": UI.CREAM, "rot": 0.0})
				Sfx.play("twang", -5.0, 0.8)
			"body":
				# One of Geryon's bodies is down, and the next takes over.
				var last: bool = e["left"] == 1
				_announce("ONE BODY LEFT!" if last else "%d BODIES LEFT!" % e["left"], Color("ff7a4a"), 100, true)
				_bark(who, Banter.line(sim.f[who].def["id"], "fell_2" if last else "fell_1"), 170)
				_add_fx("elem", e["x"], -170.0 * sim.f[who].sz, 30, {"elem": "bronze", "size": 1.6})
				if e["healed"] > 0:
					var hero := sim.f[1 - who]
					_add_fx("ring", hero.x, -150.0 * hero.sz, 26, {"col": Color("7fe07f"), "size": 1.4})
					_add_fx("word", hero.x, -130.0 * hero.sz, 70, {"word": "SECOND WIND!", "col": Color("7fe07f"), "size": 0.6, "rot": 0.0})
				shake = maxf(shake, 16.0)
				ko_flash = 0.5
				Sfx.play("ko", -6.0)
				voice_cool[who] = 0
				_voice(who, "v_ko", 1.0, 40, -8.0)
				portraits[who].set_look(sim.f[who].def["look"])
			"wall":
				views[who].hit_flash()
				_add_fx("spark", e["x"], e["y"], 18, {"size": 1.6})
				_add_fx("word", e["x"], e["y"] - 80.0, 40, {"word": "CRASH!", "col": Color("ff9a2e"), "rot": rng.randf_range(-0.2, 0.2)})
				shake = maxf(shake, 16.0)
				Sfx.play("hit_heavy", -4.0)
				Sfx.play("grind", -8.0)
				combos[1 - who] = {"n": sim.f[who].combo, "dmg": sim.f[who].combo_dmg, "t": 100}
			"refill":
				_add_fx("ring", e["x"], -150.0, 18, {"col": Color("7fe07f")})
			"hit":
				views[who].hit_flash()
				var power: float = e["power"]
				var heavy := power >= 70.0
				_add_fx("spark", e["x"], e["y"], 14, {"size": clampf(0.55 + power / 100.0, 0.6, 1.7)})
				if heavy and rng.randf() < 0.45:
					_add_fx("word", e["x"], e["y"] - 70.0, 34, {"word": Fx.WORDS[rng.randi() % Fx.WORDS.size()],
						"col": Color("ffe14a"), "rot": rng.randf_range(-0.25, 0.25)})
				shake = maxf(shake, 12.0 if heavy else 5.0)
				var victim := sim.f[who]
				var att := sim.f[1 - who]
				if e.get("throw", false):
					Sfx.play("hit_throw", -4.0)
				elif e.get("super", false):
					Sfx.play("hit_super", -4.0)
				elif heavy:
					Sfx.play("hit_heavy", -5.0)
				elif power >= 45.0:
					Sfx.play("hit_mid", -7.0)
				else:
					Sfx.play("hit_light", -8.0)
				if e.get("special", false):
					var elem: String = att.def["element"]
					Sfx.play(ELEMENT_SFX.get(elem, "metal"), -9.0)
					_add_fx("elem", e["x"], e["y"], 26, {"elem": elem, "size": 1.25 if e.get("super", false) else 0.9})
				if victim.hp > 0 and power >= 40.0:
					_voice(who, "v_hurt", 0.85 if heavy else 0.4, 24)
				combos[1 - who] = {"n": victim.combo, "dmg": victim.combo_dmg, "t": 100}
			"block":
				_add_fx("block", e["x"], e["y"], 12)
				shake = maxf(shake, 3.0)
				Sfx.play("block")
				if e["power"] >= 70.0:
					Sfx.play("metal", -16.0, 1.4)
			"attack":
				var m: Dictionary = e["move"]
				if m["special"] and not m["super"]:
					_add_fx("word", e["x"], e["y"] - 330.0 * sim.f[who].sz, 46, {"word": m["name"].to_upper() + "!", "size": 0.5,
						"col": UI.CREAM, "rot": 0.0})
				Sfx.play("whoosh", -12.0, 1.3 if m["rank"] == 1 else 1.0)
				if m["super"]:
					pass  # the "super" event has its own yell
				elif m["special"]:
					_voice(who, "v_hah", 0.9, 14)
					if not m.has("proj"):
						Sfx.play(ELEMENT_SFX.get(sim.f[who].def["element"], "metal"), -13.0, 1.15)
				else:
					_voice(who, "v_hup", [0.0, 0.12, 0.35, 0.7][clampi(m["rank"], 0, 3)], 16, -11.0)
			"proj":
				var kind: String = e["kind"]
				if STRIKE_SFX.has(kind):
					Sfx.play("charge", -8.0)
				else:
					Sfx.play(PROJ_SFX.get(kind, "proj"), -7.0)
			"moo":
				Sfx.play("moo", -5.0, 1.15)
				_add_fx("word", 150.0 if e["side"] == 0 else FightSim.STAGE_W - 150.0, -230.0, 34, {"word": "MOO?!", "size": 0.7, "col": UI.CREAM, "rot": 0.0})
			"cowkick":
				Sfx.play("whoosh", -5.0, 0.8)
				if e["hit"]:
					shake = maxf(shake, 9.0)
					Sfx.play("hit_heavy", -5.0)
					_add_fx("word", 210.0 if e["side"] == 0 else FightSim.STAGE_W - 210.0, -250.0, 40, {"word": "KICK!", "col": Color("ff9a2e"), "rot": 0.12})
			"slip":
				Sfx.play("splash", -7.0, 1.4)
				_add_fx("word", e["x"], -220.0 * sim.f[who].sz, 40, {"word": "SQUELCH!", "size": 0.8, "col": Color("b8d060"), "rot": -0.1})
			"strike":
				if e["kind"] != "pile":
					shake = maxf(shake, 7.0)
				if who < 0:
					Sfx.play(HAZARD_SFX.get(e["kind"], "zap"), -5.0)
				else:
					Sfx.play(STRIKE_SFX.get(e["kind"], "zap"), -5.0)
			"jump":
				_add_fx("dust", e["x"], 0.0, 14)
				Sfx.play("jump", -14.0)
			"land":
				_add_fx("dust", e["x"], 0.0, 14)
				Sfx.play("land", -10.0)
			"dash":
				_add_fx("dust", e["x"], 0.0, 16)
				Sfx.play("whoosh", -12.0, 0.8)
			"down":
				_add_fx("dust", e["x"], 0.0, 20, {"size": 1.6})
				shake = maxf(shake, 7.0)
				Sfx.play("land", -4.0, 0.7)
			"teleport":
				_add_fx("ring", e["x"], -140.0, 16, {"col": Color("b86af0")})
				Sfx.play("proj", -8.0, 0.6)
			"poison":
				_add_fx("word", e["x"], -290.0 * sim.f[who].sz, 46, {"word": "POISONED!", "size": 0.7, "col": Color("8ae05a"), "rot": -0.08})
			"antidote":
				_add_fx("word", e["x"], -300.0 * sim.f[who].sz, 50, {"word": "I'M IMMUNE!", "size": 0.7, "col": Color("8affc8"), "rot": 0.06})
			"heal":
				var top := -150.0 * sim.f[who].sz
				_add_fx("heal", e["x"], top, 70, {})
				_add_fx("ring", e["x"], top, 26, {"col": Color("7fe07f"), "size": 1.6})
				_add_fx("word", e["x"], -330.0 * sim.f[who].sz, 60, {"word": "ALL BETTER!", "size": 0.8, "col": Color("8affa0"), "rot": -0.06})
				Sfx.play("chime", -5.0, 1.1)
				Sfx.play("bloop", -6.0, 0.8)
			"reflect":
				_add_fx("block", e["x"] + sim.f[who].facing * 80.0, -190.0, 16, {"size": 1.5})
				_add_fx("word", e["x"] + sim.f[who].facing * 60.0, -330.0, 40, {"word": "RETURN TO SENDER!", "size": 0.6, "col": Color("a8e4ff"), "rot": 0.0})
				shake = maxf(shake, 6.0)
				Sfx.play("metal", -5.0, 1.3)
				Sfx.play("chime", -8.0, 1.3)
			"glare":
				_add_fx("glare", e["x"] + sim.f[who].facing * 105.0 * sim.f[who].sz, -205.0 * sim.f[who].sz, 26, {"dir": sim.f[who].facing})
				Sfx.play("grind", -5.0)
			"splash", "clash":
				_add_fx("ring", e["x"], e["y"], 14, {"col": Color("fff2a8"), "size": 0.7})
				if e["t"] == "splash" and SPLASH_SFX.has(e.get("kind", "")):
					Sfx.play(SPLASH_SFX[e["kind"]], -9.0)
				else:
					Sfx.play("block", -10.0, 0.7)
			"grab":
				Sfx.play("whoosh", -6.0, 0.7)
			"round":
				if sim.tiebreak:
					tiebreak_line = TIEBREAK_LINES[rng.randi() % TIEBREAK_LINES.size()]
			"super":
				super_name = e["name"]
				Sfx.play("super", -4.0)
				voice_cool[who] = 0
				_voice(who, "v_yell", 1.0, 30, -6.0)
				_bark(who, Banter.line(sim.f[who].def["id"], "super"), FightSim.SUPER_FREEZE + 50)
			"ko":
				if e["how"] == "ko" and e["winner"] == 0 and sim.arena.hazard == "mares":
					feast_t = 0
				if e["how"] == "ko":
					ko_flash = 1.0
					shake = 18.0
					Sfx.play("ko", -2.0)
					Sfx.play("st_ko", -6.0)
					for i in 2:
						if sim.f[i].hp <= 0:
							voice_cool[i] = 0
							_voice(i, "v_ko", 1.0, 60, -6.0)
					if stage_id in CROWDS:
						Sfx.play("crowd", -9.0)
				else:
					Sfx.play("gong", -6.0)
			"match_over":
				over_t = 0
				menu_sel = 0
				if e["winner"] >= 0:
					quote = Banter.win_quote(sim.f[e["winner"]].def, sim.f[1 - e["winner"]].def["id"], rng)
				# A fanfare when a human (or, in watch mode, anyone) wins.
				if e["winner"] >= 0 and (cpus[e["winner"]] == null or cpus[0] != null):
					Music.play("victory")
				else:
					Music.stop()
				_match_over(e["winner"])


# The end of a match: what's recorded, and what can be done next.
func _match_over(winner: int) -> void:
	Progress.record_fight()
	if mode == "cpu" and winner == 0:
		if challenged:
			var them: String = sim.f[1].def["id"]
			Progress.record_challenger(them)
			over_note = Banter.CHALLENGE[them]["beaten"]
			if encore:
				over_items = ["SEE THE ENDING"]
		else:
			_expect_challenger(Progress.challenger(sim.f[0].def["id"], sim.f[1].def["id"]))
	elif challenged:
		over_note = Banter.CHALLENGE[sim.f[1].def["id"]]["waiting"]
		over_items = ["TRY AGAIN", "SEE THE ENDING" if encore else "MAIN MENU"]
	var s: Dictionary = game.session
	if story and winner == 0:
		var st: Dictionary = s["story"]
		var f := Story.fight(s)
		if not st.has("log"):
			st["log"] = []
		st["log"].append({"opp": f["opp"], "stage": f["stage"], "kind": f["kind"], "rounds": [sim.f[0].wins, sim.f[1].wins],
			"hp": float(sim.f[0].hp) / sim.f[0].max_hp, "perfect": perfects[0], "tries": st["tries"]})
		var last: bool = st["idx"] == Story.FIGHTS - 1
		over_items = ["SEE THE ENDING" if last else "NEXT FIGHT", "MAIN MENU"]
		if last:
			challenge_at = 210   # the final opponent's last word needs reading first
			_expect_challenger(Progress.challenger(st["me"], f["opp"], true))
	elif story:
		over_items = ["CONTINUE", "GIVE UP"]
	elif labour:
		var l: Dictionary = Labours.LIST[s["labour"]["idx"]]
		if winner == 0:
			Labours.won(s)
			over_note = "LABOUR COMPLETE:  " + String(l["name"]).to_upper()
			over_items = ["HEAR THE SONG", "LABOURS"] if s.has("pending_chronicle") else ["LABOURS", "MAIN MENU"]
		else:
			over_note = "THE LABOUR IS NOT DONE YET."
			over_items = ["TRY AGAIN", "LABOURS"]
	elif tour:
		if winner >= 0:
			var side: Dictionary = Tournament.entrant(s, winner)
			over_note = "%s GOES THROUGH!" % String(side["name"]).to_upper()
			over_items = ["NEXT MATCH"]
		else:
			over_note = "A DRAW!  THE CROWD DEMANDS A REMATCH."
			over_items = ["REMATCH"]


func _expect_challenger(id: String) -> void:
	challenger = id
	if id != "":
		over_items = ["FIGHT " + Roster.get_def(id)["name"].to_upper(), "NOT TODAY"]


func _menu(items: Array) -> void:
	var gap := 40.0 if paused else 50.0
	var top := 572.0 if paused else (530.0 if story and sim.match_winner != 0 else 470.0)
	if _curtained():
		top = CHALLENGE_ROWS[0]
		gap = CHALLENGE_ROWS[1]
	var hit := Touch.row(top, gap, items.size(), 340.0, 940.0)
	if hit >= 0:
		menu_sel = hit
		Touch.pick()
	var d := Controls.menu_dir().y
	if d != 0:
		menu_sel = posmod(menu_sel + d, items.size())
		Sfx.play("move")
	if not Controls.confirm():
		return
	Sfx.play("ok")
	if challenged and items[menu_sel] in ["CHANGE FIGHTERS", "QUIT TO MENU", "MAIN MENU"]:
		# Walking away: a locked fighter can't stay picked, nor a journey's song wait to be sung.
		game.session["ids"] = [game.session["ids"][0], "zeus" if game.session["ids"][1] == "hera" else "athena"]
		if encore:
			game.session.erase("pending_chronicle")
	match items[menu_sel]:
		"FIGHT HERA", "FIGHT PERSEUS":
			if story:
				# The journey is won whatever happens now.
				Story.advance(game.session)
				_finish_story()
				game.session["mode"] = "cpu"
				game.session["encore"] = true
			game.session["ids"] = [game.session["ids"][0], challenger]
			game.session["costumes"] = [game.session["costumes"][0], 0]
			game.goto("fight")
		"NOT TODAY":
			if story:
				Story.advance(game.session)
				_finish_story()
			game.goto("ending" if story else "title")
		"RESUME":
			paused = false
		"CONTROLS":
			controls = ControlsScreen.new()
			controls.closed.connect(_close_controls)
			add_child(controls)
		"NEXT FIGHT", "SEE THE ENDING":
			if encore:
				game.goto("ending")
			elif Story.advance(game.session):
				_finish_story()
				game.goto("ending")
			else:
				game.goto("versus")
		"TRY AGAIN":
			game.session["encore"] = encore
			game.goto("fight")
		"LABOURS":
			game.goto("labours")
		"HEAR THE SONG":
			game.session["after_chronicle"] = "labours"
			game.goto("chronicle")
		"NEXT MATCH":
			Tournament.record(game.session, sim.match_winner)
			game.goto("tournament")
		"EXIT GAME", "EXIT TO EMULATIONSTATION":
			get_tree().quit()
		"CONTINUE":
			Story.use_continue(game.session)
			game.goto("fight")
		"GIVE UP":
			game.goto("title")
		"REMATCH":
			game.goto("fight")
		"CHANGE FIGHTERS":
			game.goto("select")
		"QUIT TO MENU", "MAIN MENU":
			game.goto("title")


func _close_controls() -> void:
	controls.queue_free()
	controls = null


# The journey is over: unlocks, and the chronicle of it.
func _finish_story() -> void:
	var s: Dictionary = game.session
	var st: Dictionary = s["story"]
	Progress.record_story(st["me"])
	var song := Chronicle.story(st["me"], st.get("log", []), st["continues"])
	Progress.add_chronicle(song["title"], song["lines"])
	s["pending_chronicle"] = song
	s["after_chronicle"] = "title"


func _training_menu() -> void:
	var hit := Touch.row(TRAINING_ROWS[0], TRAINING_ROWS[1], Training.ITEMS.size(), 640.0, 1220.0)
	if hit >= 0:
		menu_sel = hit
		Touch.pick()
	var d := Controls.menu_dir()
	if d.y != 0:
		menu_sel = posmod(menu_sel + d.y, Training.ITEMS.size())
		Sfx.play("move")
	if d.x != 0:
		if trainer.choose(menu_sel, d.x, sim) == "":
			Sfx.play("move")
		return
	if not Controls.confirm():
		return
	Sfx.play("ok")
	match trainer.choose(menu_sel, 0, sim):
		"RESUME":
			paused = false
		"RESET POSITIONS":
			_new_sim()
			for i in 2:
				views[i].update(sim.f[i], sim, time)
			paused = false
		"CONTROLS":
			controls = ControlsScreen.new()
			controls.closed.connect(_close_controls)
			add_child(controls)
		"CHANGE FIGHTERS":
			game.goto("select")
		"MAIN MENU":
			game.goto("title")


# Story mode: after a loss the player has a few seconds to choose to continue.
func _counting() -> bool:
	return story and sim.phase == FightSim.Phase.OVER and sim.match_winner != 0 and over_t > 50 and gave_up < 0


func _count_left() -> int:
	return CONTINUE_SECS - (over_t - 50) / 60


# --- drawing ---------------------------------------------------------------

func _screen(wx: float, wy: float, off: Vector2) -> Vector2:
	return Vector2(wx - cam_x, FLOOR + wy) + off


# The Pi build: move the Layers, and repaint one of them (see `cycle`).
func _update_layers() -> void:
	if sim.f.size() < 2:
		return
	tick += 1
	_off = Vector2(sin(time * 71.0), cos(time * 53.0)) * shake
	var turn := tick % cycle
	if turn == 2 % cycle or tick == 1:
		_stage_cam = cam_x - _off.x
		stage_layer.queue_redraw()
	shade_layer.queue_redraw()
	var front := 0 if _front_is_0() else 1
	for i in 2:
		var f := sim.f[i]
		views[i].layer.visible = not _gone(i)
		views[i].layer.z_index = -1 if i == front else -2
		views[i].place(f, _screen(f.x, f.y, _off), time, turn == i % cycle)


# Which fighter is drawn in front: the one attacking or grabbing.
func _front_is_0() -> bool:
	return not (sim.f[0].st in [FighterSim.St.ATTACK, FighterSim.St.GRAB] and sim.f[1].st != FighterSim.St.ATTACK)


func _draw_superfreeze(ci: CanvasItem, off: Vector2) -> void:
	if sim.superfreeze > 0:
		ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.02, 0.0, 0.08, 0.6))
		var o := sim.f[sim.super_owner]
		var c := _screen(o.x, -150.0 * o.sz, off)
		for i in 18:
			var a := i * TAU / 18.0 + time * 2.0
			var d := Vector2(cos(a), sin(a))
			ci.draw_line(c + d * 120.0, c + d * 1500.0, Color(1, 0.85, 0.3, 0.35), 14.0)


func _paint_stage(ci: CanvasItem, cam: float) -> void:
	StageArt.draw(ci, stage_id, cam, time)
	if sim.arena != null and sim.arena.hazard == "mares":
		var out: Array = range(4) if feast_t >= 30 else []
		for s in sim.arena.strikes:
			if s["kind"] == "mare" and s["delay"] < 50:
				out.append(s["mare"])
		StageArt.mares(ci, cam, time, sim.arena.tame, out)
	elif stage_id == "stables":
		StageArt.end_cows(ci, cam, time, sim.arena.cows if sim.arena != null and not sim.arena.cows.is_empty() else IDLE_COWS)


# Is fighter i hidden (Diomedes, once the dust has him)?
func _gone(i: int) -> bool:
	return i == 1 and feast_t >= Fx.FEAST_HIDE


func _paint_shade(ci: CanvasItem) -> void:
	_draw_superfreeze(ci, _off)
	for i in 2:
		if _gone(i):
			continue
		var f := sim.f[i]
		Rig.draw_shadow(ci, Vector2(_screen(f.x, f.y, _off).x, FLOOR + _off.y), -f.y, f.sz)


func _draw() -> void:
	if sim.f.size() < 2:
		return
	if _curtained():
		_draw_challenge()
		return
	var t0 := Time.get_ticks_usec()
	var off := Vector2(sin(time * 71.0), cos(time * 53.0)) * shake
	if UI.AA:
		_paint_stage(self, cam_x - off.x)
	var t1 := Time.get_ticks_usec()
	PerfLog.parts["stage"] += t1 - t0
	if UI.AA:
		_draw_superfreeze(self, off)
		for i in ([0, 1] if _front_is_0() else [1, 0]):
			if _gone(i):
				continue
			var f := sim.f[i]
			views[i].draw(self, f, _screen(f.x, f.y, off), FLOOR + off.y, time)
	var t2 := Time.get_ticks_usec()
	PerfLog.parts["fighters"] += t2 - t1
	for p in sim.projs:
		Fx.projectile(self, p, _screen(p["x"], p["y"], off), FLOOR, time)
	for st in sim.arena.strikes:
		# A charge from off-screen is announced at the screen's edge instead.
		if st["delay"] <= 0 or st["warn_x"]:
			Fx.projectile(self, st, _screen(st["x"], st["y"], off), FLOOR, time)
	_draw_arena(off)
	if feast_t >= 0:
		Fx.feast(self, _screen(sim.f[1].x, 0.0, off), feast_t, time)
	for e in fx:
		var pos := _screen(e["wx"], e["wy"], off)
		e["x"] = pos.x
		e["y"] = pos.y
		Fx.effect(self, e)
	_draw_talk(off)
	var t3 := Time.get_ticks_usec()
	PerfLog.parts["fx"] += t3 - t2
	if ko_flash > 0.0:
		draw_rect(Rect2(0, 0, UI.W, UI.H), Color(1, 1, 1, ko_flash * 0.8))

	_draw_hud()
	if training:
		trainer.draw(self, sim, cam_x - off.x, FLOOR + off.y)
		if trainer.moves and not paused:
			_draw_moves_strip()
	if talk_i < talk.size():
		if Touch.active:
			UI.centered(self, 650, "TAP TO SKIP", 26, Color("c8d0e8"))
		else:
			UI.centered(self, 700, "%s: SKIP" % Controls.ok_label(), 20, Color("9aa4c0"))
	else:
		_draw_banner()
	if paused and controls == null:
		_draw_pause()
	elif sim.phase == FightSim.Phase.OVER:
		_draw_over()
	var t4 := Time.get_ticks_usec()
	PerfLog.parts["hud"] += t4 - t3
	PerfLog.frame_us += t4 - t0
	PerfLog.draws += 1


# Speech bubbles: the face-off's current line, or what someone shouts mid-fight.
func _draw_talk(off: Vector2) -> void:
	if talk_i < talk.size():
		var text: String = talk[talk_i][1]
		_speech(talk[talk_i][0], text, mini(text.length(), talk_t * 2), off, 30)
		return
	for i in 2:
		var b: Dictionary = barks[i]
		if not b.is_empty() and not paused and sim.phase != FightSim.Phase.OVER:
			_speech(i, b["text"], b["text"].length(), off, 26)


func _speech(who: int, text: String, shown: int, off: Vector2, size: int) -> void:
	var f := sim.f[who]
	var head := _screen(f.x, f.y - 300.0 * f.sz, off)
	var lines := UI.wrap(text, size, 340.0)
	var w := 0.0
	for l in lines:
		w = maxf(w, UI.width(l, size))
	var r := Rect2(0, 0, w + 44.0, lines.size() * size * 1.18 + 26.0)
	# Off to the fighter's outer side, so the two bubbles never cover each other.
	var side := -1.0 if f.x < sim.f[1 - who].x else 1.0
	r.position = Vector2(head.x + side * 40.0 - (r.size.x if side < 0 else 0.0), head.y - r.size.y - 40.0)
	r.position.x = clampf(r.position.x, 12.0, UI.W - r.size.x - 12.0)
	r.position.y = clampf(r.position.y, 120.0, UI.H - r.size.y - 140.0)
	UI.bubble(self, r, head + Vector2(side * 10.0, -6.0), lines, size, shown)


func _draw_hud() -> void:
	for i in 2:
		var f := sim.f[i]
		var x := BAR_X if i == 0 else UI.W - BAR_X - BAR_W
		var ratio := clampf(float(f.hp) / f.max_hp, 0.0, 1.0)
		# Both bars drain toward the outside edge, away from the timer.
		draw_rect(Rect2(x - 5, BAR_Y - 5, BAR_W + 10, BAR_H + 10), UI.INK)
		draw_rect(Rect2(x, BAR_Y, BAR_W, BAR_H), Color("5a1420"))
		var lag_w: float = BAR_W * hp_lag[i]
		var hp_w := BAR_W * ratio
		var low := ratio < 0.25 and fposmod(time, 0.4) < 0.2
		var col := Color("ff5a3a") if low else Color("ffd23a")
		if i == 0:
			draw_rect(Rect2(x + BAR_W - lag_w, BAR_Y, lag_w, BAR_H), Color("f2f2f2"))
			draw_rect(Rect2(x + BAR_W - hp_w, BAR_Y, hp_w, BAR_H), col)
		else:
			draw_rect(Rect2(x, BAR_Y, lag_w, BAR_H), Color("f2f2f2"))
			draw_rect(Rect2(x, BAR_Y, hp_w, BAR_H), col)
		# A notch between the shares of several bodies.
		var bodies: int = f.def.get("bodies", []).size()
		for k in range(1, bodies):
			var nx := BAR_W * k / bodies
			draw_rect(Rect2(x + (BAR_W - nx if i == 0 else nx) - 3, BAR_Y - 5, 6, BAR_H + 10), UI.INK)
		draw_rect(Rect2(x, BAR_Y, BAR_W, 7), Color(1, 1, 1, 0.3))
		draw_rect(Rect2(x, BAR_Y + BAR_H - 6, BAR_W, 6), Color(0, 0, 0, 0.18))
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		UI.text(self, Vector2(x, BAR_Y + BAR_H + 34), f.def["name"].to_upper(), 30, UI.CREAM, align, BAR_W)
		var name_w := UI.width(f.def["name"].to_upper(), 30)
		var tag_x := x + name_w + 14.0 if i == 0 else x + BAR_W - name_w - 14.0 - UI.width(_label(i), 22)
		UI.text(self, Vector2(tag_x, BAR_Y + BAR_H + 32), _label(i), 22, UI.P_COL[i].lightened(0.3))
		for w in mini(sim.wins_needed[i], 4):
			var wx := (UI.W * 0.5 - 86.0 - w * 30.0) if i == 0 else (UI.W * 0.5 + 86.0 + w * 30.0)
			draw_circle(Vector2(wx, BAR_Y + BAR_H + 22), 11.0, UI.INK, true, -1.0, UI.AA)
			draw_circle(Vector2(wx, BAR_Y + BAR_H + 22), 7.5, UI.GOLD if f.wins > w else Color("4a4458"), true, -1.0, UI.AA)

		# Super meter.
		var mw := 280.0
		# On a touchscreen, in from the corners, where the thumbs are.
		var inset := 345.0 if Touch.active else 60.0
		var mx := inset if i == 0 else UI.W - inset - mw
		var full := f.meter >= FighterSim.MAX_METER
		draw_rect(Rect2(mx - 4, 672, mw + 8, 26), UI.INK)
		draw_rect(Rect2(mx, 676, mw, 18), Color("23283c"))
		var fill := mw * f.meter / FighterSim.MAX_METER
		var mcol := (Color("ffe14a") if fposmod(time, 0.3) < 0.15 else Color("ff9a2e")) if full else Color("3fc8f0")
		draw_rect(Rect2(mx if i == 0 else mx + mw - fill, 676, fill, 18), mcol)
		UI.text(self, Vector2(mx, 664), "SUPER READY!" if full else "SUPER", 22, UI.GOLD if full else Color("9aa4c0"), align, mw)

		# Combo counter on the attacker's side.
		var c: Dictionary = combos[i]
		if c["t"] > 0 and c["n"] >= 2:
			var a := minf(1.0, c["t"] / 20.0)
			var cx := 40.0 if i == 0 else UI.W - 440.0
			UI.text(self, Vector2(cx, 230), "%d HITS!" % c["n"], 64, Color(UI.GOLD, a), align, 400)
			UI.text(self, Vector2(cx, 262), "%d DAMAGE" % c["dmg"], 26, Color(UI.CREAM, a), align, 400)

	# Timer.
	var tc := Vector2(UI.W * 0.5, BAR_Y + 18)
	draw_circle(tc, 50.0, UI.INK, true, -1.0, UI.AA)
	draw_circle(tc, 44.0, Color("2a3350"), true, -1.0, UI.AA)
	draw_arc(tc, 44.0, 0.0, TAU, 40, UI.GOLD, 4.0, UI.AA)
	var secs := sim.seconds_left()
	var clock := "--" if training else "%02d" % secs
	UI.text(self, Vector2(tc.x - 60, tc.y + (22 if secs < 100 else 17)), clock, 58 if secs < 100 else 44, UI.RED if secs <= 10 and not training else UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120)
	_draw_blessings(tc + Vector2(0, 74))


func _big(text: String, y: float, size: int, col: Color, pop_t: int) -> void:
	var pop := 1.0 + 0.7 * maxf(0.0, 1.0 - pop_t / 9.0)
	var w := UI.width(text, size)
	draw_set_transform(Vector2(UI.W * 0.5, y), -0.04, Vector2(pop, pop))
	UI.text(self, Vector2(-w * 0.5, 0), text, size, col, HORIZONTAL_ALIGNMENT_LEFT, -1, size / 5)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_banner() -> void:
	var t := sim.phase_t
	match sim.phase:
		FightSim.Phase.INTRO:
			if t < 70 and sim.tiebreak:
				# A draw couldn't settle it, so they go again.
				_big(tiebreak_line, 360, 104, UI.GOLD, t)
				_big("ROUND %d" % sim.round_no, 450, 60, UI.CREAM, t - 8)
			elif t < 70:
				var final: bool = sim.f[0].wins == sim.wins_needed[0] - 1 and sim.f[1].wins == sim.wins_needed[1] - 1
				_big("FINAL ROUND" if final else "ROUND %d" % sim.round_no, 360, 130, UI.CREAM, t)
			else:
				_big("FIGHT!", 370, 190, UI.GOLD, t - 70)
		FightSim.Phase.FIGHT:
			if sim.superfreeze > 0:
				_big(super_name.to_upper() + "!", 250, 92, UI.GOLD, FightSim.SUPER_FREEZE - sim.superfreeze)
		FightSim.Phase.KO:
			if t < 90:
				if sim.end_how == "time":
					_big("TIME UP", 370, 170, UI.CREAM, t)
				else:
					_big("DOUBLE K.O.!" if sim.round_winner < 0 else "K.O.!", 380, 220, UI.RED, t)
			elif sim.round_winner < 0:
				_big("DRAW", 370, 170, UI.CREAM, t - 90)
				if not sim.draw_counted:
					_big("NOBODY SCORES. GO AGAIN!", 460, 56, UI.GOLD, t - 100)
			else:
				var w := sim.f[sim.round_winner]
				_big(w.def["name"].to_upper() + " WINS", 350, 130, UI.GOLD, t - 90)
				if w.hp == w.max_hp:
					_big("PERFECT!", 450, 90, UI.CREAM, t - 100)


func _move_list(i: int, x: float, y: float) -> void:
	var d: Dictionary = sim.f[i].def
	UI.text(self, Vector2(x, y), "%s  -  %s" % [d["name"].to_upper(), _label(i)], 34, UI.P_COL[i].lightened(0.35))
	var rows := [["SPECIAL", "sn", "or  D, DF, F + PUNCH"], ["FWD / BACK + SPECIAL", "sf", "or  F, D, DF + PUNCH"],
		["DOWN + SPECIAL", "sd", "or  D, DB, B + KICK"], ["SPECIAL IN THE AIR", "sa", ""]]
	var btn := _button_names(i)
	var yy := y + 36.0
	for r in rows:
		if not d["specials"].has(r[1]):
			continue
		UI.text(self, Vector2(x, yy), d["specials"][r[1]]["name"].to_upper(), 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
		UI.text(self, Vector2(x + 20, yy + 22), _with_buttons(r[0] + "    " + r[2], btn), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 2)
		yy += 50.0
	# Throws: the same for everyone.
	UI.text(self, Vector2(x, yy), "THROW", 24, Color("7fd8ff"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	UI.text(self, Vector2(x + 76, yy), _with_buttons("UP CLOSE:  FWD OR BACK + HEAVY", btn), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 2)
	# The super last, under everything it builds from.
	UI.text(self, Vector2(x, yy + 28), "SUPER: " + d["super"]["name"].to_upper(), 26, Color("ff9a2e"), HORIZONTAL_ALIGNMENT_LEFT, -1, 3)
	UI.text(self, Vector2(x + 20, yy + 50), _with_buttons(d["super_cmd"]["label"], btn) + "   with a full meter", 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, -1, 2)
	if cpus[i] != null or Touch.active:
		return
	var dev := Controls.pad_of(i)
	var pad_type: String = Controls.pad_types[dev] if dev in Input.get_connected_joypads() else ""
	var lines := []
	if pad_type != "":
		lines = Pads.summary(pad_type, Controls.binds_for(dev))
	if lines.size() < 2:
		lines.append("MOVE %s    PUNCH %s   KICK %s   HEAVY %s   SPECIAL %s" % [Controls.move_label(i),
			Controls.attack_label(i, "p"), Controls.attack_label(i, "k"), Controls.attack_label(i, "h"), Controls.attack_label(i, "s")])
	for n in lines.size():
		UI.text(self, Vector2(x, yy + 78 + n * 22), lines[n], 18, Color("9aa4c0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 2)


# What player i presses for each attack, to name in the move list: their
# gamepad's button (its first one, if an attack has several: the line under
# the list names them all) or keyboard key. Empty for a CPU player, and an
# arcade pad's buttons have no names, so it keeps the plain words.
func _button_names(i: int) -> Dictionary:
	var out := {}
	if cpus[i] != null or Touch.active:
		return out
	var dev := Controls.pad_of(i)
	var pad := dev in Input.get_connected_joypads()
	var type: String = Controls.pad_types[dev]
	if pad and Pads.TYPES[type].has("rows"):
		return out
	for a in ["p", "k", "h", "s"]:
		var ids: Array = Controls.binds_for(dev).get(a, []) if pad else []
		var name := (Pads.label(type, ids[0]) if not ids.is_empty() else "") if pad else Controls.attack_label(i, a)
		if name != "":
			out[Pads.ACTION_NAMES[a]] = name
	return out


# "D, DF, F + PUNCH" -> "D, DF, F + PUNCH (X)", for each attack word in `text`
# (any case, as the super commands are written "down, down + Special").
static func _with_buttons(text: String, names: Dictionary) -> String:
	for word: String in names:
		var re := RegEx.create_from_string("(?i)\\b(" + word + ")\\b")
		text = re.sub(text, "$1 (" + names[word] + ")", true)
	return text


func _draw_menu_items(items: Array, y: float, gap := 50.0) -> void:
	for i in items.size():
		var sel := i == menu_sel
		var big := 44 if gap >= 50.0 else 38
		UI.text(self, Vector2(0, y + i * gap), ("> %s <" % items[i]) if sel else items[i], big if sel else big - 8,
			UI.GOLD if sel else UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, UI.W)


# Training: player 1's moves and how to do each, between the two super meters.
# The one being done lights up.
func _draw_moves_strip() -> void:
	if strip.is_empty() or Engine.get_physics_frames() % 60 == 0:   # (a controller may have come or gone)
		var btn := _button_names(0)
		var d: Dictionary = sim.f[0].def
		strip = []
		for r in [["sn", "SPECIAL"], ["sf", "FWD + SPECIAL"], ["sd", "DOWN + SPECIAL"], ["sa", "IN THE AIR: SPECIAL"]]:
			if d["specials"].has(r[0]):
				strip.append([d["specials"][r[0]]["name"], _with_buttons(r[1], btn), UI.GOLD])
		strip.append(["Throw", _with_buttons("UP CLOSE: FWD + HEAVY", btn), Color("7fd8ff")])
		strip.append([d["super"]["name"], _with_buttons(d["super_cmd"]["label"], btn), Color("ff9a2e")])
	# On a touchscreen the meters sit there instead, so it goes up under the clock.
	var box := Rect2(352, 160 if Touch.active else 626, 576, 90)
	draw_rect(box, Color(0.05, 0.04, 0.1, 0.8))
	draw_rect(box, UI.INK, false, 3.0)
	var me := sim.f[0]
	var doing: String = me.move["name"] if me.st == FighterSim.St.ATTACK else ""
	var w := box.size.x / 3.0
	for k in strip.size():
		var at := box.position + Vector2(k % 3 * w, 21 + k / 3 * 43)
		var row: Array = strip[k]
		if row[0] == doing:
			draw_rect(Rect2(at + Vector2(3, -18), Vector2(w - 6, 41)), Color(row[2], 0.35))
		for line in [[row[0].to_upper(), 20, 0.0, row[2]], [row[1].to_upper(), 17, 18.0, UI.CREAM]]:
			var size: int = line[1]
			while size > 11 and UI.width(line[0], size) > w - 14.0:
				size -= 1
			UI.text(self, at + Vector2(0, line[2]), line[0], size, line[3], HORIZONTAL_ALIGNMENT_CENTER, w, 2)


func _draw_training_menu() -> void:
	# Player 1's moves on the left, the options on the right.
	UI.centered(self, 92, "TRAINING", 80, UI.GOLD)
	_move_list(0, 60, 180)
	for i in Training.ITEMS.size():
		var on := i == menu_sel
		var text := trainer.label(i)
		UI.text(self, Vector2(620, TRAINING_ROWS[0] + i * TRAINING_ROWS[1]), ("> %s <" % text) if on and not text.contains("<") else text,
			40 if on else 32, UI.GOLD if on else UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 620)
	UI.centered(self, 640, "THE DUMMY'S HEALTH REFILLS AFTER EACH COMBO.  HITBOXES: BLUE = BODY, RED = ATTACK, ORANGE = PROJECTILE.", 18, Color("9aa4c0"))
	UI.centered(self, 690, "UP / DOWN: CHOOSE     LEFT / RIGHT: CHANGE     %s: SELECT     %s: RESUME" % [Controls.ok_label(), Controls.back_label()], 18, Color("9aa4c0"))


# Gods and hazards: the flooded floor, Ares' red rage, charges coming in from
# the edge of the screen, and what the gods are announcing.
func _draw_arena(off: Vector2) -> void:
	var ar := sim.arena
	if ar.slick > 0:
		var pts := PackedVector2Array()
		for k in 33:
			var x := k * UI.W / 32.0
			pts.append(Vector2(x, FLOOR - 14.0 + sin(time * 3.0 + (x + cam_x) * 0.03) * 5.0 + off.y))
		pts.append(Vector2(UI.W, UI.H))
		pts.append(Vector2(0, UI.H))
		draw_colored_polygon(pts, Color(0.25, 0.6, 0.95, 0.38))
		draw_polyline(pts.slice(0, 33), Color(0.85, 0.95, 1.0, 0.8), 3.0)
	if ar.rage > 0:
		var a := 0.16 + 0.08 * sin(time * 8.0)
		for k in 4:
			var w := 60.0 - k * 14.0
			draw_rect(Rect2(0, 0, w, UI.H), Color(0.9, 0.1, 0.05, a * 0.5))
			draw_rect(Rect2(UI.W - w, 0, w, UI.H), Color(0.9, 0.1, 0.05, a * 0.5))
	for st in ar.strikes:
		if st["delay"] > 0 and not st["warn_x"] and fposmod(time, 0.3) < 0.2:
			var left: bool = st["x"] < cam_x + UI.W * 0.5
			var y: float = FLOOR + (st["y"] if st["anchor"] == "" else -st["h"] * 0.5)
			var x := 40.0 if left else UI.W - 40.0
			var d := 1.0 if left else -1.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - d * 24.0, y - 34), Vector2(x + d * 30.0, y), Vector2(x - d * 24.0, y + 34)]), Color("ff5a2a"))
			draw_polyline(PackedVector2Array([Vector2(x - d * 24.0, y - 34), Vector2(x + d * 30.0, y), Vector2(x - d * 24.0, y + 34), Vector2(x - d * 24.0, y - 34)]), UI.INK, 4.0)
	if not announce.is_empty() and talk_i >= talk.size():
		var t: int = announce["t"]
		if announce["big"]:
			if t < 80:
				_big(announce["text"], 250, 64, announce["col"], t)
		elif fposmod(time, 0.5) < 0.38:
			UI.centered(self, 196, announce["text"], 36, announce["col"])


# Under the timer: which god's blessing (or curse) is on, and for how long.
func _draw_blessings(at: Vector2) -> void:
	var ar := sim.arena
	if ar.hazard == "mares":
		# One disc per mare: red-eyed while she's hungry, ticked once she's tame.
		for k in 4:
			var c := at + Vector2((k - 1.5) * 30.0, 14.0)
			var fed: bool = k in ar.tame
			draw_circle(c, 13.0, Color("7fe07f") if fed else UI.INK, true, -1.0, UI.AA)
			draw_circle(c, 10.0, Beasts.MARES[k]["body"], true, -1.0, UI.AA)
			if fed:
				draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1, 5), c + Vector2(6, -5)]), Color("1f7a2f"), 4.0, UI.AA)
			else:
				draw_circle(c, 3.5, Color("ff3a2a"), true, -1.0, UI.AA)
	var list := []
	if ar.slick > 0 and ar.slick < Arena.EFFECT + 1:
		list.append(["FLOOD", Color("3fa8f0"), ar.slick])
	if ar.haste > 0:
		list.append(["HASTE", Color("c8f0e0"), ar.haste])
	if ar.rage > 0:
		list.append(["RAGE", Color("f2502e"), ar.rage])
	for k in list.size():
		var y := at.y + k * 30.0
		var w := 120.0
		draw_rect(Rect2(at.x - w * 0.5 - 3, y - 3, w + 6, 26), UI.INK)
		draw_rect(Rect2(at.x - w * 0.5, y, w * float(list[k][2]) / Arena.EFFECT, 20), Color(list[k][1], 0.85))
		UI.text(self, Vector2(at.x - w * 0.5, y + 18), list[k][0], 20, UI.INK if list[k][0] == "HASTE" else UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, w, 0)


func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.02, 0.08, 0.82))
	if training:
		_draw_training_menu()
		return
	UI.centered(self, 100, "PAUSED", 90, UI.GOLD)
	_move_list(0, 70, 170)
	_move_list(1, 690, 170)
	UI.centered(self, 530, "PUNCH > KICK > HEAVY CHAINS INTO A COMBO.  HOLD BACK TO BLOCK.  THROWS BEAT BLOCKING.", 20, Color("9aa4c0"))
	_draw_menu_items(pause_items, 572, 40.0)
	if Touch.active:
		return
	UI.centered(self, 710, "%s OR START: CHOOSE     %s OR SELECT: RESUME     SELECT + START: QUIT GAME" % [Controls.ok_label(), Controls.back_label()], 18, Color("9aa4c0"))


# HERA (or PERSEUS) ENTERS THE ARENA. Sounds and the landing's jolt, `t` frames
# in. Once the curtain has closed nothing behind it is drawn, which keeps the
# entrance smooth.
func _challenge_step(t: int) -> void:
	if t == 0:
		Sfx.play("gong", -3.0)
		Sfx.play("super", -4.0)
	elif t == CURTAIN:
		for c in get_children():
			if c is Layer or c is Portrait:
				c.visible = false
	elif t == TOUCHDOWN:
		Sfx.play("v_yell", -4.0, Roster.get_def(challenger)["voice"])
		if challenger == "perseus":
			shake = 14.0
			Sfx.play("hit_heavy", -8.0)


func _curtained() -> bool:
	return challenger != "" and sim.phase == FightSim.Phase.OVER and over_t >= challenge_at + CURTAIN


# Perseus swoops down on his winged sandals, lands in a crouch and raises his
# sword; Hera glides in and opens her tail.
func _draw_challenge() -> void:
	var t := float(over_t - challenge_at)
	var u := minf(1.0, t / CURTAIN)
	draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.12, 0.17, u))
	# Slow beams of light turning behind them.
	var mid := Vector2(UI.W * 0.5, 330)
	for k in 10:
		var ang := k * TAU / 10.0 + time * 0.12
		draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(ang) * 900.0, mid + Vector2.from_angle(ang + 0.3) * 900.0]),
			Color(0.3, 0.9, 0.8, 0.07 * u))
	var def := Roster.get_def(challenger)
	var final := Poses.pose(def.get("win", "win"))
	var at := Vector2(UI.W * 0.5, 575)
	var go := clampf((t - CURTAIN) / (TOUCHDOWN - CURTAIN), 0.0, 1.0)
	var pose := final
	var tail := 0.0
	if challenger == "perseus":
		# A curve from the top right corner, steepest at the start.
		var e := sin(go * PI * 0.5)
		at += Vector2(820.0 * (1.0 - e), -760.0 * (1.0 - go) * (1.0 - go * 0.35))
		var crouch := Poses.pose("crouch")
		pose = Poses.blend(Poses.pose("dive_h"), crouch, smoothstep(TOUCHDOWN - 5.0, TOUCHDOWN + 3.0, t))
		if t > TOUCHDOWN + 6.0:
			pose = Poses.blend(crouch, final, smoothstep(TOUCHDOWN + 6.0, TOUCHDOWN + 24.0, t))
	else:
		at.x += 760.0 * pow(1.0 - go, 3.0)
		pose = Poses.blend(Poses.pose("stand"), final, smoothstep(TOUCHDOWN - 14.0, TOUCHDOWN + 8.0, t))
		tail = smoothstep(TOUCHDOWN - 8.0, TOUCHDOWN + 24.0, t)
	pose = pose.duplicate()
	pose["hip"] = pose["hip"] + Vector2(0, sin(time * 3.0) * 2.0 * smoothstep(TOUCHDOWN + 10.0, TOUCHDOWN + 40.0, t))
	at.y += sin(time * 71.0) * shake
	Rig.draw(self, Transform2D(0.0, Vector2(-1.35, 1.35), 0.0, at), def["look"], pose, {"time": time, "tail": tail})
	UI.centered(self, 92 - 130.0 * pow(1.0 - clampf((t - CURTAIN) / 20.0, 0.0, 1.0), 3.0), "%s ENTERS THE ARENA!" % def["name"].to_upper(), 84, UI.GOLD)
	var low := smoothstep(TOUCHDOWN + 2.0, TOUCHDOWN + 18.0, t)
	if low > 0.0:
		draw_rect(Rect2(0, UI.H - 154.0 * low, UI.W, 154), Color(0.02, 0.05, 0.08, 0.85))
		UI.centered(self, UI.H + 40.0 - 154.0 * low, "\"%s\"" % Banter.CHALLENGE[challenger]["arrive"], 32, Color("ffe9a8"))
	if t > CHALLENGE_READY:
		_draw_menu_items(over_items, CHALLENGE_ROWS[0], CHALLENGE_ROWS[1])


func _draw_over() -> void:
	if challenger != "" and over_t >= challenge_at:
		_draw_challenge()
		return
	var a := minf(1.0, over_t / 30.0)
	draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.02, 0.08, 0.7 * a))
	if gave_up >= 0:
		draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.03, 0.02, 0.08, 0.5))
		UI.centered(self, 390, "GAME OVER", 170, UI.RED)
		return
	if story and sim.match_winner != 0:
		UI.centered(self, 180, "DEFEATED" if sim.match_winner == 1 else "DRAW GAME", 110, UI.RED)
		if sim.match_winner == 1:
			UI.centered(self, 236, "%s:  \"%s\"" % [sim.f[1].def["name"].to_upper(), quote], 30, Color("ffe9a8"))
		if over_t > 50:
			UI.centered(self, 330, "CONTINUE?", 60, UI.CREAM)
			UI.centered(self, 440, str(maxi(0, _count_left())), 120, UI.GOLD)
			_draw_menu_items(over_items, 530)
		return
	if sim.match_winner < 0:
		UI.centered(self, 230, "DRAW GAME", 130, UI.CREAM)
		if over_note != "":
			UI.centered(self, 410, over_note, 30, Color("9ad0ff"))
	else:
		var w: Dictionary = sim.f[sim.match_winner].def
		UI.centered(self, 210, w["name"].to_upper() + " WINS!", 130, UI.GOLD)
		UI.centered(self, 270, w["title"].to_upper(), 34, UI.CREAM)
		UI.centered(self, 350, "\"%s\"" % quote, 34, Color("ffe9a8"))
		if story and sim.match_winner == 0 and Story.after(game.session) != "":
			# The final opponent gets the last word.
			UI.centered(self, 410, "%s:  \"%s\"" % [sim.f[1].def["name"].to_upper(), Story.after(game.session)], 30, Color("9ad0ff"))
		elif story:
			UI.centered(self, 410, "FIGHT %d OF %d WON" % [game.session["story"]["idx"] + 1, Story.FIGHTS], 30, Color("9ad0ff"))
		elif over_note != "":
			UI.centered(self, 410, over_note, 30, Color("9ad0ff"))
	if over_t > 50 and challenger == "":
		_draw_menu_items(over_items, 470)
