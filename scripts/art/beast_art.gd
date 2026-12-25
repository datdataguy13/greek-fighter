class_name BeastArt
extends RefCounted

# The labour beasts: drawn here instead of by the human Rig (Rig.draw hands a
# look with "beast" over to draw()). They fight by the same rules as everyone
# else; only the body is different.
#
#   "quad"   a four-legged body: the Nemean Lion, the Erymanthian Boar, the
#            Cretan Bull and Cerberus share it, each with its own head ("kind")
#   "hydra"  a heap of coils with a crown of necks
#
# A beast pose is a Dictionary of floats and Vector2s (so Poses.blend can ease
# between them, like human poses), made by pose() from the fighter's state.
# Coordinates are like the Rig's: facing right, the feet at the origin, up is
# -y, and the beast's middle at x = 0 (it is as wide in front as behind, so
# the sim's body width fits it).

const INK := Rig.INK
const St := FighterSim.St
const LEGS := ["bf", "ff", "bn", "fn"]   # back far, front far, back near, front near

# What each human animation name means to a beast.
const ACT := {
	"jab": "bite", "kick": "claw", "hook": "claw", "swing": "claw", "thrust": "charge", "grab": "bite",
	"cjab": "low", "ckick": "low", "sweep": "low",
	"airstrike": "pounce", "airkick": "pounce", "dive": "pounce",
	"upper": "rear", "lunge": "charge", "flurry": "maul", "legs": "maul", "spin": "maul",
	"cast": "roar", "summon": "roar", "bow": "roar", "gaze": "roar", "vanish": "roar",
}


static func rest() -> Dictionary:
	return {"beast": 1.0, "drop": 0.0, "lean": 0.0, "tilt": 0.0, "rot": 0.0, "hx": 0.0, "hy": 0.0, "hr": 0.0, "jaw": 0.0,
		"fn": Vector2.ZERO, "ff": Vector2.ZERO, "bn": Vector2.ZERO, "bf": Vector2.ZERO,
		"tail": 0.0, "eye": 0.0, "strike": 0.0, "heads": 5.0, "gallop": 0.0, "whip": 0.0, "arms": 0.0}


# ---------------------------------------------------------------------------
# Poses
# ---------------------------------------------------------------------------

static func pose(f: FighterSim, sim: FightSim, time: float) -> Dictionary:
	var p := rest()
	var tm := time + f.idx * 0.7
	p["drop"] = sin(tm * 3.0) * 2.5
	p["hy"] = sin(tm * 3.0 + 0.6) * 2.5
	p["tail"] = sin(tm * 2.2) * 0.3
	# Cut off one of the Hydra's heads and two grow back: more every round.
	p["heads"] = minf(9.0, 5.0 + 2.0 * (sim.round_no - 1))
	match f.st:
		St.IDLE:
			if sim.phase == FightSim.Phase.KO and sim.end_how == "time" and sim.round_winner == 1 - f.idx:
				p["eye"] = 1.0
				p["hy"] += 14.0
				p["hr"] = 0.25
			elif f.crouch:
				p["drop"] += 34.0
				p["hy"] += 16.0
				p["hr"] = 0.12
			elif absf(f.vx) > 0.1:
				_trot(p, f.walk_phase * 1.6, 20.0, 14.0)
		St.PREJUMP:
			p["drop"] += 22.0
			p["hr"] = 0.1
		St.JUMP:
			_tuck(p)
			p["tilt"] = clampf(f.vy * 0.02, -0.25, 0.25)
		St.LAND:
			p["drop"] += 20.0 * (1.0 - float(f.t) / maxf(1.0, f.land_frames))
		St.DASH:
			if f.def["look"]["beast"] == "rex":
				_trot(p, sim.tick * 0.42, 44.0, 34.0)
				p["lean"] = 16.0
			else:
				_gallop(p, sim.tick * 0.45)
		St.BACKDASH:
			p["lean"] = -12.0
			p["hr"] = -0.15
			p["fn"] = Vector2(-10, -26)
			p["ff"] = Vector2(-8, -20)
		St.ATTACK:
			if f.def["look"]["beast"] == "rex":
				RexArt.attack(p, f)
			else:
				_attack(p, f, sim)
		St.HITSTUN:
			p["lean"] = -16.0
			p["hr"] = -0.3
			p["hx"] = -10.0
			p["eye"] = 1.0
			p["jaw"] = 0.45
			p["drop"] += 6.0
			p["strike"] = -0.4
		St.BLOCKSTUN:
			p["drop"] += 22.0
			p["hr"] = 0.35
			p["lean"] = -6.0
			p["eye"] = 1.0
			p["strike"] = -0.2
		St.LAUNCH:
			_tuck(p)
			p["rot"] = -0.25 if f.soft else clampf(-0.3 - f.t * 0.06, -1.3, 0.0)
			p["eye"] = 1.0
			p["jaw"] = 0.6
		St.DOWN, St.KO:
			_down(p, f.st == St.KO)
		St.GETUP:
			var k := float(f.t) / FighterSim.GETUP_FRAMES
			var d := rest()
			_down(d, false)
			p = Poses.blend(d, p, k)
		St.GRAB:
			var k := clampf(float(f.t) / FighterSim.GRAB_RELEASE, 0.0, 1.0)
			p["hx"] = 30.0 - 20.0 * k
			p["hy"] = 10.0 - 40.0 * k
			p["hr"] = -0.4 * k
			p["jaw"] = 0.2
			p["strike"] = 1.0 - k
		St.GRABBED:
			_tuck(p)
			p["rot"] = -0.45
			p["eye"] = 1.0
			p["jaw"] = 0.5
		St.WIN:
			var pump := absf(sin(time * 4.0))
			p["hr"] = -0.45
			p["hy"] = -14.0
			p["jaw"] = 0.6 + 0.4 * pump
			p["fn"] = Vector2(18, -50.0 * pump)
			p["tail"] = sin(time * 6.0) * 0.6
			p["strike"] = -0.3
	if f.petrified:
		p["eye"] = 1.0
	return p


# A horse with her head down in the grass, eyes shut, perfectly content.
static func grazing(t: float) -> Dictionary:
	var p := rest()
	p["hx"] = 26.0
	p["hy"] = 88.0 + sin(t * 1.7) * 5.0
	p["hr"] = 0.5
	p["eye"] = 1.0
	p["jaw"] = 0.12 + 0.1 * sin(t * 7.0)
	p["tail"] = sin(t * 1.9) * 0.4
	return p


# Orthrus (or a mare) running flat out, jaws open (`age` in ticks).
static func running(age: float) -> Dictionary:
	var p := rest()
	_gallop(p, age * 0.42)
	p["jaw"] = 0.55 + 0.3 * sin(age * 0.5)
	return p


static func _trot(p: Dictionary, ph: float, stride: float, lift: float) -> void:
	var offs := {"fn": 0.0, "bf": 0.0, "ff": PI, "bn": PI}
	for leg: String in offs:
		var a: float = ph + offs[leg]
		p[leg] = Vector2(sin(a) * stride, -maxf(0.0, cos(a)) * lift)
	p["hy"] += absf(sin(ph)) * 3.0


static func _gallop(p: Dictionary, ph: float) -> void:
	p["gallop"] = 1.0
	p["fn"] = Vector2(26.0 + sin(ph) * 22.0, -maxf(0.0, cos(ph)) * 30.0)
	p["ff"] = Vector2(18.0 + sin(ph + 0.6) * 22.0, -maxf(0.0, cos(ph + 0.6)) * 30.0)
	p["bn"] = Vector2(-24.0 + sin(ph + PI) * 22.0, -maxf(0.0, cos(ph + PI)) * 24.0)
	p["bf"] = Vector2(-18.0 + sin(ph + PI + 0.6) * 22.0, -maxf(0.0, cos(ph + PI + 0.6)) * 24.0)
	p["drop"] += 10.0 + sin(ph * 2.0) * 4.0
	p["tilt"] = 0.06
	p["tail"] = -0.6


static func _tuck(p: Dictionary) -> void:
	p["fn"] = Vector2(34, -46)
	p["ff"] = Vector2(26, -40)
	p["bn"] = Vector2(-30, -36)
	p["bf"] = Vector2(-22, -30)
	p["tail"] = -0.5


static func _down(p: Dictionary, ko: bool) -> void:
	p["drop"] = 70.0
	p["hy"] = 34.0
	p["hx"] = 8.0
	p["hr"] = 0.3
	p["eye"] = 2.0 if ko else 1.0
	p["jaw"] = 0.35 if ko else 0.15
	p["fn"] = Vector2(30, 0)
	p["ff"] = Vector2(22, 0)
	p["bn"] = Vector2(-26, 0)
	p["bf"] = Vector2(-20, 0)
	p["tail"] = 0.7
	p["strike"] = -1.0


static func _attack(p: Dictionary, f: FighterSim, sim: FightSim) -> void:
	var m := f.move
	var t := float(f.t)
	var s0: float = m["startup"]
	var a: float = m["active"]
	var r: float = maxf(1.0, m["recovery"])
	var w := clampf(t / maxf(1.0, s0), 0.0, 1.0)   # winding up
	var s := 0.0                                    # striking, then easing back
	if t > s0 and t <= s0 + a:
		s = 1.0
	elif t > s0 + a:
		s = maxf(0.0, 1.0 - (t - s0 - a) / r)
	var wu := w * (1.0 - s)
	var act: String = ACT.get(m["anim"], "claw")
	if f.y < 0.0 and act != "rear":
		act = "pounce"
	match act:
		"claw":
			p["fn"] = Vector2(-6.0 * wu + 58.0 * s, -70.0 * wu - 64.0 * s)
			p["lean"] = 12.0 * s - 6.0 * wu
			p["jaw"] = 0.35 * s
			p["hr"] = 0.12 * s
			p["strike"] = s
		"bite":
			p["hx"] = -10.0 * wu + 36.0 * s
			p["hy"] += -8.0 * wu + 14.0 * s
			p["jaw"] = maxf(wu, 0.12 * s)
			p["lean"] = 14.0 * s
			p["drop"] += 6.0 * s
			p["strike"] = s
		"low":
			var k := maxf(wu, s)
			p["drop"] += 24.0 * k
			p["hx"] = 30.0 * s
			p["hy"] += 44.0 * s
			p["hr"] = 0.3 * s
			p["jaw"] = 0.7 * s
			p["tilt"] = 0.1 * k
			p["strike"] = s
		"rear":
			var k := maxf(wu * 0.4, s)
			p["tilt"] = -0.55 * k
			p["fn"] = Vector2(22, -84) * k
			p["ff"] = Vector2(14, -72) * k
			p["hy"] -= 20.0 * k
			p["hr"] = -0.35 * k
			p["jaw"] = 0.8 * s
			p["strike"] = 1.4 * s
		"roar":
			var k := s if s > 0.0 else wu * 0.5
			p["hr"] = -0.38 * k
			p["hy"] -= 10.0 * k
			p["hx"] = 10.0 * s - 6.0 * wu
			p["jaw"] = 1.0 if s > 0.0 else wu * 0.4
			p["lean"] = -8.0 * wu + 6.0 * s
			p["strike"] = -0.5 * k
		"charge":
			var k := maxf(wu, s)
			p["drop"] += 16.0 * k
			p["tilt"] = 0.14 * k
			p["hr"] = 0.4 * k
			p["hx"] = 22.0 * s
			p["jaw"] = 0.3 * s
			p["strike"] = s
			if s > 0.0:
				_gallop(p, t * 0.6)
			else:
				# Pawing the ground before the charge.
				p["fn"] = Vector2(-14.0 * absf(sin(t * 0.5)), -22.0 * absf(sin(t * 0.5)))
		"maul":
			var k := sin(t * 0.9)
			p["fn"] = Vector2(40.0 + 20.0 * k, -70.0 - 20.0 * k) * s
			p["ff"] = Vector2(40.0 - 20.0 * k, -60.0 + 20.0 * k) * s
			p["jaw"] = (0.4 + 0.6 * absf(k)) * s
			p["hx"] = 18.0 * s * absf(k)
			p["lean"] = 16.0 * s
			p["drop"] += 10.0 * s
			p["strike"] = s * (0.6 + 0.4 * k)
		"pounce":
			_tuck(p)
			p["fn"] = Vector2(64, -30)
			p["ff"] = Vector2(54, -24)
			p["bn"] = Vector2(-44, -18)
			p["jaw"] = maxf(wu, 0.9 * s)
			p["tilt"] = 0.2
			p["strike"] = s


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

# Called from Rig.draw with Rig's canvas, flash and fade already set up.
static func draw(look: Dictionary, pose: Dictionary, t: float) -> void:
	var p := rest()
	if pose.has("beast"):
		p = pose
	if pose.has("mouth"):
		p["jaw"] = float(pose["mouth"]) * 0.45   # a portrait, talking
	if look["beast"] == "hydra":
		_hydra(look, p, t)
	elif look["beast"] == "rex":
		RexArt.draw(look, p, t)
	else:
		_quad(look, p, t)


static func _xf(m: Transform2D) -> void:
	Rig._ci.draw_set_transform_matrix(Rig._base * m)


# Rotation `a` about the point `c`.
static func _about(c: Vector2, a: float) -> Transform2D:
	return Transform2D(0.0, c) * Transform2D(a, Vector2.ZERO) * Transform2D(0.0, -c)


# --- four legs --------------------------------------------------------------

static func _quad(look: Dictionary, p: Dictionary, t: float) -> void:
	var L: float = look["len"]
	var H: float = look["height"]
	var G: float = look["girth"]
	var body: Color = look["body"]
	var far := body.darkened(0.22)
	var y0: float = -(H + G * 0.35) + p["drop"]
	var lean: float = p["lean"]
	var hip := Vector2(-L + lean, y0)
	var sh := Vector2(L * 0.8 + lean, y0 - 4.0)
	var mid := (hip + sh) * 0.5
	var root := _about(Vector2(0, y0), p["rot"]) * _about(mid, p["tilt"])
	_xf(root)
	_cur_m = root
	var lim := H + G * 0.35   # leg length from the body's centre line to the ground
	var hips := {"b": hip + Vector2(G * 0.15, G * 0.35), "f": sh + Vector2(-G * 0.2, G * 0.35)}
	var feet := {"b": Vector2(-L * 0.95, 0.0), "f": Vector2(L * 0.85, 0.0)}

	# Far side first: tail, far legs.
	_tail(look, hip + Vector2(-G * 0.75, -G * 0.35), p["tail"] + sin(t * 2.0) * 0.1, t)
	for leg: String in ["bf", "ff"]:
		_leg(look, hips[leg[0]] + Vector2(-8, -4), feet[leg[0]] + Vector2(-8, -2) + p[leg], lim, leg[0] == "b", far, p)
	if look["kind"] == "dog":
		_heads_dog(look, p, sh, G, t, true)
	# The body: one fat tube from rump to chest, a paler belly, shading on top.
	Rig._limb([hip, sh], [G * 0.98, G * 1.04], body)
	var belly: Color = look["belly"]
	Rig._ci.draw_colored_polygon(_ellipse(mid + Vector2(0, G * 0.48), L * 0.95, G * 0.4), Rig._c(belly))
	match look["kind"]:
		"boar":
			# A bristly ridge along the spine.
			var bristle: Color = look["bristle"]
			for i in 11:
				var u := i / 10.0
				var b := hip.lerp(sh, u) + Vector2(0, -G * 0.92)
				Rig._poly(PackedVector2Array([b + Vector2(-9, 4), b + Vector2(-2, -20 - 8 * sin(u * PI)), b + Vector2(9, 4)]), bristle, 2.0)
		"dog":
			var ridge: Color = look["ridge"]
			for i in 7:
				var b := hip.lerp(sh, 0.15 + i * 0.12) + Vector2(0, -G * 0.9)
				Rig._poly(PackedVector2Array([b + Vector2(-8, 4), b + Vector2(4, -16), b + Vector2(8, 4)]), ridge, 2.0)
	for leg: String in ["bn", "fn"]:
		_leg(look, hips[leg[0]], feet[leg[0]] + p[leg], lim, leg[0] == "b", body, p)
	match look["kind"]:
		"lion":
			_head_lion(look, p, sh, G, t)
		"boar":
			_head_boar(look, p, sh, G, t)
		"bull":
			_head_bull(look, p, sh, G, t)
		"dog":
			_heads_dog(look, p, sh, G, t, false)
		"horse":
			_head_horse(look, p, sh, G, t)
	Rig._ci.draw_set_transform_matrix(Rig._base)


static func _leg(look: Dictionary, top: Vector2, foot: Vector2, lim: float, back: bool, col: Color, _p: Dictionary) -> void:
	var l1 := lim * (0.55 if back else 0.5)
	var l2 := lim * (0.6 if back else 0.55)
	var ik := Rig._ik(top, foot, l1, l2, 1.0 if back else -0.55)
	var G: float = look["girth"]
	var r0 := G * (0.42 if back else 0.34)
	Rig._limb([top, ik[0], ik[1]], [r0, G * 0.2], col)
	var end: Vector2 = ik[1]
	if look.get("hoof", false):
		var hc: Color = look["hoofc"]
		Rig._poly(PackedVector2Array([end + Vector2(-11, -6), end + Vector2(11, -6), end + Vector2(13, 6), end + Vector2(-12, 6)]), hc, 2.5)
	else:
		Rig._ball(end + Vector2(6, 0), G * 0.24, col)
		for k in 3:
			Rig._stroke(end + Vector2(6 + (k - 1) * 6, 4), end + Vector2(8 + (k - 1) * 6, 9), INK, 2.0)


static func _tail(look: Dictionary, base: Vector2, wag: float, t: float) -> void:
	var col: Color = look["body"]
	var pts := PackedVector2Array()
	var n := 8
	var len: float = look["tail_len"]
	for i in n + 1:
		var u := float(i) / n
		var a := PI + 0.5 - wag * u + sin(t * 3.0 + u * 3.0) * 0.12 * u
		if look["kind"] == "boar":
			a = PI - 0.4 + u * 4.0   # a curly little tail
		pts.append(base + Vector2(cos(a), sin(a)) * len * u + Vector2(0, -len * 0.5 * u * (1.0 - u)))
	if look["kind"] == "horse":
		Rig._line(pts, INK, 24.0)
		Rig._line(pts, look["mane"], 18.0)
		return
	Rig._line(pts, INK, 11.0)
	Rig._line(pts, col, 6.0)
	var tip := pts[pts.size() - 1]
	match look["kind"]:
		"lion", "bull":
			var tuft: Color = look.get("mane", look["body"].darkened(0.35))
			Rig._ball(tip, 12.0, tuft)
		"dog":
			# Cerberus' tail is a serpent.
			Rig._ball(tip, 11.0, Color("3f7a4a"))
			Rig._dot(tip + Vector2(-4, -3), 2.5, Color("f5d040"))
			Rig._stroke(tip + Vector2(-10, 2), tip + Vector2(-20, 4), Color("c8283a"), 2.5)


static func _ellipse(c: Vector2, rx: float, ry: float, n := 18) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _eye(c: Vector2, r: float, col: Color, state: float) -> void:
	if state > 1.5:
		# Knocked out: an X.
		Rig._stroke(c + Vector2(-r, -r), c + Vector2(r, r), INK, 3.0)
		Rig._stroke(c + Vector2(-r, r), c + Vector2(r, -r), INK, 3.0)
	elif state > 0.5:
		Rig._stroke(c + Vector2(-r, 0), c + Vector2(r, -2), INK, 3.5)
	else:
		Rig._ci.draw_colored_polygon(_ellipse(c, r * 1.15, r * 0.8, 12), Rig._c(INK))
		Rig._ci.draw_colored_polygon(_ellipse(c, r * 0.9, r * 0.58, 12), Rig._c(col))
		Rig._ci.draw_colored_polygon(_ellipse(c + Vector2(r * 0.25, 0), r * 0.22, r * 0.55, 8), Rig._c(INK))
		Rig._dot(c + Vector2(-r * 0.3, -r * 0.2), r * 0.18, Color.WHITE)
		# A heavy brow: these things are angry.
		Rig._stroke(c + Vector2(-r * 1.4, -r * 1.1), c + Vector2(r * 1.2, -r * 0.6), INK, 4.0)


# A jaw: the lower part of a muzzle that drops open about `hinge`.
static func _mouth(hinge: Vector2, tip: Vector2, open: float, depth: float, col: Color, teeth: bool) -> void:
	var a := clampf(open, 0.0, 1.0) * 0.75
	var tip2 := hinge + (tip - hinge).rotated(a)
	var inside := PackedVector2Array([hinge, tip, tip2])
	if a > 0.05:
		Rig._poly(inside, Color("7a1a24"), 2.5)
		Rig._ci.draw_colored_polygon(PackedVector2Array([hinge + (tip2 - hinge) * 0.3, tip2 + Vector2(-6, -6), hinge + (tip2 - hinge) * 0.75 + Vector2(0, -8)]), Rig._c(Color("e06a7a")))
		if teeth:
			for k in 3:
				var u := 0.45 + k * 0.2
				var top := hinge.lerp(tip, u)
				var bot := hinge.lerp(tip2, u)
				Rig._poly(PackedVector2Array([top + Vector2(-4, 0), top + Vector2(4, 0), top + (bot - top).normalized() * 11.0]), Color("f4ecd8"), 1.5)
				Rig._poly(PackedVector2Array([bot + Vector2(-4, 0), bot + Vector2(4, 0), bot + (top - bot).normalized() * 9.0]), Color("f4ecd8"), 1.5)
	var d := (tip2 - hinge).normalized()
	var n := Vector2(-d.y, d.x)
	Rig._poly(PackedVector2Array([hinge + n * 2.0, tip2, tip2 + n * depth * 0.6, hinge + n * depth]), col, 2.5)


static func _head_at(sh: Vector2, G: float, p: Dictionary, k: Vector2) -> Vector2:
	return sh + Vector2(G * k.x + p["hx"], -G * k.y + p["hy"])


static func _head_lion(look: Dictionary, p: Dictionary, sh: Vector2, G: float, t: float) -> void:
	var hc := _head_at(sh, G, p, Vector2(0.75, 0.85))
	Rig._limb([sh + Vector2(-G * 0.2, -G * 0.2), hc], [G * 0.7, G * 0.55], look["body"])
	_xf(_cur() * Transform2D(p["hr"], hc))
	var mane: Color = look["mane"]
	# A shaggy mane: two layers of spikes.
	var ring := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0 + sin(t * 2.0) * 0.03
		var r := 64.0 if i % 2 == 0 else 46.0
		ring.append(Vector2(-14, 0) + Vector2(cos(a) * r, sin(a) * r * 0.95))
	Rig._poly(ring, mane, 3.0)
	var ring2 := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0 + 0.2
		var r := 46.0 if i % 2 == 0 else 34.0
		ring2.append(Vector2(-8, 2) + Vector2(cos(a) * r, sin(a) * r))
	Rig._poly(ring2, mane.lightened(0.15), 0.0)
	var face: Color = look["body"]
	Rig._ball(Vector2(-12, -34), 10.0, face)   # ear
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(2, 0), 32, 30), Rig._c(INK))
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(2, 0), 29, 27), Rig._c(face))
	# Muzzle and jaw.
	_mouth(Vector2(8, 14), Vector2(46, 14), p["jaw"], 14.0, face.lightened(0.15), true)
	Rig._poly(PackedVector2Array([Vector2(10, -8), Vector2(44, -4), Vector2(50, 10), Vector2(14, 16)]), look["belly"], 2.5)
	Rig._poly(PackedVector2Array([Vector2(40, -6), Vector2(52, -3), Vector2(47, 6)]), Color("5a3020"), 2.0)
	for k in 3:
		Rig._dot(Vector2(30 + k * 5, 8 + (k % 2) * 3), 1.6, INK)
	_eye(Vector2(16, -12), 7.0, look["eye"], p["eye"])
	# The impenetrable hide glints.
	var g := fposmod(t * 0.6, 3.0)
	if g < 0.4:
		var gp := Vector2(-30 + g * 120.0, -20)
		Rig._ci.draw_line(gp + Vector2(-8, 0), gp + Vector2(8, 0), Rig._c(Color(1, 1, 0.8, 0.9)), 3.0, UI.AA)
		Rig._ci.draw_line(gp + Vector2(0, -8), gp + Vector2(0, 8), Rig._c(Color(1, 1, 0.8, 0.9)), 3.0, UI.AA)


static func _head_boar(look: Dictionary, p: Dictionary, sh: Vector2, G: float, _t: float) -> void:
	var hc := _head_at(sh, G, p, Vector2(0.8, 0.35))
	Rig._limb([sh + Vector2(-G * 0.3, -G * 0.1), hc], [G * 0.85, G * 0.6], look["body"])
	_xf(_cur() * Transform2D(p["hr"] + 0.1, hc))
	var body: Color = look["body"]
	Rig._poly(PackedVector2Array([Vector2(-14, -34), Vector2(-4, -58), Vector2(10, -30)]), body.darkened(0.2), 2.5)   # ear
	# A long wedge of a head ending in a flat snout.
	_mouth(Vector2(4, 16), Vector2(52, 20), p["jaw"], 12.0, body, false)
	Rig._poly(PackedVector2Array([Vector2(-26, -28), Vector2(20, -24), Vector2(62, -2), Vector2(64, 16), Vector2(10, 22), Vector2(-28, 18)]), body, 3.0)
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(64, 7), 8, 13), Rig._c(INK))
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(64, 7), 6, 11), Rig._c(look["snout"]))
	Rig._dot(Vector2(65, 3), 2.0, INK)
	Rig._dot(Vector2(65, 11), 2.0, INK)
	# Tusks, curving up from the jaw.
	var tusk: Color = look["tusk"]
	var j := clampf(p["jaw"], 0.0, 1.0) * 8.0
	Rig._poly(PackedVector2Array([Vector2(36, 18 + j), Vector2(44, 18 + j), Vector2(52, -14), Vector2(46, -16)]), tusk, 2.5)
	Rig._poly(PackedVector2Array([Vector2(24, 18 + j), Vector2(31, 18 + j), Vector2(36, -6), Vector2(31, -8)]), tusk.darkened(0.1), 2.5)
	_eye(Vector2(10, -10), 6.0, look["eye"], p["eye"])
	for k in 5:
		Rig._poly(PackedVector2Array([Vector2(-26 + k * 8, -24), Vector2(-22 + k * 8, -44 + k * 3), Vector2(-16 + k * 8, -22)]), look["bristle"], 1.5)


static func _head_bull(look: Dictionary, p: Dictionary, sh: Vector2, G: float, t: float) -> void:
	var hc := _head_at(sh, G, p, Vector2(0.85, 0.45))
	Rig._limb([sh + Vector2(-G * 0.3, -G * 0.2), hc], [G * 0.95, G * 0.62], look["body"])
	_xf(_cur() * Transform2D(p["hr"] + 0.25, Vector2(1.3, 1.3), 0.0, hc))
	var body: Color = look["body"]
	var horn: Color = look["horn"]
	# Far horn, then the head, then the near horn sweeping forward.
	Rig._poly(PackedVector2Array([Vector2(-6, -24), Vector2(6, -30), Vector2(22, -62), Vector2(34, -74), Vector2(20, -52), Vector2(8, -20)]), horn.darkened(0.2), 2.5)
	Rig._poly(PackedVector2Array([Vector2(-20, -24), Vector2(26, -26), Vector2(48, 10), Vector2(40, 30), Vector2(4, 30), Vector2(-24, 14)]), body, 3.0)
	_mouth(Vector2(16, 22), Vector2(46, 26), p["jaw"], 10.0, body, false)
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(38, 18), 14, 12), Rig._c(INK))
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(38, 18), 12, 10), Rig._c(look["muzzle"]))
	Rig._dot(Vector2(42, 14), 2.5, INK)
	Rig._dot(Vector2(36, 22), 2.5, INK)
	# A golden ring through the nose, and breath steaming when it charges.
	Rig._ci.draw_arc(Vector2(40, 30), 7.0, -0.6, PI + 0.6, 12, Rig._c(INK), 5.0, UI.AA)
	Rig._ci.draw_arc(Vector2(40, 30), 7.0, -0.6, PI + 0.6, 12, Rig._c(horn), 2.5, UI.AA)
	if p["strike"] > 0.3 or p["jaw"] > 0.5:
		for k in 3:
			var u := fposmod(t * 2.0 + k * 0.33, 1.0)
			Rig._dot(Vector2(52 + u * 30, 18 - u * 10), 4.0 + u * 6.0, Color(1, 1, 1, 0.5 * (1.0 - u)))
	_eye(Vector2(10, -6), 6.5, look["eye"], p["eye"])
	Rig._poly(PackedVector2Array([Vector2(-22, -10), Vector2(-40, -16), Vector2(-26, 0)]), body.darkened(0.1), 2.5)   # ear
	Rig._poly(PackedVector2Array([Vector2(-4, -24), Vector2(10, -28), Vector2(34, -50), Vector2(52, -54), Vector2(36, -38), Vector2(14, -18)]), horn, 2.5)


static func _head_horse(look: Dictionary, p: Dictionary, sh: Vector2, G: float, t: float) -> void:
	var hc := _head_at(sh, G, p, Vector2(1.45, 1.55))
	var body: Color = look["body"]
	var mane: Color = look["mane"]
	var base := sh + Vector2(-G * 0.1, -G * 0.3)
	# The mane streams off the back of the neck.
	var d := (hc - base).normalized()
	var back := Vector2(d.y, -d.x)
	var tufts := PackedVector2Array([hc + back * 4.0])
	for k in 6:
		var u := 1.0 - k / 5.0
		var at := base.lerp(hc, u)
		tufts.append(at + back * (47.0 - k * 1.5 + 6.0 * sin(t * 5.0 + k)) - d * 14.0)
		tufts.append(at + back * 31.0 - d * 12.0)
	tufts.append(base)
	Rig._poly(tufts, mane, 3.0)
	Rig._limb([base, hc], [G * 0.66, G * 0.4], body)
	_xf(_cur() * Transform2D(p["hr"] + 0.42, hc))
	Rig._poly(PackedVector2Array([Vector2(-12, -12), Vector2(-10, -40), Vector2(4, -16)]), body.darkened(0.12), 2.5)   # ear
	_mouth(Vector2(8, 12), Vector2(54, 12), p["jaw"], 11.0, body, true)
	Rig._poly(PackedVector2Array([Vector2(-18, -16), Vector2(12, -18), Vector2(46, -8), Vector2(60, 0), Vector2(60, 12), Vector2(46, 15), Vector2(8, 14), Vector2(-18, 10)]), body, 3.0)
	Rig._ci.draw_colored_polygon(_ellipse(Vector2(53, 5), 8, 8), Rig._c(look["belly"]))
	Rig._dot(Vector2(55, 2), 2.4, INK)
	Rig._poly(PackedVector2Array([Vector2(-16, -14), Vector2(-4, -26), Vector2(18, -14), Vector2(8, -6)]), mane, 2.5)   # forelock
	if p["eye"] < 0.5:
		Rig._dot(Vector2(14, -4), 11.0, Color(1.0, 0.2, 0.1, 0.3))
	_eye(Vector2(14, -4), 6.0, look["eye"], p["eye"])


static func _heads_dog(look: Dictionary, p: Dictionary, sh: Vector2, G: float, t: float, back: bool) -> void:
	# Three heads (Orthrus has only two): the far one drawn behind the body, the middle and near ones in front.
	var spots := [[Vector2(0.25, 1.6), -0.25, 0.8], [Vector2(0.95, 0.8), 0.0, 0.0], [Vector2(1.3, -0.1), 0.25, 1.7]]
	var root := _cur()
	for i in 3:
		if back != (i == 0) or i < 3 - int(look.get("heads", 3)):
			continue
		var sp: Array = spots[i]
		var hc := _head_at(sh, G, p, sp[0])
		var col: Color = look["body"] if i > 0 else look["body"].darkened(0.22)
		_xf(root)
		Rig._limb([sh + Vector2(-G * 0.2, -G * 0.1), hc], [G * 0.6, G * 0.42], col)
		# The collar, spiked.
		var cp: Vector2 = sh.lerp(hc, 0.55)
		Rig._ball(cp, G * 0.46, look["collar"])
		for k in 4:
			var a := -PI * 0.5 + (k - 1.5) * 0.6
			var b := cp + Vector2(cos(a), sin(a)) * G * 0.44
			Rig._poly(PackedVector2Array([b + Vector2(-4, 0), b + Vector2(4, 0), b + Vector2(cos(a), sin(a)) * 12.0]), Color("d9dde6"), 1.5)
		var jaw: float = clampf(p["jaw"] + sin(t * 5.0 + i * 2.1) * 0.12 * (1.0 if p["jaw"] > 0.2 else 0.0), 0.0, 1.0)
		_xf(root * Transform2D(p["hr"] + float(sp[1]) + sin(t * 2.3 + float(sp[2])) * 0.05, hc))
		Rig._poly(PackedVector2Array([Vector2(-14, -16), Vector2(-6, -46), Vector2(6, -18)]), col.darkened(0.15), 2.5)   # ear
		_mouth(Vector2(4, 8), Vector2(44, 14), jaw, 10.0, col, true)
		Rig._poly(PackedVector2Array([Vector2(-22, -18), Vector2(10, -20), Vector2(46, -2), Vector2(46, 10), Vector2(6, 12), Vector2(-22, 10)]), col, 3.0)
		Rig._ball(Vector2(46, 2), 5.0, INK)
		var glow := 0.6 + 0.4 * sin(t * 6.0 + i)
		Rig._dot(Vector2(10, -8), 12.0, Color(1.0, 0.35, 0.1, 0.25 * glow))
		_eye(Vector2(10, -8), 6.0, look["eye"], p["eye"])
	_xf(root)


# The transform drawing is currently using, relative to the base.
static var _cur_m := Transform2D.IDENTITY


static func _cur() -> Transform2D:
	return _cur_m


# --- the Hydra -------------------------------------------------------------

static func _hydra(look: Dictionary, p: Dictionary, t: float) -> void:
	var body: Color = look["body"]
	var belly: Color = look["belly"]
	var drop: float = p["drop"] * 0.6
	var root := _about(Vector2(0, -60), p["rot"])
	_xf(root)
	_cur_m = root
	var n := int(round(clampf(p["heads"], 3.0, 9.0)))
	var down: bool = p["strike"] <= -0.99
	# Necks behind the body come first, so the coils overlap their roots.
	var order := []
	for i in n:
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return (a % 2) > (b % 2))
	# The tail, curling out behind.
	var tail := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		tail.append(Vector2(-70 - u * 90.0, -20 + sin(u * 5.0 + t * 2.0) * 14.0 - u * 10.0))
	var radii := []
	for i in 8:
		radii.append(lerpf(34.0, 8.0, i / 7.0))
	Rig._limb(Array(tail), radii, body.darkened(0.15))
	for i in order:
		if i % 2 == 1:
			_hydra_neck(look, p, i, n, t, drop, down, true)
	# The coils: three humps of serpent.
	for c in [[Vector2(-60, -44 + drop), 52.0], [Vector2(46, -40 + drop), 50.0], [Vector2(-6, -78 + drop), 56.0]]:
		var cp: Vector2 = c[0]
		var r: float = c[1]
		Rig._ci.draw_colored_polygon(_ellipse(cp, r + 2.0, r * 0.82 + 2.0, 22), Rig._c(INK))
		Rig._ci.draw_colored_polygon(_ellipse(cp, r - 1.5, r * 0.82 - 1.5, 22), Rig._c(body))
		Rig._ci.draw_colored_polygon(_ellipse(cp + Vector2(0, r * 0.4), r * 0.75, r * 0.3, 16), Rig._c(belly))
		for k in 4:
			var a := PI + 0.4 + k * 0.6
			Rig._ci.draw_arc(cp + Vector2(cos(a), sin(a)) * r * 0.55, 9.0, a - 1.0, a + 1.0, 6, Rig._c(body.darkened(0.25)), 3.0, UI.AA)
	for i in order:
		if i % 2 == 0:
			_hydra_neck(look, p, i, n, t, drop, down, false)
	Rig._ci.draw_set_transform_matrix(Rig._base)


static func _hydra_neck(look: Dictionary, p: Dictionary, i: int, n: int, t: float, drop: float, down: bool, back: bool) -> void:
	var body: Color = look["body"].darkened(0.2) if back else look["body"]
	var lead := i == 0
	var spread := float(i) / maxf(1.0, n - 1)
	var base := Vector2(lerpf(30.0, -50.0, spread), -96.0 + drop)
	var ang := lerpf(-0.35, -2.1, spread) + sin(t * 2.0 + i * 1.3) * 0.12
	var length := 150.0 + 26.0 * sin(i * 2.7) + (20.0 if lead else 0.0)
	var head := base + Vector2(cos(ang), sin(ang)) * length
	var strike: float = p["strike"]
	if down:
		head = Vector2(lerpf(150.0, -150.0, spread), -18.0 + sin(i * 1.7) * 6.0)
	elif strike > 0.0:
		# The lead head lunges out; the others follow, a beat behind.
		var k := strike if lead else strike * (0.35 + 0.25 * sin(i * 1.9 + t * 8.0))
		head = head.lerp(Vector2(230.0 - spread * 40.0, -150.0 - spread * 30.0 + p["hy"]), k)
	elif strike < 0.0:
		head += Vector2(-40.0, -20.0) * -strike
	head += Vector2(p["hx"], p["hy"]) * (1.0 if lead else 0.4)
	var ctrl := base + Vector2(0, -60.0) + (head - base) * 0.3 + Vector2(-30.0, 0) * sin(t * 1.7 + i)
	var pts := []
	var radii := []
	for k in 7:
		var u := k / 6.0
		pts.append(base.lerp(ctrl, u).lerp(ctrl.lerp(head, u), u))
	for k in 6:
		radii.append(lerpf(24.0, 13.0, k / 5.0))
	Rig._limb(pts, radii, body)
	var dir: Vector2 = (pts[6] - pts[4]).normalized()
	var face := dir.angle()
	if face < -PI * 0.5 or face > PI * 0.5:
		face = 0.0 if not down else face
	_xf(_cur() * Transform2D(clampf(face, -1.2, 0.9) * 0.6 + p["hr"] * 0.6, head))
	var jaw: float = p["jaw"] if lead else clampf(p["jaw"] * 0.7 + (0.3 if strike > 0.3 else 0.0) * absf(sin(t * 6.0 + i)), 0.0, 1.0)
	_mouth(Vector2(-2, 6), Vector2(40, 10), jaw, 9.0, body, true)
	Rig._poly(PackedVector2Array([Vector2(-18, -14), Vector2(12, -18), Vector2(44, -2), Vector2(42, 8), Vector2(0, 10), Vector2(-18, 8)]), body, 3.0)
	# A crest of red horns.
	var frill: Color = look["frill"]
	Rig._poly(PackedVector2Array([Vector2(-18, -8), Vector2(-36, -26), Vector2(-14, -16), Vector2(-26, -36), Vector2(-4, -18)]), frill, 2.5)
	_eye(Vector2(12, -8), 5.0, look["eye"], 2.0 if (down and p["eye"] > 1.5) else p["eye"])
	Rig._dot(Vector2(40, -2), 2.0, INK)
	_xf(_cur())
