extends SceneTree

# Rules tests for the fight simulation. Run from the project folder:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_sim.gd

const St := FighterSim.St
const L := Inp.LEFT
const R := Inp.RIGHT
const U := Inp.UP
const D := Inp.DOWN

var failures := 0


func _initialize() -> void:
	_movement()
	_hits_and_blocks()
	_combos()
	_specials_and_motions()
	_throws()
	_projectiles()
	_perseus()
	_hera()
	_rounds()
	_roster_sanity()
	_guests()
	_beasts()
	_geryon()
	_mares()
	_match_rules()
	_arena()
	print("")
	print("All sim tests passed." if failures == 0 else "%d sim test(s) failed." % failures)
	quit(1 if failures > 0 else 0)


# --- helpers ---------------------------------------------------------------

func _sim(a := "achilles", b := "jason", gap := 380.0, rules := {}) -> FightSim:
	var s := FightSim.new(Roster.get_def(a), Roster.get_def(b), rules)
	for i in FightSim.INTRO_FRAMES:
		s.step(0, 0)
	s.f[0].x = 900.0
	s.f[1].x = 900.0 + gap
	return s


func _run(s: FightSim, frames: int, in0 := 0, in1 := 0) -> void:
	for i in frames:
		s.step(in0, in1)


# Plays a list of [input, frames] for player 1 (player 2 holds `in1`).
func _play(s: FightSim, script: Array, in1 := 0) -> void:
	for part in script:
		_run(s, part[1], part[0], in1)


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("  ok    ", description)
	else:
		failures += 1
		printerr("  FAIL  ", description)


# --- tests -----------------------------------------------------------------

func _movement() -> void:
	var s := _sim()
	_expect(s.phase == FightSim.Phase.FIGHT, "fight starts after the intro")
	var x0 := s.f[0].x
	_run(s, 30, R)
	_expect(is_equal_approx(s.f[0].x, x0 + 30 * 4.3), "holding forward walks at walk speed")
	_run(s, 30, L)
	_expect(s.f[0].x < x0 + 30 * 4.3 and s.f[0].x > x0, "walking back is slower than walking forward")

	s = _sim()
	_run(s, 8, U)
	_expect(s.f[0].y < 0.0 and s.f[0].st == St.JUMP, "holding up jumps")
	_run(s, 60)
	_expect(s.f[0].y == 0.0 and s.f[0].st == St.IDLE, "jump lands back in idle")

	s = _sim()
	_play(s, [[R, 3], [0, 3], [R, 2]])
	_expect(s.f[0].st == St.DASH, "double-tap forward dashes")
	s = _sim()
	_play(s, [[L, 3], [0, 3], [L, 2]])
	_expect(s.f[0].st == St.BACKDASH, "double-tap back backdashes")

	s = _sim("achilles", "jason", 40.0)
	_run(s, 5)
	_expect(absf(s.f[1].x - s.f[0].x) >= 34.0 * (s.f[0].sz + s.f[1].sz) - 0.5, "overlapping bodies are pushed apart")

	s = _sim()
	_run(s, 400, L)
	_expect(s.f[0].x >= FightSim.WALL, "fighters stop at the stage wall")
	_expect(absf(s.f[1].x - s.f[0].x) <= FightSim.MAX_SEP + 0.5, "fighters cannot leave the shared screen")


func _hits_and_blocks() -> void:
	var s := _sim("achilles", "jason", 120.0)
	_play(s, [[Inp.P, 1], [0, 8]])
	_expect(s.f[1].hp == s.f[1].max_hp - 28, "a jab in range does its damage")
	_expect(s.f[1].st == St.HITSTUN, "the target is put in hitstun")

	s = _sim("achilles", "jason", 400.0)
	_play(s, [[Inp.P, 1], [0, 12]])
	_expect(s.f[1].hp == s.f[1].max_hp, "a jab out of range whiffs")

	# Player 2 faces left, so "back" for them is RIGHT.
	s = _sim("achilles", "jason", 120.0)
	_play(s, [[Inp.P, 1], [0, 6]], R)
	_expect(s.f[1].hp == s.f[1].max_hp and s.f[1].st == St.BLOCKSTUN, "holding back blocks a jab")

	s = _sim("achilles", "jason", 120.0)
	_play(s, [[D | Inp.K, 1], [D, 9]], R)
	_expect(s.f[1].hp < s.f[1].max_hp, "a low kick beats a standing block")
	s = _sim("achilles", "jason", 120.0)
	_play(s, [[D | Inp.K, 1], [D, 9]], R | D)
	_expect(s.f[1].hp == s.f[1].max_hp, "a low kick is stopped by a crouching block")

	s = _sim("achilles", "jason", 120.0)
	s.f[0].st = St.JUMP
	s.f[0].y = -150.0
	s.f[0].vy = 4.0
	_play(s, [[Inp.K, 1], [0, 12]], R | D)
	_expect(s.f[1].hp < s.f[1].max_hp, "a jump attack beats a crouching block")
	s = _sim("achilles", "jason", 120.0)
	s.f[0].st = St.JUMP
	s.f[0].y = -150.0
	s.f[0].vy = 4.0
	_play(s, [[Inp.K, 1], [0, 12]], R)
	_expect(s.f[1].hp == s.f[1].max_hp, "a jump attack is stopped by a standing block")

	s = _sim("jason", "achilles", 120.0)
	_play(s, [[D | Inp.K, 1], [D, 9]])
	_expect(s.f[1].max_hp - s.f[1].hp == int(round(44 * 1.15)), "low attacks hurt Achilles more (the heel)")

	s = _sim("achilles", "jason", 120.0)
	s.f[1].x = FightSim.STAGE_W - FightSim.WALL
	s.f[0].x = s.f[1].x - 120.0
	var before := s.f[0].x
	_play(s, [[Inp.P, 1], [0, 14]])
	_expect(s.f[0].x < before, "hitting a cornered opponent pushes the attacker back")

	s = _sim()
	s.f[1].st = St.LAUNCH
	s.f[1].y = -100.0
	s.f[1].juggle = FighterSim.MAX_JUGGLE
	_expect(not s.f[1].hittable(false), "a juggled fighter can only be hit so many times")
	s.f[1].st = St.DOWN
	_expect(not s.f[1].hittable(false), "a knocked-down fighter cannot be hit")


func _combos() -> void:
	var s := _sim("achilles", "jason", 112.0)
	var best := 0
	for part in [[Inp.P, 1], [0, 4], [Inp.K, 1], [0, 12], [Inp.H, 1], [0, 30]]:
		for i in part[1]:
			s.step(part[0], 0)
			best = maxi(best, s.f[1].combo)
	_expect(best == 3, "punch, kick, heavy chains into a 3-hit combo (got %d)" % best)
	_expect(s.f[1].max_hp - s.f[1].hp == 28 + 52 + int(round(78 * 0.85)), "the third hit of a combo is scaled down")

	s = _sim("achilles", "jason", 112.0)
	_play(s, [[Inp.K, 1], [0, 3], [Inp.P, 1], [0, 30]])
	_expect(s.f[1].max_hp - s.f[1].hp == 52, "a kick cannot chain back down into a punch")

	s = _sim("achilles", "jason", 112.0)
	var hits := 0
	for part in [[Inp.K, 1], [0, 6], [Inp.S, 1], [0, 60]]:
		for i in part[1]:
			s.step(part[0], 0)
			hits = maxi(hits, s.f[1].combo)
	_expect(hits == 2, "a kick cancels into a special for a 2-hit combo (got %d)" % hits)


func _specials_and_motions() -> void:
	var s := _sim()
	_play(s, [[Inp.S, 1], [0, 2]])
	_expect(s.f[0].move_key == "sn", "Special alone does the neutral special")
	s = _sim()
	_play(s, [[R | Inp.S, 1], [R, 2]])
	_expect(s.f[0].move_key == "sf", "forward + Special does the forward special")
	s = _sim()
	_play(s, [[D | Inp.S, 1], [D, 2]])
	_expect(s.f[0].move_key == "sd", "down + Special does the down special")

	s = _sim()
	_play(s, [[D, 3], [D | R, 3], [R, 2], [R | Inp.P, 1], [R, 1]])
	_expect(s.f[0].move_key == "sn", "quarter-circle forward + Punch does the neutral special")
	s = _sim()
	_play(s, [[R, 3], [D, 3], [D | R, 2], [D | R | Inp.P, 1], [0, 1]])
	_expect(s.f[0].move_key == "sf", "forward, down, down-forward + Punch does the forward special")
	s = _sim()
	_play(s, [[D, 3], [D | L, 3], [L, 2], [L | Inp.K, 1], [0, 1]])
	_expect(s.f[0].move_key == "sd", "quarter-circle back + Kick does the down special")
	s = _sim()
	_play(s, [[R, 10], [R | Inp.P, 1], [0, 1]])
	_expect(s.f[0].move_key == "5P", "walking forward and punching is just a punch")

	s = _sim()
	_play(s, [[D, 3], [0, 3], [D, 2], [D | Inp.S, 1], [D, 1]])
	_expect(s.f[0].move_key == "sd", "down, down + Special without meter is the down special")
	# Every fighter's super has its own command: it works with a full meter,
	# does nothing special without one, and no two fighters share one.
	var all_ok := true
	var froze := true
	var cmds := {}
	for def: Dictionary in Roster.all():
		var cmd: Dictionary = def["super_cmd"]
		cmds[cmd["text"]] = true
		var steps: Array = []
		for step: Array in cmd["cpu"]:
			steps.append([step[0], step[1]])
		steps.append([0, 1])
		s = _sim(def["id"], "jason")
		s.f[0].meter = 100.0
		_play(s, steps)
		if s.f[0].move_key != "super" or s.f[0].meter != 0.0:
			all_ok = false
			printerr("        %s: %s did %s" % [def["id"], cmd["label"], s.f[0].move_key])
		froze = froze and s.superfreeze > 0
	_expect(all_ok, "each fighter's own super command does their super with a full meter")
	_expect(froze, "a super freezes the action")
	_expect(cmds.size() == Roster.all().size(), "no two fighters share a super command")
	s = _sim("achilles", "jason")
	s.f[0].meter = 100.0
	_play(s, [[D, 3], [0, 3], [D, 2], [D | Inp.S, 1], [D, 1]])
	_expect(s.f[0].move_key == "sd", "someone else's super command is just a special (Achilles' is down, down + Heavy)")
	s = _sim("zeus", "jason")
	s.f[0].meter = 100.0
	_play(s, [[D, 30], [0, 30], [D, 2], [D | Inp.S, 1], [D, 1]])
	_expect(s.f[0].move_key == "sd", "a super command entered too slowly is just a special")

	s = _sim("achilles", "jason", 120.0)
	_play(s, [[R | Inp.S, 1], [0, 3]], 0)
	_run(s, 1, 0, Inp.P)
	_run(s, 20)
	_expect(s.f[0].hp == s.f[0].max_hp and s.f[1].hp < s.f[1].max_hp, "an uppercut's invulnerable startup beats a jab")

	s = _sim("hades", "jason", 300.0)
	_play(s, [[R | Inp.S, 1], [0, 30]])
	_expect(s.f[0].x > s.f[1].x and s.f[0].facing == -1, "Hades teleports behind the opponent and turns around")

	s = _sim("hermes", "jason", 300.0)
	s.f[0].st = St.JUMP
	s.f[0].y = -200.0
	_play(s, [[Inp.S, 1], [0, 8]])
	_expect(s.f[0].move_key == "sa" and s.f[0].vy > 0.0, "Hermes dives with Special in the air")


func _perseus() -> void:
	# Player 2's special reaches a raised mirror and comes straight back.
	var s := _sim("perseus", "poseidon", 500.0)
	_run(s, 1, 0, Inp.S)
	var bounced := false
	for i in 120:
		var near: bool = s.projs.size() > 0 and s.projs[0]["owner"] == 1 and s.projs[0]["x"] - s.f[0].x < 170.0
		s.step(Inp.S if near and s.f[0].st == St.IDLE else 0, 0)
		bounced = bounced or s.events.any(func(e: Dictionary) -> bool: return e["t"] == "reflect")
	_expect(bounced and s.f[0].hp == s.f[0].max_hp and s.f[1].hp < s.f[1].max_hp, "Perseus' mirror sends a projectile back to its owner")
	_expect(s.f[0].proj_live == 0 and s.f[1].proj_live == 0, "a returned projectile leaves nobody stuck waiting for it")

	s = _sim("perseus", "poseidon", 500.0)
	_play(s, [[0, 40]], 0)
	_run(s, 1, 0, Inp.S)
	_run(s, 120)
	_expect(s.f[0].hp < s.f[0].max_hp, "without the mirror up it hits him as usual")

	s = _sim("perseus", "medusa", 300.0)
	_run(s, 1, 0, Inp.S)
	_run(s, 6)
	_run(s, 1, Inp.S)
	_run(s, 12)
	_expect(s.f[1].petrified and s.f[0].hp == s.f[0].max_hp, "Medusa's gaze in the mirror petrifies Medusa")

	s = _sim("perseus", "jason", 90.0)
	_play(s, [[Inp.S, 1], [0, 1]])
	_run(s, 1, 0, L | Inp.H)
	_run(s, 3)
	_expect(s.f[0].st == St.GRABBED, "the mirror doesn't stop a throw")

	s = _sim("perseus", "zeus", 500.0)
	s.f[0].meter = 100.0
	_play(s, [[L, 2], [0, 1], [D, 2], [D | Inp.K, 1], [0, 1]])
	_expect(s.f[0].move_key == "super", "back, down + Kick is Perseus' super")
	_run(s, FightSim.SUPER_FREEZE + 60)
	_expect(s.f[1].petrified and s.f[0].st == St.IDLE, "the Gorgon's Head petrifies long enough for a follow-up")


func _hera() -> void:
	# The gadfly chases someone who jumps clean over an ordinary shot.
	var s := _sim("hera", "jason", 420.0)
	_run(s, 1, Inp.S)
	_run(s, 14)
	var first: Array = [s.projs.size(), s.projs[0]["vy"]]
	s.f[1].y = -330.0
	s.f[1].st = St.JUMP
	s.f[1].vy = -6.0
	_run(s, 6)
	_expect(first[0] == 1 and s.projs.size() == 1 and s.projs[0]["vy"] < first[1], "Hera's gadfly turns towards its target")
	_run(s, 200)
	_expect(s.f[0].proj_live == 0, "the gadfly tires in the end")

	s = _sim("hera", "jason", 300.0)
	_run(s, 1, R | Inp.S, R)
	_run(s, 50, 0, R)
	_expect(s.f[1].hp < s.f[1].max_hp and s.f[1].poison > 0, "the serpents bite a standing blocker's ankles and poison them")
	var bitten := s.f[1].hp
	_run(s, 260)
	_expect(s.f[1].poison == 0 and bitten - s.f[1].hp >= 35 and bitten - s.f[1].hp <= 48, "poison drains a little health, then wears off")
	s = _sim("hera", "jason", 300.0)
	_run(s, 1, R | Inp.S, R | D)
	_run(s, 50, 0, R | D)
	_expect(s.f[1].poison == 0, "a crouching block stops the serpents, and their poison")
	s = _sim("hera", "jason", 300.0)
	s.f[1].hp = 5
	s.f[1].poison = 240
	_run(s, 240)
	_expect(s.f[1].hp == 1 and s.phase == FightSim.Phase.FIGHT, "poison never lands the knockout")

	s = _sim("hera", "jason", 400.0)
	s.f[0].meter = 100.0
	_play(s, [[D, 2], [0, 1], [L, 2], [L | Inp.P, 1], [0, 1]])
	_expect(s.f[0].move_key == "super", "down, back + Punch is Hera's super")
	_run(s, FightSim.SUPER_FREEZE + 140)
	_expect(s.f[1].max_hp - s.f[1].hp > 150 and s.f[0].proj_live == 0, "the eyes of Argus fan out and close in")

	s = _sim("hera", "perseus", 420.0)
	_run(s, 1, Inp.S)
	var turned := false
	for i in 200:
		var near: bool = s.projs.size() > 0 and s.projs[0]["owner"] == 0 and s.f[1].x - s.projs[0]["x"] < 130.0
		s.step(0, Inp.S if near and s.f[1].st == St.IDLE else 0)
		turned = turned or s.events.any(func(e: Dictionary) -> bool: return e["t"] == "reflect")
	_expect(turned and s.f[0].hp < s.f[0].max_hp and s.f[1].hp == s.f[1].max_hp, "Perseus' mirror sends her own gadfly after her")


func _throws() -> void:
	var s := _sim("achilles", "jason", 80.0)
	_play(s, [[R | Inp.H, 1], [R, 2]])
	_expect(s.f[0].st == St.GRAB and s.f[1].st == St.GRABBED, "forward + Heavy up close throws")
	_run(s, 40)
	_expect(s.f[1].hp == s.f[1].max_hp - FighterSim.THROW_DMG, "a throw does its damage")
	_run(s, 120)
	_expect(s.f[1].st == St.IDLE, "the thrown fighter gets back up")

	s = _sim("achilles", "jason", 80.0)
	_play(s, [[R | Inp.H, 1], [R, 2]], R)
	_expect(s.f[1].st == St.GRABBED, "throws beat blocking")

	s = _sim("achilles", "jason", 300.0)
	_play(s, [[R | Inp.H, 1], [R, 2]])
	_expect(s.f[0].st == St.ATTACK and s.f[0].move_key == "5H", "forward + Heavy out of range is a normal heavy")

	s = _sim("heracles", "jason", 150.0)
	_play(s, [[D | Inp.S, 1], [D, 10]])
	_expect(s.f[1].st == St.GRABBED, "Heracles' command grab reaches further than a throw")


func _projectiles() -> void:
	var s := _sim("achilles", "jason", 500.0)
	_play(s, [[Inp.S, 1], [0, 15]])
	_expect(s.projs.size() == 1, "a projectile special spawns a projectile")
	_run(s, 1, Inp.S)
	_run(s, 30)
	_expect(s.projs.size() <= 1, "only one projectile per fighter at a time")
	_run(s, 60)
	_expect(s.f[1].hp == s.f[1].max_hp - 56, "the projectile hits for its damage")

	s = _sim("achilles", "jason", 500.0)
	_play(s, [[Inp.S, 1], [0, 80]], R)
	_expect(s.f[1].hp == s.f[1].max_hp - 8, "a blocked projectile does chip damage")

	s = _sim("achilles", "athena", 600.0)
	_run(s, 1, Inp.S, Inp.S)
	_run(s, 100)
	_expect(s.projs.is_empty() and s.f[0].hp == s.f[0].max_hp and s.f[1].hp == s.f[1].max_hp, "opposing projectiles cancel out")

	s = _sim("zeus", "jason", 500.0)
	_play(s, [[R | Inp.S, 1], [0, 50]])
	_expect(s.f[1].hp < s.f[1].max_hp, "Zeus' sky bolt strikes where the opponent stands")
	s = _sim("zeus", "jason", 500.0)
	_play(s, [[R | Inp.S, 1], [0, 50]], R)
	_expect(s.f[1].hp >= s.f[1].max_hp - 8, "walking away (or blocking) avoids the sky bolt")


func _rounds() -> void:
	var s := _sim("achilles", "jason", 120.0)
	s.f[1].hp = 10
	_play(s, [[Inp.P, 1], [0, 10]])
	_expect(s.phase == FightSim.Phase.KO and s.round_winner == 0 and s.f[0].wins == 1, "reducing hp to zero wins the round")
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.round_no == 2 and s.f[1].hp == s.f[1].max_hp and s.phase == FightSim.Phase.INTRO, "a new round resets both fighters")
	_run(s, FightSim.INTRO_FRAMES)
	s.f[0].x = 900.0
	s.f[1].x = 1020.0
	s.f[1].hp = 10
	_play(s, [[Inp.P, 1], [0, 10]])
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.phase == FightSim.Phase.OVER and s.match_winner == 0, "two round wins take the match")

	s = _sim()
	s.f[0].hp = 500
	s.timer = 2
	_run(s, 5)
	_expect(s.phase == FightSim.Phase.KO and s.round_winner == 1 and s.end_how == "time", "on time-out the healthier fighter wins")

	s = _sim()
	s.timer = 2
	_run(s, 5)
	_expect(s.round_winner == -1 and s.f[0].wins == 1 and s.f[1].wins == 1 and s.draw_counted,
		"an even time-out in the first round is a draw that counts for both")
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.phase == FightSim.Phase.INTRO and s.round_no == 2 and not s.tiebreak, "after a 1-1 draw the match goes on")

	# A draw never decides a match: up 1-0, a drawn round scores nothing and they go again.
	s = _sim()
	s.f[0].wins = 1
	s.timer = 2
	_run(s, 5)
	_expect(s.round_winner == -1 and s.f[0].wins == 1 and s.f[1].wins == 0 and not s.draw_counted,
		"a draw that would hand the leader the match scores nothing")
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.phase == FightSim.Phase.INTRO and s.round_no == 2 and s.tiebreak, "so there's another round")
	_run(s, FightSim.INTRO_FRAMES + 5)
	s.timer = 2
	_run(s, 5)
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.round_no == 3 and s.f[0].wins == 1 and s.f[1].wins == 0, "and another after another draw")
	s.round_no = FightSim.MAX_ROUNDS
	s.f[1].wins = 1
	_run(s, FightSim.INTRO_FRAMES + 5)
	s.timer = 2
	_run(s, 5)
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.phase == FightSim.Phase.OVER and s.match_winner == -1, "but a match can't go on forever: a late 1-1 draw is a draw game")

	# Double K.O. at 1-1 is not a draw game either: one more round.
	s = _sim("achilles", "jason", 120.0)
	s.f[0].wins = 1
	s.f[1].wins = 1
	_run(s, FightSim.INTRO_FRAMES + 5)
	s.f[0].hp = 0
	s.f[1].hp = 0
	_run(s, 2)
	_run(s, FightSim.KO_FRAMES + 5)
	_expect(s.phase == FightSim.Phase.INTRO and s.tiebreak and s.f[0].wins == 1 and s.f[1].wins == 1, "a double K.O. in the final round means another round")


# Every fighter's every move should run start to finish without errors.
func _roster_sanity() -> void:
	_expect(Roster.all().size() >= 12, "at least 12 fighters on the roster (%d)" % Roster.all().size())
	var bad := []
	for def in Roster.all():
		var keys: Array = ["sn", "sf", "sd"]
		for key in keys:
			if not def["specials"].has(key):
				bad.append("%s lacks %s" % [def["id"], key])
		var moves: Array = def["normals"].values() + def["specials"].values() + [def["super"]]
		for m in moves:
			if not Poses.ANIMS.has(m["anim"]):
				bad.append("%s: unknown anim %s" % [def["id"], m["anim"]])
			for gap in [130.0, 420.0]:
				var s := _sim(def["id"], "jason", gap)
				if m["air"] == 1:
					s.f[0].st = St.JUMP
					s.f[0].y = -220.0
				s.f[0].start(m, "test")
				_run(s, 260)
				if s.f[0].st != St.IDLE or s.f[0].y != 0.0:
					bad.append("%s: %s never returned to idle" % [def["id"], m["name"]])
	_expect(bad.is_empty(), "every move of every fighter plays out cleanly %s" % str(bad))
	var supers_ok := true
	for def in Roster.all():
		var s := _sim(def["id"], "jason", 150.0)
		s.f[0].start(def["super"], "super")
		_run(s, 300)
		if s.f[1].hp >= s.f[1].max_hp:
			supers_ok = false
			printerr("        super missed at close range: ", def["id"])
	_expect(supers_ok, "every super connects at close range")


# Guests (secret fighters): the same checks as the roster, kept off it.
func _guests() -> void:
	var bad := []
	var cmds := Roster.all().map(func(d: Dictionary) -> String: return d["super_cmd"]["text"])
	for id: String in Guests.IDS:
		var def := Roster.get_def(id)
		if def in Roster.all() or Roster.is_beast(id) or id in Looks.ORDER:
			bad.append("%s isn't hidden" % id)
		if def["super_cmd"]["text"] in cmds:
			bad.append("%s shares a super command" % id)
		cmds.append(def["super_cmd"]["text"])
		for m: Dictionary in def["normals"].values() + def["specials"].values() + [def["super"]]:
			for gap in [130.0, 480.0]:
				var s := _sim(id, "jason", gap)
				if m["air"] == 1:
					s.f[0].st = St.JUMP
					s.f[0].y = -220.0
				s.f[0].start(m, "test")
				_run(s, 260)
				if s.f[0].st != St.IDLE or s.f[0].y != 0.0:
					bad.append("%s: %s never returned to idle" % [id, m["name"]])
		var sp := _sim(id, "jason", 150.0)
		sp.f[0].start(def["super"], "super")
		_run(sp, 300)
		if not def["super"].has("heal") and sp.f[1].hp >= sp.f[1].max_hp:
			bad.append("%s's super missed" % id)
	_expect(bad.is_empty(), "the guests stay hidden, and all their moves work %s" % str(bad))
	# Rex: arms that need a hug's distance, a tail that doesn't.
	for key in ["5P", "sn"]:
		var s := _sim("rex", "jason", 235.0)
		s.f[0].start(s.f[0].def["normals"][key] if key == "5P" else s.f[0].def["specials"][key], key)
		_run(s, 40)
		_expect((s.f[1].hp < s.f[1].max_hp) == (key == "sn"), "Rex's little arms can't reach that far" if key == "5P" else "...but his tail can")
	# The nurse's super: a quarter of her health back, never more than she's lost, and no harm done.
	for lost in [500, 60]:
		var s := _sim("nurse", "jason", 300.0)
		s.f[0].hp -= lost
		s.f[0].start(s.f[0].def["super"], "super")
		_run(s, 200)
		var want: int = mini(s.f[0].max_hp, s.f[0].max_hp - lost + roundi(s.f[0].max_hp * 0.25))
		_expect(s.f[0].hp == want and s.f[1].hp == s.f[1].max_hp, "self-dosing heals a quarter" if lost == 500 else "...but never past full health")
	# Poison means nothing to her (Hera's serpents still bite).
	for id: String in ["nurse", "jason"]:
		var s := _sim("hera", id, 300.0)
		s.f[0].start(s.f[0].def["specials"]["sf"], "sf")
		var ill := false
		for k in 80:
			s.step(0, 0)
			ill = ill or s.f[1].poison > 0
		_expect(s.f[1].hp < s.f[1].max_hp and ill == (id == "jason"), "the poison nurse can't be poisoned" if id == "nurse" else "...unlike everyone else")
	# The low puck hits a croucher; the high one goes over.
	for key in ["sn", "sf"]:
		var s := _sim("captain", "jason", 500.0)
		s.f[0].start(s.f[0].def["specials"][key], key)
		for k in 90:
			s.step(0, D)
		_expect((s.f[1].hp == s.f[1].max_hp) == (key == "sf"), "a puck at the ribs hits a crouching fighter" if key == "sn" else "...and a puck at the head can be ducked")


# --- the labour beasts ------------------------------------------------------

func _beasts() -> void:
	var ids: Array = Roster.all().map(func(d: Dictionary) -> String: return d["id"])
	var hidden := true
	for id: String in Beasts.IDS:
		if id in ids or not Roster.is_beast(id):
			hidden = false
	_expect(hidden, "the beasts can be fought but never picked")
	var bad := []
	var supers_ok := true
	for id: String in Beasts.IDS:
		var def := Roster.get_def(id)
		if Banter.line(id, "super") == "" or Banter.faceoff("achilles", id, RandomNumberGenerator.new()).size() != 2:
			bad.append("%s has nothing to say" % id)
		for m: Dictionary in def["normals"].values() + def["specials"].values() + [def["super"]]:
			if m["air"] == 1 and def.get("no_jump", false):
				continue
			for gap in [200.0, 480.0]:
				var s := _sim(id, "jason", gap)
				if m["air"] == 1:
					s.f[0].st = St.JUMP
					s.f[0].y = -220.0
				s.f[0].start(m, "test")
				_run(s, 260)
				if s.f[0].st != St.IDLE or s.f[0].y != 0.0:
					bad.append("%s: %s never returned to idle" % [id, m["name"]])
		var sp := _sim(id, "jason", 0.0)
		_run(sp, 2)
		sp.f[0].start(def["super"], "super")
		_run(sp, 300)
		if sp.f[1].hp >= sp.f[1].max_hp:
			supers_ok = false
			printerr("        super missed at close range: ", id)
	_expect(bad.is_empty(), "every beast move plays out cleanly %s" % str(bad))
	_expect(supers_ok, "every beast's super connects at close range")

	# Wide bodies: a beast stands further off, is hit along its whole length,
	# and keeps all of itself inside the arena.
	var b := _sim("cretan_bull", "jason", 0.0)
	_run(b, 3)
	var gap := absf(b.f[1].x - b.f[0].x)
	_expect(gap >= (98.0 * b.f[0].sz + FighterSim.BODY_HALF) - 0.5, "a beast's wide body keeps fighters further apart (%.0f)" % gap)
	var box := b.f[0].hurtbox()
	_expect(box.size.x > b.f[1].hurtbox().size.x * 2.5 and absf(box.get_center().x - b.f[0].x) < 1.0, "a beast's hurtbox is long and centred on it")
	b.f[0].x = 0.0
	_run(b, 2)
	_expect(b.f[0].x >= b.f[0].wall() - 0.01 and b.f[0].wall() > FightSim.WALL, "a beast stops short of the wall by its own width")
	var h := _sim("hydra", "jason", 400.0)
	_play(h, [[Inp.UP, 30]])
	_expect(h.f[0].y == 0.0, "the Hydra can't jump")
	# The Nemean Lion's hide in its labour: specials barely scratch it.
	var lion := _sim("achilles", "nemean_lion", 330.0, Labours.LIST[0]["rules"])
	lion.f[0].start(lion.f[0].def["specials"]["sn"], "test")
	_run(lion, 120)
	var lost := lion.f[1].max_hp - lion.f[1].hp
	_expect(lost > 0 and lost < 30, "the lion's hide shrugs off a spear (%d)" % lost)


func _geryon() -> void:
	var rules: Dictionary = Labours.LIST[9]["rules"].duplicate()
	rules.erase("hazard")
	var s := _sim("achilles", "geryon", 0.0, rules)
	var g := s.f[1]
	var third := int(ceil(g.max_hp * 2.0 / 3.0))
	_expect(g.bodies_left() == 3 and g.body_floor() == third and g.max_hp > 1500, "Geryon has three bodies, sharing his health")

	# Chip damage never fells a body; one clean hit does, and goes no further.
	g.hp = third + 1
	var chip: Dictionary = s.f[0].def["specials"]["sn"]
	g.held = Inp.RIGHT if g.facing < 0 else Inp.LEFT
	_expect(g.receive(s.f[0], chip, false, 1) == 1 and g.hp == third + 1 and g.body == 0, "blocking never costs him a body")
	g.held = 0
	g.st = St.IDLE
	s.f[0].hp = 300
	var before: Dictionary = g.def["specials"]
	var big: Dictionary = chip.duplicate()
	big["dmg"] = 5000
	s.events.clear()
	g.receive(s.f[0], big, false, 1)
	_expect(g.body == 1 and g.hp == third and g.st == St.LAUNCH, "a clean hit fells one body, never two")
	_expect(g.def["specials"] != before and g.def["look"]["body"] == 1 and g.def["id"] == "geryon", "the next body fights its own way")
	_expect(s.f[0].hp == 300 + int(s.f[0].max_hp * rules["second_wind"]), "...and the hero gets a second wind")
	_expect(s.events.any(func(e: Dictionary) -> bool: return e["t"] == "body" and e["left"] == 2), "...and the screen hears about it")
	_expect(not g.hittable(false) and s.phase == FightSim.Phase.FIGHT, "he can't be hit while he goes down")
	_run(s, 90)
	_expect(g.st == St.IDLE and not g.hittable(false), "...nor in the moment he's back up")
	_run(s, 60)
	_expect(g.hittable(false), "then the fight is on again")
	# A throw takes the second; the last one falls for good.
	g.hp = g.body_floor() + 5
	g.take_throw(s.f[0], 110, 1)
	_expect(g.body == 2 and g.hp == g.max_hp - 2 * (g.max_hp - third) or g.body == 2 and g.body_floor() == 0, "a throw can fell a body too")
	_run(s, 200)
	g.hp = 5
	g.receive(s.f[0], big, false, 1)
	_run(s, 30)
	_expect(g.hp == 0 and s.phase == FightSim.Phase.KO and s.round_winner == 0, "the third body is the last")
	g.reset_round(900.0, -1)
	_expect(g.body == 0 and g.hp == g.max_hp and g.def["look"]["body"] == 0, "a new round stands all three back up")

	# Every body's moves play out, and every super connects.
	var bad := []
	for k in 3:
		for key in ["5P", "5K", "5H", "2P", "2K", "2H", "sn", "sf", "sd", "super"]:
			var q := _sim("geryon", "jason", 150.0)
			q.f[0].body = k
			q.f[0].def = q.f[0]._body_defs[k]
			var d: Dictionary = q.f[0].def
			var m: Dictionary = d["super"] if key == "super" else (d["normals"] if d["normals"].has(key) else d["specials"])[key]
			q.f[0].start(m, "test")
			_run(q, 260)
			if q.f[0].st != St.IDLE or (key == "super" and q.f[1].hp == q.f[1].max_hp):
				bad.append("%d %s" % [k, m["name"]])
	_expect(bad.is_empty(), "each of his bodies' moves plays out cleanly %s" % str(bad))

	# Orthrus bites the hero, never his master, and can be jumped or blocked.
	var o := _sim("achilles", "geryon", 300.0, {"hazard": "orthrus"})
	o.arena._start_hazard()
	_run(o, 280)
	_expect(o.f[0].hp < o.f[0].max_hp and o.f[1].hp == o.f[1].max_hp, "Orthrus bites the hero and leaves Geryon alone")


# Diomedes' mares bite the first person they reach, whoever that is.
func _mares() -> void:
	var rules := {"hazard": "mares", "hazard_every": 100000}
	var bite := func(s: FightSim, vx: float) -> void:
		s.arena.strikes.clear()
		s.arena._start_hazard()
		var m: Dictionary = s.arena.strikes[0]
		m["delay"] = 1
		m["vx"] = vx
		m["x"] = s.f[1].x + 500.0 if vx < 0.0 else s.f[0].x - 500.0
	var s := _sim("achilles", "diomedes", 400.0, rules)
	bite.call(s, -15.0)
	_run(s, 90)
	var king := s.f[1]
	_expect(s.arena.tame == [0] and king.hp == king.max_hp - int(king.max_hp * Arena.MARE_BITE) and s.f[0].hp == s.f[0].max_hp, "a mare from behind bites Diomedes, only him, and is tame")
	_run(s, 120)
	var hp := king.hp
	bite.call(s, 15.0)
	_run(s, 60)
	_expect(s.f[0].hp < s.f[0].max_hp and king.hp == hp and s.arena.tame == [0], "one that reaches the hero first bites the hero, and stays hungry")
	_run(s, 200)
	# Jumped over, she runs on: he turns her away if he's free, not if he's busy.
	for busy in [false, true]:
		bite.call(s, 15.0)
		s.arena.strikes[0]["x"] = s.f[0].x + 100.0
		s.f[1].x = s.f[0].x + 400.0
		if busy:
			s.f[1].start(s.f[1].def["specials"]["sn"], "sn")
		_run(s, 40)
		_expect((s.arena.tame.size() == 2) == busy, "seeing her come, he turns a mare away" if not busy else "...but not with his hands full")
		_run(s, 120)
	s.arena.tame = [0, 1, 2, 3]
	s.arena.strikes.clear()
	s.arena._start_hazard()
	_expect(s.arena.strikes.is_empty(), "once all four are tame, nobody charges")
	s.arena.tame = [0, 1, 2]
	king.hp = 20
	bite.call(s, -15.0)
	_run(s, 90)
	_expect(s.round_winner == 0 and king.hp == 0, "his own horses can finish him")


# --- match rules (labours, training) ---------------------------------------

func _match_rules() -> void:
	# A plain jab, then the same jab under each damage rule.
	var base := _sim("achilles", "jason", 130.0)
	_play(base, [[Inp.P, 1], [0, 20]])
	var jab := base.f[1].max_hp - base.f[1].hp
	var tough := _sim("achilles", "jason", 130.0, {"dmg_in": [1.0, 2.0]})
	_play(tough, [[Inp.P, 1], [0, 20]])
	_expect(tough.f[1].max_hp - tough.f[1].hp == jab * 2, "dmg_in doubles the damage a side takes")
	var hide := _sim("achilles", "jason", 300.0, {"special_in": [1.0, 0.25]})
	var plain := _sim("achilles", "jason", 300.0)
	for s in [hide, plain]:
		_play(s, [[Inp.S, 1], [0, 60]])
	var lost_hide := hide.f[1].max_hp - hide.f[1].hp
	var lost_plain := plain.f[1].max_hp - plain.f[1].hp
	_expect(lost_plain > 0 and lost_hide < lost_plain * 0.4, "special_in shrugs off projectiles (the Nemean lion)")

	var big := FightSim.new(Roster.get_def("achilles"), Roster.get_def("jason"), {"hp": [1.0, 2.0]})
	_expect(big.f[1].max_hp == Roster.get_def("jason")["hp"] * 2 and big.f[1].hp == big.f[1].max_hp, "hp multiplies a side's health")

	var hydra := _sim("achilles", "jason", 130.0, {"regen": [0.0, 30.0]})
	hydra.f[1].hp -= 200
	_run(hydra, 120)
	_expect(hydra.f[1].hp >= hydra.f[1].max_hp - 200 + 55, "regen grows health back over time (the Hydra)")

	var grounded := _sim("achilles", "jason", 380.0, {"no_jump": [true, false]})
	_run(grounded, 30, U)
	_expect(grounded.f[0].y == 0.0 and grounded.f[0].st != St.JUMP, "no_jump keeps a side on the ground")

	var hind := _sim("achilles", "jason", 380.0, {"wins": 1, "seconds": 2, "time_loser": 0})
	_run(hind, 200)
	_expect(hind.phase == FightSim.Phase.KO and hind.round_winner == 1, "time_loser loses when time runs out, whatever the health")
	_run(hind, FightSim.KO_FRAMES + 5)
	_expect(hind.phase == FightSim.Phase.OVER and hind.match_winner == 1, "wins: 1 ends the match after one round")

	var cerberus := FightSim.new(Roster.get_def("achilles"), Roster.get_def("jason"), {"wins": [3, 2]})
	cerberus.f[0].wins = 1
	cerberus.f[1].wins = 1
	cerberus._end_round(0, "ko")
	cerberus.phase_t = FightSim.KO_FRAMES
	cerberus.step(0, 0)
	_expect(cerberus.phase != FightSim.Phase.OVER, "uneven wins: three rounds to win for one side...")
	cerberus._end_round(1, "ko")
	cerberus.phase_t = FightSim.KO_FRAMES
	cerberus.step(0, 0)
	_expect(cerberus.phase == FightSim.Phase.OVER and cerberus.match_winner == 1, "...and two for the other")


	var apples := _sim("achilles", "jason", 130.0, {"meter_gain": 3.0})
	var normal := _sim("achilles", "jason", 130.0)
	for s in [apples, normal]:
		_play(s, [[Inp.P, 1], [0, 20]])
	_expect(absf(apples.f[0].meter - normal.f[0].meter * 3.0) < 0.01, "meter_gain multiplies meter gained")

	# Training: nobody can be knocked out, the clock stops, health comes back.
	var tr := _sim("heracles", "jason", 130.0, {"training": true, "meter_full": [true, true]})
	var clock := tr.timer
	tr.f[1].hp = 5
	_play(tr, [[Inp.P, 1], [0, 20]])
	_expect(tr.f[1].hp >= 1 and tr.phase == FightSim.Phase.FIGHT, "training: a hit can't knock anyone out")
	_run(tr, 120)
	_expect(tr.f[1].hp == tr.f[1].max_hp, "training: health refills once a combo is over")
	_expect(tr.timer == clock, "training: the clock doesn't run")
	_expect(tr.f[0].meter == FighterSim.MAX_METER, "training: meter_full keeps the super ready")


# The Augean Stables: piles to slip on, a loose bull, a cow at each end.
func _stables() -> void:
	var on := {"stage": "stables", "hazards": true}
	var pile := {"kind": "pile", "x": 500.0, "w": 84.0, "h": 34.0, "life": 600, "dmg": 18, "launch": Vector2(4.5, -8.0), "block": false}
	var s := _sim("achilles", "jason", 600.0, on)
	s.f[0].x = 420.0
	s.f[1].x = 1100.0
	s.arena.next_hazard = 100000
	s.arena._add(pile)
	_run(s, 30, R)
	_expect(s.f[0].st in [St.LAUNCH, St.DOWN] and s.f[0].hp == s.f[0].max_hp - 18 and s.arena.strikes.is_empty(), "walking into a pile slips you up, once")
	var j := _sim("achilles", "jason", 600.0, on)
	j.f[0].x = 420.0
	j.f[1].x = 1100.0
	j.arena.next_hazard = 100000
	j.arena._add(pile)
	_run(j, 4, U | R)
	_run(j, 50)
	_expect(j.f[0].hp == j.f[0].max_hp and j.f[0].x > 550.0, "a pile can be jumped over")

	# Knocked flying into a cow, and swinging at one.
	for rules in [on, {"stage": "stables"}]:
		var w := _sim("achilles", "jason", 200.0, rules)
		w.arena.next_hazard = 100000
		w.f[1].x = FightSim.WALL + 30.0
		w.f[0].x = FightSim.WALL + 500.0
		w.f[1]._launch(-8.0, -10.0, false)
		var before := w.f[1].hp
		_run(w, 60)
		if rules.has("hazards"):
			_expect(w.f[1].hp == before - Arena.COW_DMG and w.f[1].x > FightSim.WALL + 150.0, "a fighter knocked into a cow is kicked back toward the middle")
		else:
			_expect(w.f[1].hp == before, "...only with stage hazards on")
	var c := _sim("achilles", "jason", 900.0, on)
	c.arena.next_hazard = 100000
	c.f[0].x = FightSim.STAGE_W - 500.0
	c.f[1].x = FightSim.STAGE_W - 90.0
	_run(c, 40)
	_expect(c.f[1].hp == c.f[1].max_hp and c.arena.cows[1]["rest"] == 0, "standing by a cow doesn't bother her")
	c.f[1].facing = 1
	c.f[1].start(c.f[1].def["normals"]["5H"], "5H")
	_run(c, 60)
	_expect(c.f[1].hp == c.f[1].max_hp - Arena.COW_DMG, "swing at a cow and she kicks the nearest fighter, even if it was you")
	var rest: int = c.arena.cows[1]["rest"]
	c.arena._cows()
	_expect(rest > 100 and c.arena.cows[1]["wind"] == 0, "then she needs a rest, so nobody is kicked over and over")


# --- gods and arena hazards -------------------------------------------------

func _arena() -> void:
	# The Minotaur runs along the floor: a standing fighter is hit, a
	# jumping one clears it.
	var s := _sim("achilles", "jason", 600.0, {"stage": "labyrinth", "hazards": true, "seed": 3})
	s.f[0].x = 300.0
	s.f[1].x = 1500.0
	s.arena._add({"kind": "minotaur", "x": 0.0, "vx": 17.0, "w": 150.0, "h": 120.0, "life": 200, "dmg": 80,
		"launch": Vector2(6.0, -13.0), "block": false, "warn_x": false})
	_run(s, 22)
	_expect(s.f[0].hp < s.f[0].max_hp, "the Minotaur tramples a fighter standing in its way")
	var j := _sim("achilles", "jason", 600.0, {"stage": "labyrinth", "hazards": true})
	j.f[0].x = 300.0
	j.f[1].x = 1500.0
	j.arena._add({"kind": "minotaur", "x": 0.0, "vx": 17.0, "w": 150.0, "h": 120.0, "life": 200, "dmg": 80,
		"launch": Vector2(6.0, -13.0), "block": false, "warn_x": false})
	_run(j, 8, U)
	_run(j, 14)
	_expect(j.f[0].hp == j.f[0].max_hp, "jumping over the Minotaur avoids it")

	# Arrows can be blocked; a god's thunder can't.
	var b := _sim("achilles", "jason", 600.0, {"stage": "troy", "hazards": true})
	b.arena._add({"kind": "volley", "x": b.f[0].x, "w": 260.0, "h": 600.0, "life": 18, "dmg": 45, "level": "high"})
	_run(b, 10, L)
	_expect(b.f[0].max_hp - b.f[0].hp <= 4 and b.f[0].st == St.BLOCKSTUN, "arrows from the walls can be blocked")
	var z := _sim("achilles", "jason", 600.0, {"gods": true})
	z.arena._add({"kind": "skybolt", "x": z.f[0].x, "delay": 5, "w": 96.0, "h": 560.0, "life": 7, "dmg": 55, "block": false})
	_run(z, 12, L)
	_expect(z.f[0].max_hp - z.f[0].hp == 55, "Zeus' thunder goes through a block")

	# Wall splats: launched hard into the edge of the arena hurts extra.
	var w := _sim("achilles", "jason", 200.0, {"hazards": true})
	w.f[1].x = FightSim.WALL + 30.0
	w.f[0].x = FightSim.WALL + 200.0
	w.f[1]._launch(-8.0, -10.0, false)
	var before := w.f[1].hp
	_run(w, 30)
	_expect(w.f[1].hp == before - FighterSim.WALL_SPLAT_DMG, "a fighter launched into the wall takes extra damage")
	var nw := _sim("achilles", "jason", 200.0)
	nw.f[1].x = FightSim.WALL + 30.0
	nw.f[1]._launch(-8.0, -10.0, false)
	var before2 := nw.f[1].hp
	_run(nw, 30)
	_expect(nw.f[1].hp == before2, "...only with stage hazards on")

	_stables()

	# The gods' blessings and curses.
	var rage := _sim("achilles", "jason", 130.0, {"gods": true})
	rage.arena.rage = 100
	_play(rage, [[Inp.P, 1], [0, 20]])
	var calm := _sim("achilles", "jason", 130.0)
	_play(calm, [[Inp.P, 1], [0, 20]])
	_expect(rage.f[1].max_hp - rage.f[1].hp > calm.f[1].max_hp - calm.f[1].hp, "Ares' rage makes every hit hurt more")
	var fast := _sim("hermes", "jason", 600.0, {"gods": true})
	fast.arena.haste = 100
	var x0 := fast.f[0].x
	_run(fast, 30, R)
	var slow := _sim("hermes", "jason", 600.0)
	var x1 := slow.f[0].x
	_run(slow, 30, R)
	_expect(fast.f[0].x - x0 > (slow.f[0].x - x1) * 1.2, "Hermes' wings make fighters faster")
	var wet := _sim("hermes", "jason", 600.0, {"flood": true})
	_run(wet, 30, R)
	var stop_x := wet.f[0].x
	_run(wet, 10)
	_expect(wet.f[0].x > stop_x + 10.0, "on a flooded floor a fighter keeps sliding after letting go")

	# Whole matches with everything on, every arena, CPU against CPU: no
	# errors, the gods turn up, and hazards strike.
	var gods_seen := {}
	var hazards_seen := {}
	for st in StageArt.LIST:
		var m := FightSim.new(Roster.get_def("zeus"), Roster.get_def("kronos"),
			{"seed": 7, "stage": st["id"], "gods": true, "hazards": true})
		var cpus := [Cpu.new(1, 0.6), Cpu.new(2, 0.6)]
		var ticks := 0
		while m.phase != FightSim.Phase.OVER and ticks < 20000:
			m.step(cpus[0].think(m, 0), cpus[1].think(m, 1))
			for e in m.events:
				if e["t"] == "god" and e["stage"] == "act":
					gods_seen[e["id"]] = true
				if e["t"] == "hazard":
					hazards_seen[e["kind"]] = true
			ticks += 1
		m.dispose()
	_expect(gods_seen.size() >= 4, "the gods intervene in long matches (%s)" % ", ".join(gods_seen.keys()))
	_expect(hazards_seen.has_all(Arena.HAZARDS.values() + ["pile"]), "every arena hazard turns up (%s)" % ", ".join(hazards_seen.keys()))
