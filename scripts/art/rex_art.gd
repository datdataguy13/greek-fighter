class_name RexArt
extends RefCounted

# The dinosaur ("beast": "rex"): two enormous legs, a tail like a tree and a
# head to match, and two arms that do their best. Shares the beasts' poses
# (BeastArt.pose: bn and bf are the near and far foot) except for attacks,
# and adds two values of its own: "whip" (0 to 1, turning round to bring the
# tail to the front) and "arms" (0 to 1, how far they reach, such as it is).

const INK := Rig.INK


static func attack(p: Dictionary, f: FighterSim) -> void:
	var m := f.move
	var t := float(f.t)
	var s0: float = m["startup"]
	var a: float = m["active"]
	var w := clampf(t / maxf(1.0, s0), 0.0, 1.0)
	var s := 0.0
	if t > s0 and t <= s0 + a:
		s = 1.0
	elif t > s0 + a:
		s = maxf(0.0, 1.0 - (t - s0 - a) / maxf(1.0, m["recovery"]))
	var wu := w * (1.0 - s)
	match m["anim"]:
		"arms":
			p["arms"] = s
			p["lean"] = 12.0 * s
			p["hr"] = -0.12 * s
			p["jaw"] = 0.25 * s
		"stomp":
			p["bn"] = Vector2(20.0 * wu + 104.0 * s, -70.0 * wu - 78.0 * s)
			p["lean"] = -14.0 * maxf(wu, s)
			p["tilt"] = -0.12 * s
			p["jaw"] = 0.4 * s
			p["tail"] = -0.3 * s
		"low":
			p["bn"] = Vector2(94.0 * s, -34.0 * wu)
			p["drop"] += 20.0 * maxf(wu, s)
		"tail", "tail_low", "tail_up":
			p["whip"] = maxf(s, 0.35 * wu)
			p["drop"] += 12.0 * s
			p["tail"] = {"tail": 0.0, "tail_low": -0.42, "tail_up": 0.8}[m["anim"]] * s
			p["jaw"] = 0.5 * s
		"air":
			p["bn"] = Vector2(66, -24)
			p["bf"] = Vector2(-10, -58)
			p["jaw"] = 0.5 * s
		"chomp":
			var snap := absf(cos((t - s0) * 0.24)) if s >= 1.0 and m["hits"] > 1 else 0.0
			p["hx"] = -26.0 * wu + 62.0 * s
			p["hy"] += -34.0 * wu + 46.0 * s
			p["hr"] = -0.3 * wu + 0.16 * s
			p["jaw"] = maxf(wu, maxf(snap, 0.08 * s))
			p["lean"] = -10.0 * wu + 30.0 * s
			p["drop"] += 8.0 * s
			if s >= 1.0 and m["hits"] > 1:
				BeastArt._trot(p, t * 0.4, 30.0, 26.0)
		_:
			p["jaw"] = maxf(wu * 0.5, s)
			p["hr"] = -0.3 * s


static func draw(look: Dictionary, p: Dictionary, t: float) -> void:
	var body: Color = look["body"]
	var belly: Color = look["belly"]
	var stripe: Color = look["stripe"]
	var far := body.darkened(0.22)
	var whip: float = p.get("whip", 0.0)
	var breath := sin(t * 2.6) * 2.0
	var y0: float = -146.0 + p["drop"] + breath
	var lean: float = p["lean"]
	var hip := Vector2(-20.0 + lean * 0.5, y0)
	var chest := Vector2(48.0 + lean, y0 - 42.0)
	# Turning his back squeezes him flat for a moment, then he's facing away.
	var turn := cos(PI * clampf(whip, 0.0, 1.0))
	if absf(turn) < 0.18:
		turn = 0.18 * (1.0 if turn >= 0.0 else -1.0)
	var root := BeastArt._about(Vector2(0, y0), p["rot"]) * BeastArt._about(hip, p["tilt"]) * Transform2D(0.0, Vector2(turn, 1.0), 0.0, Vector2.ZERO)
	BeastArt._xf(root)

	_leg(hip + Vector2(6, 8), Vector2(-34, 0) + p["bf"], far)
	_arm(chest + Vector2(14, 16), p, far, t)
	# Tail: a long taper, straight out behind (longer when he means it).
	var pts: Array = []
	var radii: Array = []
	var reach := 178.0 + 62.0 * maxf(0.0, whip)
	for i in 8:
		var u := i / 7.0
		var a: float = PI + 0.12 + p["tail"] * 0.75 + sin(t * 2.2 - u * 2.4) * 0.12 * u * (1.0 - whip)
		pts.append(hip + Vector2(cos(a), sin(a)) * reach * u + Vector2(0, 16.0 * sin(u * PI)))
		radii.append(lerpf(43.0, 5.0, pow(u, 0.8)))
	Rig._limb(pts, radii, body)
	for i in range(1, 6):
		var c: Vector2 = pts[i]
		var r: float = radii[i]
		_band(c + Vector2(0, -r * 0.88), r * 0.62, r * 0.9, stripe)
	# The body, chest high, and a pale tummy.
	Rig._limb([hip, chest], [50.0, 43.0], body)
	Rig._ci.draw_colored_polygon(BeastArt._ellipse((hip + chest) * 0.5 + Vector2(16, 26), 48, 17), Rig._c(belly))
	for i in 3:
		_band(hip.lerp(chest, 0.05 + i * 0.4) + Vector2(-6, -43), 13.0, 30.0, stripe)
	_leg(hip + Vector2(-4, 10), Vector2(24, 0) + p["bn"], body)
	_head(look, p, chest, t, root)
	BeastArt._xf(root)
	_arm(chest + Vector2(2, 20), p, body, t)
	Rig._ci.draw_set_transform_matrix(Rig._base)


# A stripe down from the back.
static func _band(top: Vector2, half: float, depth: float, col: Color) -> void:
	Rig._ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-half, 0), top + Vector2(half, 0), top + Vector2(half * 0.15, depth)]), Rig._c(col))


static func _leg(top: Vector2, foot: Vector2, col: Color) -> void:
	# Bird legs: knee forward, then a long shin down to a three-toed foot.
	var ankle := foot + Vector2(-8, -22)
	var ik := Rig._ik(top, ankle, 76.0, 70.0, -1.0)
	ik[0] = Vector2(ik[0].x, minf(ik[0].y, -34.0))   # lying down, his knee rests on the ground
	Rig._limb([top, ik[0], ik[1]], [38.0, 19.0, 12.0], col)
	var a: Vector2 = ik[1]
	var sole := a + Vector2(8, 22)
	Rig._limb([a, sole + Vector2(18, -9)], [11.0, 9.0], col)
	for k in 3:
		var toe := sole + Vector2(12.0 + k * 13.0, -4)
		Rig._poly(PackedVector2Array([toe + Vector2(-5, -6), toe + Vector2(12, 3), toe + Vector2(-6, 4)]), Color("f4ecd8"), 2.0)


# He is very proud of these.
static func _arm(sh: Vector2, p: Dictionary, col: Color, t: float) -> void:
	var out: float = p.get("arms", 0.0)
	var wiggle := sin(t * 5.0) * 3.0
	var el := sh + Vector2(7.0 + 10.0 * out, 17.0 - 8.0 * out)
	var hd := el + Vector2(16.0 + 13.0 * out, -5.0 - 6.0 * out + wiggle)
	Rig._limb([sh, el, hd], [9.0, 6.5, 5.0], col)
	for k in 2:
		Rig._poly(PackedVector2Array([hd + Vector2(2, -5 + k * 6), hd + Vector2(13, -3 + k * 7), hd + Vector2(2, 0 + k * 6)]), Color("f4ecd8"), 1.8)


static func _head(look: Dictionary, p: Dictionary, chest: Vector2, _t: float, root: Transform2D) -> void:
	var body: Color = look["body"]
	var hc := chest + Vector2(42.0 + p["hx"], -62.0 + p["hy"])
	Rig._limb([chest + Vector2(2, -8), hc + Vector2(-6, 6)], [40.0, 30.0], body)
	BeastArt._xf(root * Transform2D(p["hr"], hc))
	# Lower jaw on its hinge, with the gape behind it.
	var open := clampf(p["jaw"], 0.0, 1.0) * 0.72
	var hinge := Vector2(-6, 14)
	var tip := hinge + Vector2(92, 4).rotated(open)
	if open > 0.04:
		Rig._poly(PackedVector2Array([hinge, Vector2(92, 12), tip]), Color("7a1a24"), 2.5)
		Rig._ci.draw_colored_polygon(PackedVector2Array([hinge.lerp(tip, 0.2), hinge.lerp(tip, 0.55) + Vector2(4, -11), hinge.lerp(tip, 0.84)]), Rig._c(Color("e06a7a")))
	var n := Vector2(-sin(open), cos(open))
	if open > 0.04:
		for k in 5:
			var b := hinge.lerp(tip, 0.36 + k * 0.14)
			Rig._poly(PackedVector2Array([b + Vector2(-5, 1), b + Vector2(5, 1), b - n * 13.0]), Color("f8f2e0"), 1.6)
	Rig._poly(PackedVector2Array([hinge + Vector2(-10, -4), tip, tip + n * 11.0, hinge.lerp(tip, 0.5) + n * 20.0, hinge + n * 20.0 + Vector2(-8, 0)]), body.darkened(0.08), 3.0)
	for k in 6:
		var x := 28.0 + k * 11.5
		Rig._poly(PackedVector2Array([Vector2(x - 5, 11), Vector2(x + 5, 11), Vector2(x, 23.0 if k % 2 == 0 else 19.0)]), Color("f8f2e0"), 1.6)
	# Skull: a big square box of a head.
	Rig._poly(PackedVector2Array([Vector2(-34, 8), Vector2(-34, -20), Vector2(-14, -39), Vector2(18, -40), Vector2(34, -29), Vector2(80, -25),
		Vector2(97, -13), Vector2(98, 9), Vector2(84, 14), Vector2(24, 15), Vector2(-8, 22), Vector2(-28, 22)]), body, 3.0)
	_band(Vector2(-12, -37), 9.0, 22.0, look["stripe"])
	_band(Vector2(10, -38), 8.0, 16.0, look["stripe"])
	Rig._dot(Vector2(87, -12), 3.2, INK)
	Rig._stroke(Vector2(40, -20), Vector2(74, -17), body.lightened(0.22), 4.0)
	BeastArt._eye(Vector2(20, -20), 9.5, look["eye"], p["eye"])
