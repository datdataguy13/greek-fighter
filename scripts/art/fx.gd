class_name Fx
extends RefCounted

# Projectile art and one-shot effects (hit sparks, comic words, dust).
# Callers pass screen positions; `dir` is +1 when the thing travels right.

const INK := Color("17121c")
const WORDS := ["POW!", "WHAM!", "BAM!", "KRAK!", "THWACK!", "BOOM!"]

# Each fighter's element (Roster.FLAVOR): the main and highlight colour of
# their special-move hits.
const ELEMENTS := {
	"lightning": [Color("fff07a"), Color("ffffff")],
	"water": [Color("3fa8f0"), Color("d8f4ff")],
	"soulfire": [Color("8a5af0"), Color("9cffd8")],
	"divine": [Color("f5c542"), Color("fff8d0")],
	"fire": [Color("f2502e"), Color("ffd24a")],
	"moon": [Color("b8d0ff"), Color("ffffff")],
	"wind": [Color("c8f0e0"), Color("ffffff")],
	"bronze": [Color("d88a3a"), Color("ffe0a0")],
	"earth": [Color("8a6a44"), Color("d8c098")],
	"stone": [Color("8a9488"), Color("b8f0a0")],
	"witchfire": [Color("6ad04a"), Color("e8a0ff")],
	"flora": [Color("f06a9a"), Color("b8f08a")],
	"time": [Color("e8c878"), Color("fff8e0")],
	"ice": [Color("9adcff"), Color("ffffff")],
}

static var _ci: Variant   # a CanvasItem, or a Pen batching for one


static func _poly(flat: Array, col: Color, ink := 3.0) -> void:
	var pts := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		pts.append(Vector2(flat[i], flat[i + 1]))
	_ci.draw_colored_polygon(pts, col)
	if ink > 0.0:
		pts.append(pts[0])
		_ci.draw_polyline(pts, INK, ink, UI.AA)


static func _circle(x: float, y: float, r: float, col: Color) -> void:
	_ci.draw_circle(Vector2(x, y), r, col, true, -1.0, UI.AA)


static func _ball(x: float, y: float, r: float, col: Color) -> void:
	_circle(x, y, r + 1.5, INK)
	_circle(x, y, r - 1.5, col)


static func _line(x0: float, y0: float, x1: float, y1: float, col: Color, w: float) -> void:
	_ci.draw_line(Vector2(x0, y0), Vector2(x1, y1), col, w, UI.AA)


static func _zigzag(from: Vector2, to: Vector2, steps: int, amp: float, seed: float) -> PackedVector2Array:
	var pts := PackedVector2Array([from])
	var d := to - from
	var n := Vector2(-d.y, d.x).normalized()
	for i in range(1, steps):
		var off := sin(seed * 7.3 + i * 12.7) * amp
		pts.append(from + d * (float(i) / steps) + n * off)
	pts.append(to)
	return pts


static func _burst(r_out: float, r_in: float, spikes: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in spikes * 2:
		var a := rot + i * PI / spikes
		pts.append(Vector2(cos(a), sin(a)) * (r_out if i % 2 == 0 else r_in))
	return pts


# --- projectiles -----------------------------------------------------------

static func projectile(target: Variant, p: Dictionary, pos: Vector2, floor_y: float, t: float) -> void:
	if p["kind"] == "mare" and p["delay"] <= 0:
		Rig.draw(target, Transform2D(0.0, Vector2(0.88 * p["dir"], 0.88), 0.0, pos), Beasts.MARES[p["mare"]], BeastArt.running(p["age"]), {"time": t})
		return
	if p["kind"] == "bull" and p["delay"] <= 0:
		Rig.draw(target, Transform2D(0.0, Vector2(0.86 * p["dir"], 0.86), 0.0, pos), Beasts.LOOSE_BULL, BeastArt.running(p["age"]), {"time": t})
		return
	if p["kind"] == "orthrus" and p["delay"] <= 0:
		Rig.draw(target, Transform2D(0.0, Vector2(0.72 * p["dir"], 0.72), 0.0, pos), Beasts.ORTHRUS, BeastArt.running(p["age"]), {"time": t})
		return
	var ci: Variant = Pen.begin(target)
	_ci = ci
	var dir: int = p["dir"]
	var kind: String = p["kind"]
	var age: float = p["age"]
	if p["delay"] > 0:
		# Telegraph on the ground where a delayed strike will land.
		var pulse := 0.5 + 0.5 * sin(t * 30.0)
		ci.draw_set_transform(Vector2(pos.x, floor_y), 0.0, Vector2(1.0, 0.25))
		ci.draw_arc(Vector2.ZERO, p["w"] * 0.6, 0.0, TAU, 24, Color(1, 0.9, 0.4, 0.4 + 0.5 * pulse), 6.0, UI.AA)
		_circle(0, 0, p["w"] * 0.45 * pulse, Color(1, 0.9, 0.4, 0.25))
		if kind == "birds":
			# The flock gathers overhead, circling the one it's picked.
			ci.draw_set_transform(Vector2(pos.x, floor_y), 0.0, Vector2.ONE)
			for i in 7:
				var a := t * 2.4 + i * TAU / 7.0
				_crow(cos(a) * 150.0, -floor_y * 0.82 + sin(a) * 34.0 + (i % 3) * 18.0, 0.8, t * 14.0 + i, -1 if sin(a) > 0.0 else 1)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		Pen.end(ci)
		return
	var spin := 0.0
	if kind in ["caduceus", "axe", "apple", "boulder", "potion", "sickle", "pomegranate", "mud", "trough", "teddy"]:
		spin = age * 0.45 * dir
	elif kind in ["arrow", "venom", "syringe"]:
		spin = Vector2(p["vx"] * dir, p["vy"]).angle()
	ci.draw_set_transform(pos, spin, Vector2(dir, 1.0))
	match kind:
		"bolt":
			_circle(0, 0, 40, Color(1, 0.95, 0.5, 0.25))
			var z := [-60, -4, -20, -14, -26, -3, 20, -13, 14, -2, 64, 0, 16, 12, 22, 3, -22, 13, -16, 4, -58, 8]
			_poly(z, Color("fff4a8"))
			_line(-50, 0, 54, 0, Color.WHITE, 3.0)
			for i in 3:
				var a := t * 30.0 + i * 2.1
				_line(-30 - i * 22, sin(a) * 14.0, -50 - i * 22, sin(a + 1.0) * 18.0, Color(1, 0.95, 0.5, 0.8), 3.0)
		"spear":
			_line(-70, 0, 40, 0, INK, 9.0)
			_line(-70, 0, 40, 0, Color("8a5a34"), 5.0)
			_poly([36, 0, 46, -9, 78, 0, 46, 9], Color("d9dde6"), 2.5)
			for i in 3:
				_line(-80 - i * 26, -8 + i * 8, -110 - i * 26, -8 + i * 8, Color(1, 1, 1, 0.5), 3.0)
		"arrow":
			_line(-40, 0, 26, 0, Color("e8dcc0"), 4.0)
			_poly([22, 0, 28, -7, 46, 0, 28, 7], Color("d9dde6"), 2.0)
			_poly([-44, 0, -52, -8, -38, -8, -30, 0, -38, 8, -52, 8], Color("d8dde8"), 2.0)
			_line(-56, 0, -96, 0, Color(1, 1, 1, 0.45), 3.0)
		"moonbeam", "megarrow":
			var c := Color("bfe0ff") if kind == "moonbeam" else Color("ffd98a")
			_poly([-130, -22, 60, -16, 120, 0, 60, 16, -130, 22, -100, 0], Color(c, 0.45), 0.0)
			_poly([-100, -10, 70, -8, 112, 0, 70, 8, -100, 10], c)
			_line(-90, 0, 96, 0, Color.WHITE, 4.0)
			for i in 4:
				_line(-140 - i * 30, sin(t * 20.0 + i) * 16.0, -180 - i * 30, sin(t * 20.0 + i) * 16.0, Color(c, 0.7), 4.0)
		"soul":
			var wob := sin(t * 9.0) * 5.0
			_circle(0, 0, 44, Color(0.6, 0.4, 1.0, 0.2))
			_poly([-70 + wob, -6, -30, -24, 0, -30, 24, -18, 30, 0, 24, 18, 0, 30, -30, 24, -62 - wob, 12, -40, 2], Color("9a6af0"))
			_ball(4, 0, 20, Color("e8e0ff"))
			_circle(-2, -4, 5, INK)
			_circle(12, -4, 5, INK)
			_poly([0, 8, 5, 14, 10, 8], INK, 0.0)
		"caduceus":
			_line(-34, 0, 34, 0, INK, 9.0)
			_line(-34, 0, 34, 0, Color("e8c14a"), 5.0)
			_poly([20, -4, 30, -26, 6, -22, 14, -14], Color("f7f7ff"), 2.0)
			_poly([20, 4, 30, 26, 6, 22, 14, 14], Color("f7f7ff"), 2.0)
			_ball(36, 0, 7, Color("fff2a8"))
		"axe":
			_line(-30, 0, 30, 0, INK, 9.0)
			_line(-30, 0, 30, 0, Color("8a5a34"), 5.0)
			_poly([10, -4, 2, -32, 20, -38, 36, -30, 28, -4], Color("d9dde6"), 2.5)
			_poly([10, 4, 2, 32, 20, 38, 36, 30, 28, 4], Color("d9dde6"), 2.5)
		"apple":
			_ball(0, 0, 18, Color("f5c542"))
			_circle(-5, -6, 5, Color("fff2a8"))
			_poly([0, -16, 10, -30, 16, -18], Color("5aa84a"), 2.0)
		"boulder":
			_poly([-34, -10, -18, -34, 14, -36, 36, -14, 32, 20, 6, 36, -24, 30], Color("8a8078"))
			_line(-14, -18, 4, -6, INK, 3.0)
			_line(10, 10, 22, 0, INK, 3.0)
			_circle(-10, 12, 5, Color("6a625c"))
		"gadfly":
			# One very determined fly.
			var hover := sin(age * 0.5) * 4.0
			for i in 3:
				_circle(-34 - i * 16, sin(age * 0.5 - i * 0.9) * 7.0, 3.5 - i, Color(1, 1, 1, 0.55))
			var beat := 10.0 + absf(sin(age * 1.7)) * 16.0
			_poly([-4, -8 + hover, -26, -10 - beat + hover, -10, -16 - beat + hover, 6, -10 + hover], Color(0.9, 0.97, 1.0, 0.85), 2.0)
			_poly([2, -8 + hover, 4, -14 - beat + hover, 18, -8 - beat + hover, 12, -8 + hover], Color(0.9, 0.97, 1.0, 0.85), 2.0)
			_ball(-9, 1 + hover, 13, Color("3a4a3a"))
			_line(-14, -8 + hover, -14, 10 + hover, Color("e8c14a"), 3.5)
			_line(-6, -10 + hover, -6, 12 + hover, Color("e8c14a"), 3.5)
			_ball(11, hover, 10, Color("4a5a4a"))
			_ball(15, -4 + hover, 6, Color("d8302a"))
			_line(19, 4 + hover, 31, 8 + hover, INK, 3.5)
		"serpents":
			# The pair she sent to a baby's cradle, side by side along the ground.
			for s2 in 2:
				var back := -20.0 * s2
				var lift2 := -12.0 - 13.0 * s2
				var body := PackedVector2Array()
				for i in 9:
					body.append(Vector2(34.0 + back - i * 12.0, lift2 + sin(age * 0.5 + i * 0.95 + s2 * 2.0) * 7.0))
				ci.draw_polyline(body, INK, 16.0, UI.AA)
				ci.draw_polyline(body, Color("4f9a3a") if s2 == 0 else Color("2f7a5a"), 10.0, UI.AA)
				var hx := 42.0 + back
				_ball(hx, lift2 - 6.0, 10.0, Color("5fb04a") if s2 == 0 else Color("3f8a6a"))
				_circle(hx + 3.0, lift2 - 9.0, 3.0, Color("ffe14a"))
				_line(hx + 9.0, lift2 - 4.0, hx + 20.0, lift2 - 3.0 + sin(age) * 3.0, Color("d8302a"), 2.5)
		"argus":
			# One of Argus' hundred eyes, wide awake.
			_circle(0, 0, 32, Color(0.3, 0.9, 0.8, 0.25))
			_ball(0, 0, 21, Color("2fa86a"))
			_circle(0, 0, 15, Color("e8c14a"))
			_circle(1, 0, 11, Color("1f7fc8"))
			_circle(4, 0, 5.5, INK)
			_circle(1, -4, 2.5, Color.WHITE)
		"venom":
			_poly([-46, 0, -10, -16, 14, -18, 26, 0, 14, 18, -10, 16], Color("6fd04a"))
			_circle(8, -5, 5, Color("c8ff9a"))
			_circle(-58, 4, 5, Color("6fd04a"))
		"wave", "bigwave":
			var s: float = p["h"] / 112.0
			var roll := sin(t * 10.0) * 6.0
			_poly([-60 * s, 0, -50 * s, -60 * s, -10 * s, -104 * s, 40 * s + roll, -112 * s, 62 * s + roll, -84 * s, 34 * s, -78 * s,
				20 * s, -50 * s, 44 * s, 0], Color("2f8fd6"))
			_poly([-10 * s, -104 * s, 40 * s + roll, -112 * s, 62 * s + roll, -84 * s, 34 * s, -78 * s, 12 * s, -90 * s], Color("eaf8ff"), 2.5)
			_line(-34 * s, -10 * s, -26 * s, -62 * s, Color("8fd0ff"), 5.0)
			_line(-6 * s, -10 * s, 0, -52 * s, Color("8fd0ff"), 5.0)
			for i in 3:
				_circle(-70 * s - i * 26.0, -8.0 - absf(sin(t * 12.0 + i)) * 20.0, 8.0, Color("eaf8ff"))
		"horse":
			var wood := Color("9a6a3c")
			var bobble := sin(t * 14.0) * 2.0
			for k in [-30.0, 26.0]:
				_poly([k - 6, -22, k + 6, -22, k + 6, -50, k - 6, -50], wood.darkened(0.15), 2.5)
			_poly([-48, -52 + bobble, -42, -92 + bobble, 36, -92 + bobble, 44, -52 + bobble], wood)
			_poly([22, -88 + bobble, 36, -132 + bobble, 54, -138 + bobble, 72, -116 + bobble, 62, -108 + bobble, 50, -116 + bobble, 44, -88 + bobble], wood)
			_circle(56, -126 + bobble, 3, INK)
			_poly([-46, -90 + bobble, -64, -64 + bobble, -54, -60 + bobble, -42, -78 + bobble], Color("5a3a24"), 2.5)
			_poly([-56, -24, 56, -24, 56, -16, -56, -16], wood.darkened(0.3), 2.5)
			for k in [-38.0, 38.0]:
				_ball(k, -12, 13, wood.darkened(0.1))
				_line(k, -12, k + cos(age * 0.4) * 9.0, -12 + sin(age * 0.4) * 9.0, INK, 3.0)
		"argo":
			var wood2 := Color("a8743e")
			var bob := sin(t * 5.0) * 4.0
			_poly([-150, -70 + bob, -120, -10 + bob, 110, -10 + bob, 170, -96 + bob, 120, -66 + bob, -110, -66 + bob], wood2, 4.0)
			_line(-10, -66 + bob, -10, -230 + bob, INK, 12.0)
			_line(-10, -66 + bob, -10, -230 + bob, wood2.darkened(0.15), 7.0)
			_poly([-96, -214 + bob, 80, -214 + bob, 96, -150 + bob, 80, -92 + bob, -96, -92 + bob, -84, -150 + bob], Color("f4ead0"), 4.0)
			_poly([-88, -170 + bob, 90, -170 + bob, 94, -146 + bob, -84, -146 + bob], Color("2f5fb8"), 0.0)
			for k in 5:
				_ball(-100.0 + k * 44.0, -52 + bob, 13, [Color("a8201e"), Color("e2b93b"), Color("2f7a4f")][k % 3])
				var sw := sin(t * 8.0 + k) * 12.0
				_line(-100.0 + k * 44.0, -30 + bob, -120.0 + k * 44.0 - sw, 8, Color("6a4a2a"), 4.0)
			_circle(150, -84 + bob, 5, Color.WHITE)
			for i in 4:
				_circle(-170.0 - i * 30.0, -6.0 - absf(sin(t * 10.0 + i)) * 22.0, 10.0, Color("eaf8ff"))
		"skybolt", "megabolt":
			var wide: float = p["w"]
			var top := -floor_y - 20.0
			for k in (3 if kind == "megabolt" else 1):
				var ox := (k - 1) * wide * 0.3 if kind == "megabolt" else 0.0
				var pts := _zigzag(Vector2(ox + sin(t * 50.0 + k) * 10.0, top), Vector2(ox, 0), 9, wide * 0.22, floor(t * 30.0) + k)
				ci.draw_polyline(pts, Color(1, 0.95, 0.5, 0.35), wide * 0.5, UI.AA)
				ci.draw_polyline(pts, Color("fff4a8"), 14.0, UI.AA)
				ci.draw_polyline(pts, Color.WHITE, 5.0, UI.AA)
			_circle(0, 0, wide * 0.5, Color(1, 0.95, 0.6, 0.5))
			ci.draw_colored_polygon(_burst(wide * 0.6, wide * 0.25, 8, t * 20.0), Color("fff4a8"))
		"pillar":
			var w2: float = p["w"]
			for k in 5:
				var fx := (k - 2) * w2 * 0.2
				var fh := floor_y * (0.7 + 0.3 * sin(t * 14.0 + k * 1.9))
				_poly([fx - w2 * 0.16, 0, fx - w2 * 0.1, -fh * 0.6, fx + sin(t * 20.0 + k) * 10.0, -fh, fx + w2 * 0.1, -fh * 0.6, fx + w2 * 0.16, 0],
					Color("7a3ad0") if k % 2 == 0 else Color("b86af0"), 0.0)
			_poly([-w2 * 0.2, 0, -w2 * 0.1, -floor_y * 0.5, 0, -floor_y * 0.75, w2 * 0.1, -floor_y * 0.5, w2 * 0.2, 0], Color("e8d0ff"), 0.0)
			ci.draw_set_transform(pos, 0.0, Vector2(1.0, 0.25))
			ci.draw_arc(Vector2.ZERO, w2 * 0.6, 0.0, TAU, 24, Color("b86af0"), 8.0, UI.AA)
		"hands":
			var up := minf(1.0, age / 4.0)
			for k in [-28.0, 4.0, 34.0]:
				var hh: float = (110.0 + k * 0.6) * up + sin(t * 16.0 + k) * 5.0
				_line(k, 0, k + 6, -hh, INK, 17.0)
				_line(k, 0, k + 6, -hh, Color("7fd8c0"), 11.0)
				for fng in [-10.0, -3.0, 4.0, 11.0]:
					_line(k + 6, -hh, k + 6 + fng, -hh - 18.0, INK, 7.0)
					_line(k + 6, -hh, k + 6 + fng, -hh - 18.0, Color("b8f5e0"), 3.5)
			_circle(0, 0, 50, Color(0.5, 1.0, 0.85, 0.2))
		"spartoi":
			var rise := minf(1.0, age / 3.0) * 150.0
			var bone := Color("ece6d2")
			_line(0, 0, 0, -rise * 0.62, INK, 12.0)
			_line(0, 0, 0, -rise * 0.62, bone, 7.0)
			for rb in [0.3, 0.42, 0.54]:
				_line(-18, -rise * rb, 18, -rise * rb, INK, 8.0)
				_line(-18, -rise * rb, 18, -rise * rb, bone, 4.0)
			_ball(0, -rise * 0.8, 19, bone)
			_circle(-6, -rise * 0.82, 4, INK)
			_circle(7, -rise * 0.82, 4, INK)
			_line(-7, -rise * 0.72, 8, -rise * 0.72, INK, 2.5)
			_line(18, -rise * 0.54, 44, -rise * 0.9, INK, 8.0)
			_line(18, -rise * 0.54, 44, -rise * 0.9, bone, 4.0)
			_poly([40, -rise * 0.9, 52, -rise * 0.9 - 60, 60, -rise * 0.9 - 56, 52, -rise * 0.9 + 4], Color("d9dde6"), 2.5)
			_poly([-12, -rise * 0.94, 0, -rise * 0.94 - 22, 12, -rise * 0.94], Color("c9973a"), 2.5)
			for k in [-40.0, 40.0]:
				_poly([k - 14, 0, k, -22, k + 14, 0], Color("6a4a32"), 2.5)
		"potion":
			# Medea's brew: a stoppered flask trailing green vapour.
			_circle(0, 0, 30, Color(0.6, 1.0, 0.4, 0.22))
			_ball(0, 6, 17, Color("6fd04a"))
			_poly([-6, -8, -6, -22, 6, -22, 6, -8], Color("d9dde6"), 2.5)
			_poly([-8, -22, -8, -30, 8, -30, 8, -22], Color("8a5a34"), 2.0)
			_circle(-5, 2, 5, Color("d8ffb8"))
		"flames":
			# Colchian fire: tongues of flame bursting up from the ground.
			var w3: float = p["w"]
			var up2 := minf(1.0, age / 3.0)
			var fh2: float = p["h"] * up2
			for k in 5:
				var fx2 := (k - 2) * w3 * 0.18
				var hk := fh2 * (0.6 + 0.4 * sin(t * 18.0 + k * 2.3))
				var c2 := Color("e2502a") if k % 2 == 0 else Color("f5a524")
				_poly([fx2 - w3 * 0.16, 0, fx2 - w3 * 0.08, -hk * 0.55, fx2 + sin(t * 24.0 + k) * 8.0, -hk, fx2 + w3 * 0.08, -hk * 0.55, fx2 + w3 * 0.16, 0], c2, 0.0)
			_poly([-w3 * 0.18, 0, -w3 * 0.08, -fh2 * 0.4, 0, -fh2 * 0.62, w3 * 0.08, -fh2 * 0.4, w3 * 0.18, 0], Color("fff0a0"), 0.0)
			ci.draw_set_transform(pos, 0.0, Vector2(1.0, 0.25))
			ci.draw_arc(Vector2.ZERO, w3 * 0.6, 0.0, TAU, 24, Color("f5a524"), 8.0, UI.AA)
		"chariot":
			# The golden chariot of Helios, pulled by two serpent-dragons.
			var bob2 := sin(t * 6.0) * 4.0
			_circle(-40, -110 + bob2, 120, Color(1.0, 0.8, 0.3, 0.18))
			for k in 2:
				var dx := 40.0 + k * 70.0
				var nk := PackedVector2Array()
				for i in 7:
					nk.append(Vector2(dx + i * 12.0, -40.0 - i * 9.0 + sin(t * 10.0 + i + k) * 6.0 + bob2))
				_ci.draw_polyline(nk, INK, 20.0)
				_ci.draw_polyline(nk, Color("2f8a4a") if k == 0 else Color("3a9a5a"), 13.0)
				var hd2: Vector2 = nk[6]
				_poly([hd2.x - 8, hd2.y - 10, hd2.x + 24, hd2.y - 4, hd2.x + 22, hd2.y + 8, hd2.x - 6, hd2.y + 10], Color("3fa05a"), 2.5)
				_circle(hd2.x + 8, hd2.y - 3, 3, Color("ffe14a"))
				_poly([hd2.x + 22, hd2.y + 2, hd2.x + 50 + sin(t * 30.0) * 6.0, hd2.y - 4, hd2.x + 46, hd2.y + 10], Color("f5a524"), 0.0)
			_poly([-120, -40 + bob2, -110, -110 + bob2, 20, -110 + bob2, 40, -40 + bob2], Color("e8b830"), 4.0)
			_poly([-100, -96 + bob2, 14, -96 + bob2, 22, -56 + bob2, -94, -56 + bob2], Color("c9902a"), 0.0)
			_ball(-40, -76 + bob2, 16, Color("fff0a0"))
			_ball(-60, -28 + bob2, 30, Color("e8b830"))
			for k in 6:
				var sa := k * TAU / 6.0 + age * 0.3
				_line(-60, -28 + bob2, -60 + cos(sa) * 26.0, -28 + bob2 + sin(sa) * 26.0, Color("8a5a1a"), 4.0)
			for i in 4:
				_circle(-150.0 - i * 34.0, -60.0 - absf(sin(t * 10.0 + i)) * 26.0 + bob2, 12.0 - i * 2.0, Color(1.0, 0.85, 0.4, 0.6))
		"sickle":
			# Kronos' harpe, spinning end over end.
			_circle(0, 0, 40, Color(1.0, 0.85, 0.5, 0.18))
			_line(-30, 0, 18, 0, INK, 9.0)
			_line(-30, 0, 18, 0, Color("4a3424"), 5.0)
			_poly([14, -4, 24, -12, 28, -34, 14, -52, -8, -58, 8, -44, 18, -26, 16, -8], Color("d9dde6"), 2.5)
			for i in 3:
				var a := -age * 0.45 * dir - (i + 1) * 0.5
				_line(cos(a) * 34.0, sin(a) * 34.0, cos(a - 0.3) * 34.0, sin(a - 0.3) * 34.0, Color(1, 1, 1, 0.5 - i * 0.15), 4.0)
		"roar":
			# The Nemean Lion's roar: rings of sound rolling outward.
			for k in 3:
				var u := fposmod(age / 14.0 + k / 3.0, 1.0)
				var rr := 24.0 + u * 70.0
				var col := Color(1.0, 0.9, 0.6, 0.85 * (1.0 - u))
				ci.draw_arc(Vector2(-30, 0), rr, -1.0, 1.0, 14, Color(INK, 0.6 * (1.0 - u)), 11.0, UI.AA)
				ci.draw_arc(Vector2(-30, 0), rr, -1.0, 1.0, 14, col, 6.0, UI.AA)
			_circle(-20, 0, 30, Color(1.0, 0.85, 0.5, 0.18))
		"mud":
			# A clod of mud, flung by a boar.
			_poly([-22, -8, -10, -22, 8, -20, 22, -6, 18, 14, 0, 22, -18, 16], Color("6a4a2e"))
			_circle(-6, -8, 6, Color("8a6a44"))
			_circle(8, 6, 4, Color("4a321e"))
		"hellfire":
			# Cerberus breathes fire from three mouths at once.
			for k in 3:
				var fy := (k - 1) * 22.0 + sin(t * 18.0 + k * 2.0) * 4.0
				var fl := 0.85 + 0.15 * sin(t * 24.0 + k)
				_poly([-44 * fl, fy, -14, fy - 14, 14, fy - 12, 24, fy, 14, fy + 12, -14, fy + 14], Color("e2502a"))
				_poly([-24 * fl, fy, -4, fy - 7, 12, fy - 5, 16, fy, 12, fy + 5, -4, fy + 7], Color("ffd24a"), 0.0)
		"serpent":
			# A serpent bursting up out of the swamp under the target.
			var up3 := minf(1.0, age / 3.0)
			var top: float = p["h"] * 0.85 * up3
			var sway := sin(t * 10.0) * 10.0
			var green := Color("3f7a4a")
			var pts := PackedVector2Array()
			for k in 7:
				var u := k / 6.0
				pts.append(Vector2(sin(u * 4.0) * 16.0 + sway * u, -top * u))
			ci.draw_polyline(pts, INK, 30.0, UI.AA)
			ci.draw_polyline(pts, green, 23.0, UI.AA)
			ci.draw_polyline(pts, Color("c8d890"), 7.0, UI.AA)
			var hd := pts[pts.size() - 1]
			_poly([hd.x - 16, hd.y + 6, hd.x - 12, hd.y - 16, hd.x + 30, hd.y - 6, hd.x + 32, hd.y + 4, hd.x + 4, hd.y + 10], green)
			_poly([hd.x + 2, hd.y + 8, hd.x + 30, hd.y + 6, hd.x + 26, hd.y + 22], Color("7a1a24"), 2.0)
			_circle(hd.x + 6, hd.y - 6, 4, Color("f5d040"))
			_poly([hd.x - 12, hd.y - 10, hd.x - 28, hd.y - 30, hd.x - 4, hd.y - 14], Color("b83a3a"), 2.0)
			ci.draw_set_transform(pos, 0.0, Vector2(1.0, 0.25))
			ci.draw_arc(Vector2.ZERO, p["w"] * 0.6, 0.0, TAU, 24, Color("6a8a4a"), 8.0, UI.AA)
		"pomegranate":
			_circle(0, 0, 28, Color(1.0, 0.4, 0.5, 0.2))
			_ball(0, 2, 17, Color("c8283a"))
			_poly([-7, -12, -4, -22, 0, -15, 4, -22, 7, -12], Color("e8a040"), 2.0)
			_circle(-5, -3, 4, Color("ff8a9a"))
		"thorns", "bloom":
			# Thorny vines bursting from the ground, with flowers opening on them.
			var big := kind == "bloom"
			var grow := minf(1.0, age / 4.0)
			var hgt: float = p["h"] * grow
			var n := 5 if big else 3
			for k in n:
				var vx: float = (k - (n - 1) * 0.5) * p["w"] / n
				var vh := hgt * (0.75 + 0.25 * sin(k * 2.1 + t * 6.0))
				var vine := PackedVector2Array()
				for i in 8:
					var u := i / 7.0
					vine.append(Vector2(vx + sin(u * 7.0 + k + t * 5.0) * 12.0, -vh * u))
				_ci.draw_polyline(vine, INK, 15.0)
				_ci.draw_polyline(vine, Color("2f7a3a"), 9.0)
				for i in range(1, 7):
					var pt: Vector2 = vine[i]
					_poly([pt.x, pt.y - 4, pt.x + (12 if i % 2 == 0 else -12), pt.y - 10, pt.x, pt.y + 4], Color("4aa04a"), 2.0)
				var tip: Vector2 = vine[7]
				var open := grow * (1.4 if big else 1.0)
				for pe in 5:
					var a := pe * TAU / 5.0 + t * 2.0
					_ball(tip.x + cos(a) * 10.0 * open, tip.y + sin(a) * 10.0 * open, 8.0 * open, Color("f06a9a"))
				_ball(tip.x, tip.y, 6.0, Color("ffe07a"))
			if big:
				for i in 8:
					var py := -fmod(t * 160.0 + i * 70.0, hgt + 1.0)
					_circle(sin(t * 3.0 + i) * p["w"] * 0.5, py, 6.0, Color(1.0, 0.6, 0.8, 0.8))
		"pile":
			# Better out than in.
			var up := minf(1.0, age / 10.0) * minf(1.0, maxf(0.0, p["life"]) / 30.0)
			var sq := 1.0 + 0.25 * maxf(0.0, 1.0 - age / 16.0)
			ci.draw_set_transform(pos, 0.0, Vector2(sq, up / sq))
			_poly([-46, 2, -44, -12, -28, -18, 28, -18, 44, -12, 46, 2], Color("6b4423"))
			_poly([-31, -14, -28, -29, -16, -33, 18, -33, 30, -27, 31, -14], Color("7a5029"))
			_poly([-17, -29, -13, -43, 2, -54, 5, -44, 16, -40, 17, -29], Color("8a5c30"))
			_line(-26, -9, 8, -9, Color("a87a48"), 3.5)
			_line(-16, -24, 6, -24, Color("a87a48"), 3.5)
			for i in 3:
				var a := t * (5.0 + i) + i * 2.1
				_circle(cos(a) * (30.0 + i * 8.0), -58.0 + sin(a * 1.7) * 16.0, 3.0, INK)
				var sx := -24.0 + i * 24.0
				var rise := fposmod(t * 0.7 + i * 0.37, 1.0)
				_line(sx + sin(rise * 9.0) * 5.0, -50.0 - rise * 34.0, sx + sin(rise * 9.0 + 1.4) * 5.0, -62.0 - rise * 34.0, Color(0.6, 0.85, 0.3, 0.8 * (1.0 - rise)), 3.5)
		"puck":
			for i in 3:
				_line(-34 - i * 24, -6 + i * 6, -62 - i * 26, -6 + i * 6, Color(0.8, 0.94, 1.0, 0.7), 3.5)
			_poly([-21, -8, 21, -8, 23, -4, 23, 6, 19, 10, -19, 10, -23, 6, -23, -4], Color("1c1c22"), 3.0)
			_line(-17, -5, 17, -5, Color("6a6a76"), 3.0)
		"teddy":
			ci.draw_set_transform(pos, spin * 0.6, Vector2(dir, 1.0))
			GuestArt.teddy(ci)
		"syringe":
			# Three flavours, all of them good for you.
			GuestArt.syringe(ci, [Color("ff7ab8"), Color("7ae05a"), Color("5ab8ff")][int(absf(float(p.get("vy", 0.0))) * 10.0) % 3])
		"unicorn":
			GuestArt.unicorn(ci, age, absf(p["vx"]), t)
		"hamster":
			# Thunderpaws: very small, very round, extremely fast, own helmet.
			var hop := -absf(sin(age * 0.55)) * 12.0
			for i in 5:
				var zx := -60.0 - i * 30.0
				var z := sin(t * 40.0 + i * 2.0) * 12.0
				_line(zx, -26 + z, zx - 26, -38 - z, Color("fff07a"), 5.0)
				_line(zx - 26, -38 - z, zx - 44, -20 + z, Color.WHITE, 3.0)
			_circle(0, -34 + hop, 58, Color(1, 0.95, 0.5, 0.22))
			for k in 4:
				var sw := sin(age * 1.1 + k * PI * 0.5) * 13.0
				var lx: float = [-22.0, -12.0, 16.0, 26.0][k]
				_line(lx, -14 + hop, lx + sw, -3, INK, 9.0)
				_line(lx, -14 + hop, lx + sw, -4, Color("f0b8a0"), 5.0)
			_ball(-39, -26 + hop, 5, Color("f0b8a0"))
			_poly(_oval(-4, -34 + hop, 40, 29), Color("d8924a"), 3.0)
			_poly(_oval(4, -24 + hop, 28, 16), Color("fbeed8"), 0.0)
			_ball(28, -44 + hop, 21, Color("d8924a"))
			_circle(38, -37 + hop, 11, Color("fbeed8"))
			_circle(35, -48 + hop, 4.6, INK)
			_circle(36.5, -49.5 + hop, 1.6, Color.WHITE)
			_circle(48, -41 + hop, 3.4, Color("e87a8a"))
			_poly([40, -35, 47, -35, 46, -28, 41, -28], Color.WHITE, 1.5)
			_poly([8, -52 + hop, 11, -65 + hop, 22, -70 + hop, 35, -68 + hop, 43, -57 + hop, 42, -54 + hop], Color("1c1c22"), 2.5)
			_ball(14, -58 + hop, 6, Color("d8924a"))
		"trough":
			# One of the mares' bronze-bound feeding troughs, bones and all.
			for k in [-18.0, 4.0]:
				_line(k, -16, k + 12, -34, Color("f0e8d0"), 6.0)
				_circle(k + 12, -36, 5, Color("f0e8d0"))
			_poly([-46, -20, 46, -20, 36, 22, -36, 22], Color("7a5230"))
			_poly([-48, -24, 48, -24, 46, -12, -46, -12], Color("c9973a"), 2.5)
			_line(-20, -10, -16, 20, INK, 2.5)
			_line(20, -10, 16, 20, INK, 2.5)
		"minotaur":
			# The Minotaur charging along the floor, head down.
			var run := sin(age * 0.9) * 14.0
			var hide := Color("5a3a2a")
			_poly([-60, -10, -40 + run, 0, -28 + run, 0, -30, -60], hide.darkened(0.2), 3.0)
			_poly([20, -10, 34 - run, 0, 46 - run, 0, 40, -60], hide.darkened(0.2), 3.0)
			_poly([-70, -60, -60, -140, 10, -150, 60, -110, 56, -60, 10, -50], hide, 3.5)
			_poly([-40, -64, 20, -60, 30, -48, -36, -50], Color("c9973a"), 2.5)
			_poly([40, -130, 90, -110, 104, -80, 80, -72, 50, -90], hide.lightened(0.1), 3.0)
			_poly([64, -124, 70, -160, 82, -128], Color("ece6d2"), 2.5)
			_poly([84, -116, 112, -140, 98, -108], Color("ece6d2"), 2.5)
			_circle(86, -100, 4, Color("ff3a2a"))
			_circle(100, -82, 5, INK)
			_poly([-70, -120, -100, -110 + run * 0.5, -96, -100], hide.darkened(0.3), 2.5)
			for i in 3:
				_circle(-90.0 - i * 30.0, -6.0 - absf(sin(t * 12.0 + i)) * 18.0, 12.0 - i * 2.0, Color(0.85, 0.78, 0.65, 0.7))
		"birds":
			# The flock dives on the marked ground, bronze beaks first, shedding feathers.
			var w5: float = p["w"]
			for i in 9:
				var bx := (fmod(i * 0.37, 1.0) - 0.5) * w5
				var by := -floor_y + fmod(age * 40.0 + i * 83.0, floor_y)
				_crow(bx - (by + floor_y) * 0.12 * (1 if i % 2 == 0 else -1), by, 1.0, t * 22.0 + i, 1 if i % 2 == 0 else -1, true)
			for i in 6:
				var fx3 := (fmod(i * 0.61, 1.0) - 0.5) * w5 * 1.2
				var fy3 := -fmod(age * 9.0 + i * 47.0, 160.0)
				_poly([fx3, fy3, fx3 + 5, fy3 - 16, fx3 + 2, fy3 - 22, fx3 - 3, fy3 - 6], Color("2a2430"), 1.5)
		"volley":
			# Arrows raining down on the marked ground.
			var w4: float = p["w"]
			for i in 9:
				var ax := (fmod(i * 0.37, 1.0) - 0.5) * w4
				var ay := -floor_y + fmod(age * 46.0 + i * 83.0, floor_y)
				_line(ax, ay - 44, ax, ay, Color("e8dcc0"), 4.0)
				_poly([ax, ay + 14, ax - 6, ay, ax + 6, ay], Color("d9dde6"), 2.0)
				_poly([ax, ay - 44, ax - 6, ay - 54, ax + 6, ay - 54], Color("c8201e"), 1.5)
		"discus":
			var squash := absf(sin(age * 0.5)) * 0.6 + 0.4
			ci.draw_set_transform(pos, 0.0, Vector2(1.0, squash))
			_ball(0, 0, 30, Color("c9973a"))
			_circle(0, 0, 12, Color("e8c878"))
			ci.draw_set_transform(pos, 0.0, Vector2.ONE)
			for i in 3:
				_line(-50.0 * dir - i * 24.0 * dir, (i - 1) * 8.0, -70.0 * dir - i * 24.0 * dir, (i - 1) * 8.0, Color(1, 1, 1, 0.5), 3.0)
		_:
			_ball(0, 0, 22, Color("ffd24a"))
			_circle(-4, -5, 7, Color.WHITE)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Pen.end(ci)


# --- one-shot effects ------------------------------------------------------

# e: {kind, x, y, t, life, size, col, word, rot} with x/y already on screen.
# A crow (a Stymphalian bird): black, with a bronze beak and wing-tips.
# `flap` drives the wingbeat; `dive` points it beak-down.
# The end of Diomedes: his own mares close in on where he fell, there is a
# cloud of dust, and his crown comes back out. `f` counts frames since the K.O.
const FEAST_HIDE := 96   # when the dust has him covered

static func feast(target: Variant, pos: Vector2, f: int, t: float) -> void:
	var ci: Variant = Pen.begin(target)
	for k in 4:
		var side := -1.0 if k % 2 == 0 else 1.0
		var spot: float = pos.x + side * (120.0 + (k / 2) * 95.0)
		var u := clampf((f - 34.0 - k * 5.0) / 55.0, 0.0, 1.0)
		if u <= 0.0:
			continue
		var pose := BeastArt.running(f * 1.0)
		if u >= 1.0:
			pose = BeastArt.grazing(t + k)
			if f < 175:
				pose["jaw"] = 0.4 + 0.4 * sin(f * 0.7 + k)
		var x := lerpf(spot + side * 900.0, spot, u)
		Rig.draw(ci, Transform2D(0.0, Vector2(-side * 0.88, 0.88), 0.0, Vector2(x, pos.y - (k / 2) * 10.0)), Beasts.MARES[k], pose, {"time": t + k})
	_ci = ci
	ci.draw_set_transform(pos, 0.0, Vector2.ONE)
	var dust := clampf((f - 78.0) / 14.0, 0.0, 1.0) * clampf((192.0 - f) / 20.0, 0.0, 1.0)
	if dust > 0.0:
		for layer in 2:
			for i in 11:
				var a := i * 2.4 + f * 0.09
				var r := (44.0 + 12.0 * sin(f * 0.5 + i * 1.9)) * dust
				_circle(cos(a) * 92.0, -58.0 + sin(a * 1.3) * 40.0, r + (4.0 if layer == 0 else 0.0), INK if layer == 0 else Color("d8c4a0").lightened(0.1 * (i % 3)))
		for i in 4:
			var b := f * 0.35 + i * TAU / 4.0
			_poly(Array(_burst(20.0, 8.0, 5, b)).reduce(func(acc: Array, v: Vector2) -> Array: return acc + [v.x + cos(b) * 120.0, v.y - 66.0 + sin(b) * 62.0], []), Color("ffe14a"), 2.5)
	if f >= 138:
		# Ptoo.
		var c := minf(1.0, (f - 138.0) / 34.0)
		var hop := maxf(0.0, sin(clampf((f - 172.0) / 14.0, 0.0, 1.0) * PI)) * 16.0
		var at := pos + Vector2(-20.0 + c * 60.0, -60.0 + 54.0 * c - sin(c * PI) * 170.0 - hop)
		ci.draw_set_transform(at, c * TAU * 1.5, Vector2(1.5, 1.5))
		_poly([-22, -10, 22, -10, 26, 12, 14, 2, 8, 16, 0, 2, -8, 16, -14, 2, -26, 12], Color("e0b23a"))
		_circle(0, -4, 4, Color("c8201e"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Pen.end(ci)


static func _oval(x: float, y: float, rx: float, ry: float) -> Array:
	var out := []
	for k in 18:
		out.append(x + cos(k * TAU / 18.0) * rx)
		out.append(y + sin(k * TAU / 18.0) * ry)
	return out


static func _crow(x: float, y: float, s: float, flap: float, dir: int, dive := false) -> void:
	var up := sin(flap) * 14.0 * s
	var body := Color("1e1a24")
	var bronze := Color("c9893a")
	if dive:
		# Wings swept back, beak to the ground.
		_poly([x - 26 * s, y - 30 * s - up * 0.4, x - 6 * s, y - 6 * s, x, y - 18 * s], body, 2.0)
		_poly([x + 26 * s, y - 30 * s - up * 0.4, x + 6 * s, y - 6 * s, x, y - 18 * s], body, 2.0)
		_poly([x - 7 * s, y - 22 * s, x + 7 * s, y - 22 * s, x + 6 * s, y, x - 6 * s, y], body, 2.0)
		_poly([x - 4 * s, y, x + 4 * s, y, x, y + 14 * s], bronze, 1.5)
		_circle(x - 3 * s, y - 6 * s, 2.0 * s, Color("ff5a2a"))
		return
	_poly([x - 6 * dir * s, y, x - 24 * dir * s, y - 6 * s - up, x - 34 * dir * s, y - 2 * s - up * 1.2, x - 14 * dir * s, y + 4 * s], body, 2.0)
	_poly([x + 6 * dir * s, y, x + 22 * dir * s, y - 8 * s - up, x + 32 * dir * s, y - 4 * s - up * 1.2, x + 12 * dir * s, y + 4 * s], body, 2.0)
	_ball(x, y, 9.0 * s, body)
	_poly([x + 8 * dir * s, y - 3 * s, x + 20 * dir * s, y, x + 8 * dir * s, y + 3 * s], bronze, 1.5)
	_circle(x + 4 * dir * s, y - 3 * s, 2.0 * s, Color("ff5a2a"))


static func effect(target: Variant, e: Dictionary) -> void:
	var ci: Variant = Pen.begin(target)
	_ci = ci
	var u: float = float(e["t"]) / e["life"]
	var size: float = e.get("size", 1.0)
	var pos := Vector2(e["x"], e["y"])
	match e["kind"]:
		"spark":
			var grow := 0.55 + 0.75 * sqrt(u)
			var a := 1.0 if u < 0.55 else 1.0 - (u - 0.55) / 0.45
			ci.draw_set_transform(pos, e["rot"], Vector2(size * grow, size * grow))
			var outer := _burst(64.0, 26.0, 9, 0.0)
			ci.draw_colored_polygon(outer, Color(e["col"], a))
			outer.append(outer[0])
			ci.draw_polyline(outer, Color(INK, a), 3.5, UI.AA)
			ci.draw_colored_polygon(_burst(40.0, 16.0, 9, 0.35), Color(1, 0.95, 0.55, a))
			ci.draw_colored_polygon(_burst(20.0, 9.0, 9, 0.0), Color(1, 1, 1, a))
		"block":
			var a2 := 1.0 - u
			ci.draw_set_transform(pos, 0.0, Vector2(size, size))
			ci.draw_arc(Vector2.ZERO, 20.0 + u * 46.0, 0.0, TAU, 24, Color(0.7, 0.9, 1.0, a2), 7.0 * (1.0 - u) + 1.0, UI.AA)
			for i in 6:
				var d := Vector2.RIGHT.rotated(i * TAU / 6.0 + e["rot"])
				ci.draw_line(d * (24.0 + u * 30.0), d * (40.0 + u * 50.0), Color(1, 1, 1, a2), 4.0, UI.AA)
		"glare":
			# Light pouring out of the Gorgon's eyes.
			ci.draw_set_transform(pos, 0.0, Vector2(e["dir"], 1.0))
			var fade := 1.0 - u
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(660, -90), Vector2(660, 130), Vector2(0, 10)]), Color(1.0, 0.92, 0.35, 0.38 * fade))
			for i in 5:
				ci.draw_line(Vector2(20, 0), Vector2(640, -70.0 + i * 45.0), Color(0.85, 1.0, 0.7, 0.75 * fade), 5.0 * fade + 1.0, UI.AA)
		"dust":
			ci.draw_set_transform(pos, 0.0, Vector2.ONE)
			for i in 4:
				var dx := (i - 1.5) * 26.0 * (0.4 + u) * size
				_circle(dx, -u * 18.0 - (i % 2) * 6.0, (15.0 - u * 9.0) * size, Color(0.92, 0.88, 0.8, 0.6 * (1.0 - u)))
		"ring":
			ci.draw_set_transform(pos, 0.0, Vector2(size, size))
			ci.draw_arc(Vector2.ZERO, 16.0 + u * 90.0, 0.0, TAU, 28, Color(e["col"], 1.0 - u), 9.0 * (1.0 - u) + 1.0, UI.AA)
		"heal":
			# Hearts and plus signs drifting up around someone who feels much better.
			ci.draw_set_transform(pos, 0.0, Vector2(size, size))
			for k in 9:
				var hx := sin(k * 2.4) * 74.0 + sin(u * 7.0 + k) * 7.0
				var hy := 70.0 - fposmod(k * 41.0, 130.0) - u * 130.0
				var fade2 := clampf((1.0 - u) * 2.5, 0.0, 1.0)
				if k % 2 == 0:
					GuestArt._poly(ci, GuestArt.heart(hx, hy, 11.0), Color(1.0, 0.36, 0.5, fade2), 0.0)
				else:
					ci.draw_line(Vector2(hx - 11, hy), Vector2(hx + 11, hy), Color(0.45, 1.0, 0.6, fade2), 7.0, UI.AA)
					ci.draw_line(Vector2(hx, hy - 11), Vector2(hx, hy + 11), Color(0.45, 1.0, 0.6, fade2), 7.0, UI.AA)
		"elem":
			_element(ci, pos, e["elem"], u, size, e["rot"])
		"word":
			var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - u * 5.0)
			var a3 := 1.0 if u < 0.7 else 1.0 - (u - 0.7) / 0.3
			ci.draw_set_transform(pos + Vector2(0, -u * 30.0), e["rot"], Vector2(pop, pop) * size)
			var w := UI.width(e["word"], 54)
			UI.text(ci, Vector2(-w * 0.5, 0), e["word"], 54, Color(e["col"], a3))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Pen.end(ci)


# A special move's hit, drawn in the attacker's element. u: 0..1 through its life.
static func _element(ci: Variant, pos: Vector2, elem: String, u: float, size: float, rot: float) -> void:
	var cols: Array = ELEMENTS.get(elem, ELEMENTS["bronze"])
	var main: Color = cols[0]
	var hi: Color = cols[1]
	var a := 1.0 if u < 0.5 else 1.0 - (u - 0.5) / 0.5
	ci.draw_set_transform(pos, 0.0, Vector2(size, size))
	match elem:
		"lightning":
			# Forked bolts crackling outward.
			for i in 6:
				var ang := rot + i * TAU / 6.0
				var tip := Vector2.RIGHT.rotated(ang) * (60.0 + 70.0 * sqrt(u))
				var pts := _zigzag(Vector2.ZERO, tip, 5, 12.0, i + floorf(u * 8.0))
				ci.draw_polyline(pts, Color(INK, a), 7.0, UI.AA)
				ci.draw_polyline(pts, Color(main, a), 4.0, UI.AA)
				ci.draw_polyline(pts, Color(hi, a), 1.5, UI.AA)
			_circle(0, 0, 30.0 * (1.0 - u), Color(hi, a * 0.8))
		"water", "wind", "flora":
			# Droplets (gusts, petals) flung out in an arc, plus a ring.
			ci.draw_arc(Vector2.ZERO, 20.0 + u * 80.0, 0.0, TAU, 28, Color(main, a), 6.0 * (1.0 - u) + 1.0, UI.AA)
			for i in 9:
				var ang := rot + i * TAU / 9.0
				var d := Vector2.RIGHT.rotated(ang)
				var p := d * (24.0 + 110.0 * u) + Vector2(0, 160.0 * u * u)
				if elem == "flora":
					_circle(p.x, p.y, 10.0 * (1.0 - u) + 3.0, Color(INK, a))
					_circle(p.x, p.y, 8.0 * (1.0 - u) + 2.0, Color(main if i % 2 == 0 else hi, a))
				elif elem == "water":
					_circle(p.x, p.y, 9.0 * (1.0 - u) + 3.0, Color(INK, a))
					_circle(p.x, p.y, 7.0 * (1.0 - u) + 1.5, Color(main, a))
					_circle(p.x - 2, p.y - 2, 2.5 * (1.0 - u) + 0.5, Color(hi, a))
				else:
					var q := d.rotated(1.2) * 26.0
					ci.draw_line(p, p + q, Color(hi, a * 0.9), 4.0, UI.AA)
		"soulfire", "fire", "witchfire":
			# Tongues of flame licking upward.
			for i in 7:
				var x := (i - 3) * 16.0 + sin(i * 2.3) * 6.0
				var h := (70.0 + 40.0 * absf(sin(i * 1.7))) * (0.5 + u)
				var w := 16.0 * (1.0 - u * 0.5)
				var base := Vector2(x * (0.6 + u), 14.0 - u * 30.0)
				var flame := PackedVector2Array([base + Vector2(-w, 0), base + Vector2(sin(u * 20.0 + i) * 6.0, -h), base + Vector2(w, 0)])
				ci.draw_colored_polygon(flame, Color(main, a))
				flame.append(flame[0])
				ci.draw_polyline(flame, Color(INK, a), 2.5, UI.AA)
				ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.5, 0), base + Vector2(0, -h * 0.55), base + Vector2(w * 0.5, 0)]), Color(hi, a))
			_circle(0, 0, 26.0 * (1.0 - u), Color(hi, a * 0.6))
		"divine", "moon", "ice":
			# Rays of light and a halo; the moon adds a crescent.
			for i in 12:
				var d := Vector2.RIGHT.rotated(rot * 0.5 + i * TAU / 12.0)
				ci.draw_line(d * (18.0 + 30.0 * u), d * (60.0 + 90.0 * u), Color(main, a), 5.0 if i % 2 == 0 else 2.5, UI.AA)
			ci.draw_arc(Vector2.ZERO, 34.0 + 40.0 * u, 0.0, TAU, 28, Color(hi, a), 4.0, UI.AA)
			if elem == "ice":
				for i in 6:
					var arm := Vector2.RIGHT.rotated(i * TAU / 6.0) * (16.0 + 20.0 * u)
					ci.draw_line(-arm, arm, Color(hi, a), 4.0, UI.AA)
			elif elem == "moon":
				_circle(0, -6, 26, Color(hi, a))
				_circle(10, -12, 22, Color(main.darkened(0.6), a))
			else:
				_circle(0, 0, 18.0 * (1.0 - u) + 4.0, Color(hi, a))
		"earth", "stone":
			# Chunks of rock flying out and falling.
			for i in 8:
				var d := Vector2.RIGHT.rotated(rot + i * TAU / 8.0 - PI * 0.5)
				var p := d * (20.0 + 120.0 * u) + Vector2(0, 220.0 * u * u)
				var r := 11.0 + (i % 3) * 4.0
				ci.draw_set_transform(pos + p * size, u * 6.0 + i, Vector2(size, size))
				_poly([-r, -r * 0.6, r * 0.2, -r, r, -r * 0.2, r * 0.6, r, -r * 0.7, r * 0.8], Color(main if i % 2 == 0 else main.darkened(0.2), a), 2.5 * a)
			ci.draw_set_transform(pos, 0.0, Vector2(size, size))
			if elem == "stone":
				ci.draw_arc(Vector2.ZERO, 26.0 + 60.0 * u, 0.0, TAU, 24, Color(hi, a * 0.8), 5.0, UI.AA)
			else:
				for i in 4:
					_circle((i - 1.5) * 22.0 * (0.5 + u), 10.0 - u * 14.0, 16.0 - u * 8.0, Color(0.85, 0.75, 0.6, 0.6 * a))
		"time":
			# A clock face sweeping round, shedding sand.
			ci.draw_arc(Vector2.ZERO, 30.0 + 50.0 * u, 0.0, TAU, 28, Color(main, a), 6.0, UI.AA)
			for i in 12:
				var d := Vector2.RIGHT.rotated(i * TAU / 12.0)
				ci.draw_line(d * (24.0 + 50.0 * u), d * (32.0 + 50.0 * u), Color(hi, a), 3.0, UI.AA)
			var hand := Vector2.UP.rotated(u * TAU * 1.5 + rot)
			ci.draw_line(Vector2.ZERO, hand * (26.0 + 40.0 * u), Color(INK, a), 7.0, UI.AA)
			ci.draw_line(Vector2.ZERO, hand * (26.0 + 40.0 * u), Color(hi, a), 3.5, UI.AA)
			for i in 10:
				var d2 := Vector2.RIGHT.rotated(rot + i * TAU / 10.0)
				var p2 := d2 * (20.0 + 90.0 * u) + Vector2(0, 120.0 * u * u)
				_circle(p2.x, p2.y, 4.0 * (1.0 - u) + 1.5, Color(main, a))
		_:
			# Bronze: a clash of sparks and a ringing flash.
			for i in 10:
				var d := Vector2.RIGHT.rotated(rot + i * TAU / 10.0)
				var p0 := d * (16.0 + 90.0 * u)
				ci.draw_line(p0, p0 + d * (30.0 * (1.0 - u) + 6.0) + Vector2(0, 30.0 * u), Color(hi, a), 3.5, UI.AA)
			ci.draw_colored_polygon(_burst(46.0 * (1.0 - u * 0.5), 18.0, 6, rot), Color(main, a * 0.9))
