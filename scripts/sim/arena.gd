class_name Arena
extends RefCounted

# Things in a match that belong to neither fighter: the gods meddling now and
# then (divine interventions) and each arena's own hazards (the Minotaur
# charging through the Labyrinth, arrows from the walls of Troy...). Both are
# rules of the sim, driven by its seeded rng, so a match replays the same.
#
# Hazards and divine strikes are "strikes": like projectiles, but nobody's.
# Each one hits each fighter at most once. A strike dictionary carries what
# Fx.projectile needs to draw it (kind, w, h, dir, age, delay, vx, vy).

const WARN := 90           # frames a god's coming is announced before it acts
const EFFECT := 8 * 60     # how long a god's blessing or curse lasts
const GOD_FIRST := [10 * 60, 16 * 60]
const GOD_EVERY := [17 * 60, 25 * 60]
const HAZARD_FIRST := [7 * 60, 11 * 60]
const HAZARD_EVERY := [12 * 60, 19 * 60]

# Who can intervene, what is shown while they gather themselves ("warn") and
# when they act, and their colour.
const GODS := {
	"zeus": {"warn": "THE SKY DARKENS...", "act": "ZEUS HURLS THUNDER!", "col": Color("fff07a")},
	"poseidon": {"warn": "THE SEA STIRS...", "act": "POSEIDON FLOODS THE ARENA!", "col": Color("3fa8f0")},
	"hermes": {"warn": "A BREEZE PICKS UP...", "act": "HERMES LENDS HIS WINGS!", "col": Color("c8f0e0")},
	"ares": {"warn": "WAR DRUMS BEAT...", "act": "ARES DEMANDS BLOOD!", "col": Color("f2502e")},
	"athena": {"warn": "AN OWL WATCHES...", "act": "ATHENA AIDS THE UNDERDOG!", "col": Color("f5c542")},
	"apollo": {"warn": "THE SUN BLAZES...", "act": "APOLLO CHARGES YOUR SPIRIT!", "col": Color("ffb84a")},
	"hades": {"warn": "THE GROUND GROWS COLD...", "act": "HADES REACHES UP!", "col": Color("9cffd8")},
}
# What each arena throws at the fighters ("" = nothing; Olympus has the gods
# drop in more often instead).
const HAZARDS := {
	"labyrinth": "minotaur", "troy": "volley", "styx": "hands", "forge": "geyser",
	"cyclops": "boulder", "olympia": "discus", "argo": "wave",
	"stables": "barn",
}
const HAZARD_WARN := {
	"minotaur": "THE MINOTAUR CHARGES! JUMP!", "volley": "ARROWS FROM THE WALLS! BLOCK!",
	"hands": "THE DEAD REACH UP! BLOCK LOW!", "geyser": "THE FORGE ERUPTS!",
	"boulder": "THE CYCLOPS THROWS A ROCK!", "discus": "STRAY DISCUS! DUCK!", "wave": "ROGUE WAVE! BLOCK!",
	"birds": "THE STYMPHALIAN BIRDS DIVE! BLOCK!",
	"orthrus": "ORTHRUS! JUMP OR BLOCK!",
	"mares": "%s IS HUNGRY! JUMP OR BLOCK!",
	"barn": "A BULL IS LOOSE! JUMP OR BLOCK!", "pile": "WATCH YOUR STEP!",
}
# Diomedes' man-eating mares (his labour's hazard), and how much of the king's
# health one bite is worth.
const MARES := ["Podargos", "Lampon", "Xanthos", "Deinos"]
const MARE_BITE := 0.1
# The Augean Stables ("barn"): a pile or a loose bull every few seconds, and a
# cow at each end, facing away, who kicks when she's bumped or hit.
const BARN_FIRST := [3 * 60, 5 * 60]
const BARN_EVERY := [5 * 60, 8 * 60]
const COW_WIND := 14        # frames between being bothered and kicking
const COW_REST := 4 * 60    # ...and before she can be bothered again
const COW_REACH := 230.0
const COW_DMG := 30
const COW_KICK := 24        # how long the kick shows

var sim: FightSim
var gods_on := false
var hazard := ""
var strikes: Array = []
var tame: Array = []     # which of MARES have bitten the king, and lost their taste for people
var _mare := -1
var cows := []           # the cow at the left and right end: {"wind", "rest", "kick"} frames left
var god := ""            # the god currently intervening, or ""
var god_t := 0
var last_god := ""
var next_god := 0
var next_hazard := 0
var slick := 0           # frames left of Poseidon's flood (a slippery floor)
var haste := 0           # ...of Hermes' speed
var rage := 0            # ...of Ares' extra damage
var _id := 0


func _init(p_sim: FightSim, gods: bool, stage: String, hazards: bool) -> void:
	sim = p_sim
	gods_on = gods
	hazard = HAZARDS.get(stage, "") if hazards else ""
	# A labour can force a hazard of its own on any arena.
	var forced: String = sim.rules.get("hazard", "")
	if forced != "":
		hazard = forced
	reset()


func reset() -> void:
	strikes.clear()
	tame.clear()
	_mare = -1
	cows = [{"wind": 0, "rest": 0, "kick": 0}, {"wind": 0, "rest": 0, "kick": 0}] if hazard == "barn" else []
	god = ""
	god_t = 0
	slick = 0
	haste = 0
	rage = 0
	if sim.rules.get("flood", false):
		slick = 1 << 30   # a labour's floor stays flooded all fight
	next_god = _roll(GOD_FIRST)
	next_hazard = _roll(BARN_FIRST if hazard == "barn" else HAZARD_FIRST)
	var every: Variant = sim.rules.get("hazard_every", 0)
	if every > 0:
		next_hazard = int(every * 0.6)


func _roll(range_frames: Array) -> int:
	var k := 0.65 if sim.rules.get("stage", "") == "olympus" else 1.0
	return int(sim.rng.randi_range(range_frames[0], range_frames[1]) * k)


# Damage dealt while Ares rages.
func damage_k() -> float:
	return 1.5 if rage > 0 else 1.0


# Walking and dashing while Hermes lends his wings.
func speed_k() -> float:
	return 1.35 if haste > 0 else 1.0


func update() -> void:
	var fighting := sim.phase == FightSim.Phase.FIGHT
	for name in ["slick", "haste", "rage"]:
		if get(name) > 0:
			set(name, get(name) - 1)
			if get(name) == 0:
				sim.emit("god", null, {"id": {"slick": "poseidon", "haste": "hermes", "rage": "ares"}[name], "stage": "end"})
	if fighting and gods_on:
		_gods()
	if fighting and hazard != "":
		next_hazard -= 1
		if next_hazard <= 0:
			_start_hazard()
			var every: Variant = sim.rules.get("hazard_every", 0)
			next_hazard = int(every) if every > 0 else _roll(BARN_EVERY if hazard == "barn" else HAZARD_EVERY)
	_cows()
	_strikes()


# --- the gods --------------------------------------------------------------

func _gods() -> void:
	if god == "":
		next_god -= 1
		if next_god > 0:
			return
		var pool: Array = GODS.keys()
		pool.erase(last_god)
		god = pool[sim.rng.randi() % pool.size()]
		last_god = god
		god_t = 0
		sim.emit("god", null, {"id": god, "stage": "warn"})
		return
	god_t += 1
	if god_t < WARN:
		return
	var t := god_t - WARN
	match god:
		"zeus":
			# Three bolts, each aimed at where a fighter stands.
			if t % 40 == 0:
				var target := sim.f[(t / 40) % 2]
				_add({"kind": "skybolt", "x": target.x, "delay": 45, "w": 96.0, "h": 560.0, "life": 7,
					"dmg": 55, "launch": Vector2(1.5, -12.0), "block": false, "name": "Zeus' Thunder"})
		"hades":
			if t == 0:
				for fighter in sim.f:
					_add({"kind": "hands", "x": fighter.x, "delay": 50, "w": 96.0, "h": 150.0, "life": 10,
						"dmg": 45, "level": "low", "launch": Vector2(1.5, -13.0), "name": "Grasp of Hades"})
		"poseidon":
			if t == 0:
				slick = EFFECT
		"hermes":
			if t == 0:
				haste = EFFECT
		"ares":
			if t == 0:
				rage = EFFECT
		"athena":
			if t == 0:
				var r0 := float(sim.f[0].hp) / sim.f[0].max_hp
				var r1 := float(sim.f[1].hp) / sim.f[1].max_hp
				if absf(r0 - r1) > 0.02:
					var low := sim.f[0] if r0 < r1 else sim.f[1]
					low.hp = mini(low.max_hp, low.hp + int(low.max_hp * 0.15))
		"apollo":
			if t == 0:
				for fighter in sim.f:
					fighter.meter = minf(FighterSim.MAX_METER, fighter.meter + 50.0)
	if t == 0:
		sim.emit("god", null, {"id": god, "stage": "act"})
	var lasts := 120 if god == "zeus" else 1
	if t >= lasts:
		god = ""
		next_god = _roll(GOD_EVERY)


# --- hazards ---------------------------------------------------------------

func _start_hazard() -> void:
	if hazard == "mares" and not _next_mare():
		return
	if hazard == "barn" and sim.rng.randf() < 0.65 and _pile():
		return
	var target := sim.f[sim.rng.randi() % 2]
	var side := -1 if sim.rng.randf() < 0.5 else 1   # which side a charge comes from
	sim.emit("hazard", null, {"kind": hazard, "side": side, "mare": _mare})
	match hazard:
		"minotaur":
			_add({"kind": "minotaur", "x": -160.0 if side < 0 else FightSim.STAGE_W + 160.0, "vx": 17.0 * -side,
				"delay": 80, "w": 150.0, "h": 120.0, "life": 200, "dmg": 80, "launch": Vector2(6.0, -13.0),
				"block": false, "warn_x": false, "name": "The Minotaur"})
		"volley":
			_add({"kind": "volley", "x": target.x, "delay": 70, "w": 260.0, "h": 600.0, "life": 18,
				"dmg": 45, "level": "high", "launch": Vector2(2.0, -9.0), "name": "Arrows of Troy"})
		"birds":
			# Only in the Stymphalian labour: a flock of bronze-beaked crows dives
			# at one fighter (a volley in all but looks).
			_add({"kind": "birds", "x": target.x, "delay": 70, "w": 260.0, "h": 600.0, "life": 18,
				"dmg": 45, "level": "high", "launch": Vector2(2.0, -9.0), "name": "The Stymphalian Birds"})
		"orthrus":
			# Only in Geryon's labour: his two-headed dog tears across the island.
			# It knows its master, so it only ever bites player 1's side.
			_add({"kind": "orthrus", "x": -160.0 if side < 0 else FightSim.STAGE_W + 160.0, "vx": 14.0 * -side,
				"delay": 75, "w": 130.0, "h": 105.0, "life": 220, "dmg": 40, "launch": Vector2(4.0, -11.0),
				"warn_x": false, "hit": [false, true], "name": "Orthrus"})
		"barn":
			_add({"kind": "bull", "x": -200.0 if side < 0 else FightSim.STAGE_W + 200.0, "vx": 15.0 * -side,
				"delay": 85, "w": 150.0, "h": 120.0, "life": 240, "dmg": 60, "launch": Vector2(6.0, -13.0),
				"warn_x": false, "name": "The Loose Bull"})
		"mares":
			_add({"kind": "mare", "mare": _mare, "x": -200.0 if side < 0 else FightSim.STAGE_W + 200.0, "vx": 15.0 * -side,
				"delay": 85, "w": 150.0, "h": 120.0, "life": 240, "dmg": 55, "launch": Vector2(5.0, -12.0),
				"warn_x": false, "name": MARES[_mare]})
		"hands":
			for fighter in sim.f:
				_add({"kind": "hands", "x": fighter.x, "delay": 60, "w": 96.0, "h": 150.0, "life": 10,
					"dmg": 50, "level": "low", "launch": Vector2(1.5, -13.0), "name": "Hands of the Dead"})
		"geyser":
			_add({"kind": "flames", "x": target.x, "delay": 60, "w": 110.0, "h": 300.0, "life": 14,
				"dmg": 55, "launch": Vector2(2.0, -14.0), "block": false, "name": "Fire of the Forge"})
		"boulder":
			_add({"kind": "boulder", "x": target.x, "y": -760.0, "anchor": "", "g": 0.9, "delay": 50,
				"w": 90.0, "h": 90.0, "life": 200, "dmg": 70, "level": "high", "launch": Vector2(3.0, -10.0),
				"name": "The Cyclops' Rock"})
		"discus":
			_add({"kind": "discus", "x": -100.0 if side < 0 else FightSim.STAGE_W + 100.0, "y": -235.0, "anchor": "",
				"vx": 15.0 * -side, "delay": 70, "w": 70.0, "h": 34.0, "life": 220, "dmg": 45, "level": "high",
				"launch": Vector2(3.0, -9.0), "warn_x": false, "name": "Stray Discus"})
		"wave":
			_add({"kind": "bigwave", "x": -120.0 if side < 0 else FightSim.STAGE_W + 120.0, "vx": 10.0 * -side,
				"delay": 70, "w": 160.0, "h": 240.0, "life": 260, "dmg": 30, "launch": Vector2(7.0, -10.0),
				"warn_x": false, "name": "Rogue Wave"})


# Something lands on the stable floor, clear of both fighters. False if there
# is no room for it (or the floor is bad enough already).
func _pile() -> bool:
	var piles := strikes.filter(func(s: Dictionary) -> bool: return s["kind"] == "pile")
	if piles.size() >= 3:
		return false
	var mid := (sim.f[0].x + sim.f[1].x) * 0.5
	for k in 8:
		var x := clampf(mid + sim.rng.randf_range(-520.0, 520.0), 260.0, FightSim.STAGE_W - 260.0)
		if absf(x - sim.f[0].x) < 150.0 or absf(x - sim.f[1].x) < 150.0:
			continue
		# Never two side by side: there has to be somewhere to land.
		if piles.any(func(s: Dictionary) -> bool: return absf(s["x"] - x) < 280.0):
			continue
		sim.emit("hazard", null, {"kind": "pile", "side": 0, "mare": -1})
		_add({"kind": "pile", "x": x, "delay": 45, "w": 84.0, "h": 34.0, "life": 11 * 60, "dmg": 18,
			"launch": Vector2(4.5, -8.0), "block": false, "name": "Something on the Floor"})
		return true
	return false


# Feet on the floor and in the pile: whoever it is goes over backwards.
func _pile_waits(s: Dictionary) -> void:
	for fighter in sim.f:
		if fighter.y < 0.0 or not fighter.hittable(true) or absf(fighter.x - s["x"]) > s["w"] * 0.5 + 6.0:
			continue
		var slip := s.duplicate()
		slip["vx"] = -float(fighter.facing)
		s["life"] = 0
		fighter.take_hazard(slip)
		sim.emit("slip", fighter)
		return


# The cows at the ends of the stables. One is bothered when somebody is driven
# back into her or swings at her; a moment later she kicks whoever is nearest.
func _cows() -> void:
	for side in cows.size():
		var cow: Dictionary = cows[side]
		cow["kick"] = maxi(0, cow["kick"] - 1)
		if cow["wind"] > 0:
			cow["wind"] -= 1
			if cow["wind"] == 0:
				_cow_kicks(side)
			continue
		cow["rest"] = maxi(0, cow["rest"] - 1)
		if cow["rest"] > 0 or sim.phase != FightSim.Phase.FIGHT:
			continue
		for fighter in sim.f:
			var pushed: bool = fighter.st in [FighterSim.St.HITSTUN, FighterSim.St.BLOCKSTUN] and _from_end(fighter, side) <= fighter.wall() + 4.0
			var swung := false
			if fighter.strike_ready():
				var b := fighter.strike_box()
				swung = b.position.x < 50.0 if side == 0 else b.end.x > FightSim.STAGE_W - 50.0
			if pushed or swung:
				cow["wind"] = COW_WIND
				sim.emit("moo", null, {"side": side})
				break


func _from_end(fighter: FighterSim, side: int) -> float:
	return fighter.x if side == 0 else FightSim.STAGE_W - fighter.x


func _cow_kicks(side: int) -> void:
	var near := sim.f[0] if _from_end(sim.f[0], side) <= _from_end(sim.f[1], side) else sim.f[1]
	var hit := _from_end(near, side) <= COW_REACH and near.y > -170.0 and near.hittable(true)
	_kick(side, near if hit else null)


func _kick(side: int, victim: FighterSim) -> void:
	cows[side] = {"wind": 0, "rest": COW_REST, "kick": COW_KICK}
	sim.emit("cowkick", null, {"side": side, "hit": victim != null})
	if victim != null:
		victim.take_hazard({"x": 0.0, "vx": 1.0 if side == 0 else -1.0, "dmg": COW_DMG, "block": false, "level": "mid",
			"launch": Vector2(9.0, -11.0), "name": "The Cow"})


# A fighter knocked flying into the end of the arena: true if a cow was there
# to send them straight back (instead of the usual wall slam).
func cow_catches(fighter: FighterSim) -> bool:
	var side := 0 if fighter.x < FightSim.STAGE_W * 0.5 else 1
	if cows.is_empty() or cows[side]["rest"] > 0 or fighter.hp <= 0 or sim.phase != FightSim.Phase.FIGHT:
		return false
	_kick(side, fighter)
	return true


# Moves on to the next mare still hungry; false if they are all tame.
func _next_mare() -> bool:
	for k in MARES.size():
		_mare = (_mare + 1) % MARES.size()
		if _mare not in tame:
			return true
	return false


# A mare bites the first person she reaches, and only them. The hero can jump
# over her or block. Diomedes (player 2) turns her away with his whip if he
# sees her coming and has his hands free; from behind, or while he's busy, she
# gets him, and is tame from then on.
func _mare_runs(s: Dictionary) -> void:
	if s["hit"][0]:
		return
	var order := [0, 1] if (sim.f[0].x < sim.f[1].x) == (s["vx"] > 0.0) else [1, 0]
	for k: int in order:
		var fighter := sim.f[k]
		if not fighter.hittable(true) or not box(s).intersects(fighter.hurtbox()):
			continue
		s["hit"] = [true, true]
		if k == 0:
			fighter.take_hazard(s)
		elif fighter.st == FighterSim.St.IDLE and signf(s["vx"]) == -fighter.facing:
			sim.emit("shy", fighter, {"mare": s["mare"]})
		else:
			tame.append(s["mare"])
			var bite := s.duplicate()
			bite["dmg"] = int(fighter.max_hp * MARE_BITE)
			bite["block"] = false
			fighter.take_hazard(bite)
			sim.emit("tamed", fighter, {"mare": s["mare"], "left": MARES.size() - tame.size()})
		return


func _add(o: Dictionary) -> void:
	_id += 1
	var s := {"id": _id, "kind": "", "x": 0.0, "y": 0.0, "vx": 0.0, "vy": 0.0, "g": 0.0, "w": 80.0, "h": 80.0,
		"anchor": "ground", "delay": 0, "life": 10, "age": 0, "dmg": 50, "level": "mid", "block": true,
		"launch": Vector2(2.0, -10.0), "hit": [false, false], "warn_x": true, "name": ""}
	s.merge(o, true)
	s["dir"] = 1 if s["vx"] >= 0.0 else -1
	strikes.append(s)


func box(s: Dictionary) -> Rect2:
	if s["anchor"] == "ground":
		return Rect2(s["x"] - s["w"] * 0.5, -s["h"], s["w"], s["h"])
	return Rect2(s["x"] - s["w"] * 0.5, s["y"] - s["h"] * 0.5, s["w"], s["h"])


func _strikes() -> void:
	for s in strikes:
		if s["delay"] > 0:
			s["delay"] -= 1
			if s["delay"] == 0:
				sim.emit("strike", null, {"x": s["x"], "y": s["y"], "kind": s["kind"], "who": -1})
			continue
		s["age"] += 1
		s["vy"] += s["g"]
		s["x"] += s["vx"]
		s["y"] += s["vy"]
		s["life"] -= 1
		if s["g"] > 0.0 and s["y"] >= 0.0:
			s["life"] = 0
			sim.emit("splash", null, {"x": s["x"], "y": 0.0, "kind": s["kind"]})
		if s["vx"] != 0.0 and (s["x"] < -400.0 or s["x"] > FightSim.STAGE_W + 400.0):
			s["life"] = 0
		if sim.phase != FightSim.Phase.FIGHT:
			continue
		if s["kind"] == "mare":
			_mare_runs(s)
			continue
		if s["kind"] == "pile":
			_pile_waits(s)
			continue
		for k in 2:
			var fighter := sim.f[k]
			if not s["hit"][k] and s["life"] > 0 and fighter.hittable(true) and box(s).intersects(fighter.hurtbox()):
				s["hit"][k] = true
				fighter.take_hazard(s)
	for i in range(strikes.size() - 1, -1, -1):
		if strikes[i]["life"] <= 0:
			strikes.remove_at(i)


# What fighter `me` should do about the strikes coming at them ("" = nothing,
# "jump", "leap" (forward), "duck", "block", "away"), for the CPU.
func threat(me: FighterSim) -> String:
	for s in strikes:
		if s["hit"][me.idx]:
			continue
		var dx: float = s["x"] - me.x
		# The king never thinks they'd bite HIM; and nobody dodges a mare who
		# will reach the other fighter first.
		if s["kind"] == "mare" and (me.idx == 1 or signf(me.opp.x - me.x) == signf(dx) and absf(me.opp.x - me.x) < absf(dx)):
			continue
		if s["kind"] == "pile":
			# In the way of walking forward: hop over it.
			if s["delay"] == 0 and me.y == 0.0 and dx * me.facing > 30.0 and dx * me.facing < 130.0:
				return "leap"
			continue
		if s["vx"] != 0.0:
			var coming: bool = signf(s["vx"]) == -signf(dx) and absf(dx) < 420.0 + absf(s["vx"]) * maxi(0, s["delay"])
			if coming and s["delay"] < 20:
				return {"discus": "duck", "minotaur": "jump", "mare": "jump", "bull": "jump"}.get(s["kind"], "block")
		elif s["delay"] > 0 and s["delay"] < 40 and absf(dx) < s["w"] * 0.5 + 60.0:
			return "away"
	return ""
