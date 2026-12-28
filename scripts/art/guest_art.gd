class_name GuestArt
extends RefCounted

# Props that belong to the guests (Guests): a much-loved teddy bear, syringes
# and a unicorn. Drawn at the canvas's current transform, facing right, so the
# Rig can put them in a hand and Fx can send them flying.

const INK := Color("17121c")
const RAINBOW := [Color("ff4d5e"), Color("ff9a3a"), Color("ffe14a"), Color("5ad86a"), Color("4aa8ff"), Color("a86af0")]


static func _ball(ci: Variant, x: float, y: float, r: float, col: Color) -> void:
	ci.draw_circle(Vector2(x, y), r + 1.5, INK, true, -1.0, UI.AA)
	ci.draw_circle(Vector2(x, y), r - 1.5, col, true, -1.0, UI.AA)


static func _dot(ci: Variant, x: float, y: float, r: float, col: Color) -> void:
	ci.draw_circle(Vector2(x, y), r, col, true, -1.0, UI.AA)


static func _line(ci: Variant, x0: float, y0: float, x1: float, y1: float, col: Color, w: float) -> void:
	ci.draw_line(Vector2(x0, y0), Vector2(x1, y1), col, w, UI.AA)


static func _poly(ci: Variant, flat: Array, col: Color, ink := 2.5) -> void:
	var pts := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		pts.append(Vector2(flat[i], flat[i + 1]))
	ci.draw_colored_polygon(pts, col)
	if ink > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, INK, ink, UI.AA)


static func _oval(x: float, y: float, rx: float, ry: float) -> Array:
	var out := []
	for k in 18:
		out.append(x + cos(k * TAU / 18.0) * rx)
		out.append(y + sin(k * TAU / 18.0) * ry)
	return out


# Loved to bits: one button eye, one stitched shut, a patch, and some of his
# stuffing making a run for it. About 80 tall, centred on his tummy.
static func teddy(ci: Variant) -> void:
	var fur := Color("b07a48")
	var pale := Color("e2bf90")
	_ball(ci, -15, 27, 11, fur)
	_ball(ci, 15, 28, 11, fur)
	_dot(ci, -15, 29, 5, pale)
	_dot(ci, 15, 30, 5, pale)
	_ball(ci, -25, 0, 9, fur)
	# The arm she drags him by hangs on by a thread.
	_line(ci, 18, -4, 30, -10, Color("f4f0e6"), 2.0)
	_ball(ci, 33, -11, 9, fur)
	_poly(ci, _oval(0, 9, 22, 22), fur)
	_poly(ci, _oval(0, 12, 13, 14), pale, 0.0)
	_poly(ci, [2, 10, 16, 8, 17, 22, 4, 23], Color("7a9ae0"), 1.8)
	for k in 3:
		_line(ci, 5 + k * 4, 6, 6 + k * 4, 11, Color("f4f0e6"), 1.6)
	for p in [[-21, 14, 6], [-26, 19, 5], [-20, 21, 5]]:
		_dot(ci, p[0], p[1], p[2], Color("fffaf0"))
	_ball(ci, -17, -40, 9, fur)
	_ball(ci, 17, -41, 9, fur)
	_dot(ci, 17, -41, 4, pale)
	_poly(ci, [-26, -44, -17, -39, -20, -34], Color("3a4468"), 0.0)   # a bite out of this ear
	_ball(ci, 0, -25, 21, fur)
	_poly(ci, _oval(4, -18, 11, 8), pale, 0.0)
	_dot(ci, 5, -22, 3.6, INK)
	_line(ci, 5, -19, 5, -15, INK, 1.8)
	_line(ci, -1, -14, 11, -14, INK, 1.8)
	_ball(ci, 11, -31, 5.5, Color("4aa8ff"))
	_dot(ci, 9.5, -31, 1.1, INK)
	_dot(ci, 12.5, -31, 1.1, INK)
	_line(ci, -11, -35, -4, -28, INK, 2.4)
	_line(ci, -4, -35, -11, -28, INK, 2.4)
	_line(ci, -14, -17, -7, -22, Color("6a4424"), 1.8)
	_poly(ci, [-2, -5, -14, -11, -14, 2], Color("ff7ab8"), 1.8)
	_poly(ci, [2, -5, 14, -11, 14, 2], Color("ff7ab8"), 1.8)
	_ball(ci, 0, -5, 4, Color("ff7ab8"))


# Needle to the right, `fill` the medicine inside. About 110 long.
static func syringe(ci: Variant, fill: Color) -> void:
	_line(ci, 40, 0, 74, 0, INK, 5.0)
	_line(ci, 40, 0, 73, 0, Color("e8eef4"), 2.4)
	_line(ci, -42, 0, -20, 0, INK, 8.0)
	_line(ci, -42, 0, -20, 0, Color("dfe6ee"), 4.0)
	_poly(ci, [-46, -11, -40, -11, -40, 11, -46, 11], Color("dfe6ee"), 2.2)
	_poly(ci, [-22, -11, 34, -11, 34, 11, -22, 11], Color("f2fbff"), 2.6)
	_poly(ci, [-6, -8, 31, -8, 31, 8, -6, 8], fill, 0.0)
	_poly(ci, [-10, -9, -5, -9, -5, 9, -10, 9], Color("4a5468"), 0.0)
	_poly(ci, [33, -6, 42, -4, 42, 4, 33, 6], Color("4a5468"), 2.0)
	_poly(ci, [-26, -14, -20, -14, -20, 14, -26, 14], Color("dfe6ee"), 2.0)
	for k in 4:
		_line(ci, 2 + k * 7, -10, 2 + k * 7, -4, INK, 1.4)
	_line(ci, -4, -6, 28, -6, Color(1, 1, 1, 0.75), 2.2)
	_dot(ci, 78, 2, 2.8, fill)


# A bottle of the good stuff, held by the middle, spout to the left.
static func medicine(ci: Variant, t: float) -> void:
	const X := -26
	_dot(ci, 26 + X, 0, 34.0 + sin(t * 8.0) * 3.0, Color(0.5, 1.0, 0.75, 0.25))
	_poly(ci, [-12 + X, -8, 6 + X, -8, 12 + X, -17, 52 + X, -17, 52 + X, 17, 12 + X, 17, 6 + X, 8, -12 + X, 8], Color("7ae0b8"), 2.6)
	_poly(ci, [20 + X, -17, 44 + X, -17, 44 + X, 17, 20 + X, 17], Color("fffaf0"), 2.0)
	_poly(ci, heart(32 + X, 0, 9.0), Color("ff5a7a"), 0.0)
	_line(ci, 12 + X, -12, 18 + X, -12, Color.WHITE, 3.0)


static func heart(x: float, y: float, r: float) -> Array:
	var out := []
	for k in 20:
		var a := k * TAU / 20.0
		out.append(x + pow(sin(a), 3.0) * r)
		out.append(y - (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 16.0 * r)
	return out


# Flat out along the ground, hooves at y = 0, with a rainbow pouring off her tail.
static func unicorn(ci: Variant, age: float, speed: float, t: float) -> void:
	var hop := -absf(sin(age * 0.28)) * 12.0
	var white := Color("fdf8ff")
	var shade := Color("d8cdf0")
	var trail := minf(age * speed, 460.0) + 30.0
	for i in 6:
		var band := PackedVector2Array()
		for k in 15:
			var u := k / 14.0
			band.append(Vector2(-34.0 - u * trail, -106.0 + i * 11.0 + hop * (1.0 - u) + sin(u * 9.0 - t * 14.0) * 11.0 * u))
		ci.draw_polyline(band, Color(RAINBOW[i], 0.92), 12.0, UI.AA)
	for k in 9:
		var sx := -60.0 - fposmod(k * 53.0 + t * 90.0, trail)
		star(ci, sx, -78.0 + sin(k * 2.4 + t * 6.0) * 52.0, 7.0 + (k % 3) * 2.5, Color("fffbd0"))
	# Legs: front pair and back pair stretch and gather in turn.
	for k in 4:
		var s := sin(age * 0.56 + (0.0 if k < 2 else 2.4) + (k % 2) * 0.6)
		var x: float = [-40.0, -28.0, 30.0, 42.0][k]
		var knee := Vector2(x + s * 20.0, -30.0 + hop * 0.6)
		var foot := Vector2(x + s * 42.0, minf(-5.0, -5.0 - cos(age * 0.56 + k) * 13.0))
		var col := shade if k % 2 == 0 else white
		for pass_w in [[17.0, INK], [11.5, col]]:
			ci.draw_polyline(PackedVector2Array([Vector2(x, -58 + hop), knee, foot]), pass_w[1], pass_w[0], UI.AA)
		_ball(ci, foot.x, foot.y, 7.5, Color("ffc83a"))
	# Tail, body, neck and head.
	var hair := [Color("ff7ab8"), Color("a86af0"), Color("5ab8ff")]
	for k in 3:
		var w := sin(t * 12.0 + k) * 8.0
		var tail := PackedVector2Array([Vector2(-48, -86 + hop), Vector2(-72, -98 + k * 8 + hop), Vector2(-100, -78 + k * 12 + w + hop)])
		ci.draw_polyline(tail, INK, 15.0, UI.AA)
		ci.draw_polyline(tail, hair[k], 10.0, UI.AA)
	_poly(ci, _oval(0, -76 + hop, 56, 29), white, 3.0)
	_poly(ci, _oval(-6, -62 + hop, 38, 12), shade, 0.0)
	_poly(ci, [22, -90 + hop, 46, -146 + hop, 74, -140 + hop, 62, -104 + hop, 50, -66 + hop], white, 3.0)
	_poly(ci, [26, -84 + hop, 48, -134 + hop, 66, -132 + hop, 56, -100 + hop, 46, -70 + hop], white, 0.0)
	_poly(ci, [46, -152 + hop, 72, -160 + hop, 92, -146 + hop, 110, -126 + hop, 104, -112 + hop, 90, -114 + hop, 62, -126 + hop], white, 3.0)
	_poly(ci, [50, -152 + hop, 50, -172 + hop, 62, -156 + hop], white, 2.4)
	_poly(ci, [70, -160 + hop, 104, -204 + hop, 84, -152 + hop], Color("ffd23f"), 2.5)
	for k in 3:
		_line(ci, 75 + k * 7, -165 - k * 10 + hop, 84 + k * 5, -160 - k * 11 + hop, Color("c98a1a"), 2.0)
	_dot(ci, 78, -142 + hop, 5.4, INK)
	_dot(ci, 80, -144 + hop, 1.9, Color.WHITE)
	_line(ci, 70, -153 + hop, 82, -149 + hop, INK, 3.0)   # she means it
	_dot(ci, 103, -124 + hop, 2.0, INK)
	_line(ci, 92, -116 + hop, 103, -117 + hop, INK, 2.0)
	_dot(ci, 84, -130 + hop, 5.0, Color(1.0, 0.5, 0.7, 0.55))
	for k in 7:
		var u := k / 6.0
		_ball(ci, lerpf(62, 14, u) + sin(t * 11.0 + k) * 3.0 - 6.0, lerpf(-164, -98, u) + hop, 11.5, hair[k % 3])


static func star(ci: Variant, x: float, y: float, r: float, col: Color) -> void:
	var out := []
	for k in 8:
		var a := k * TAU / 8.0
		var q := r if k % 2 == 0 else r * 0.32
		out.append(x + cos(a) * q)
		out.append(y + sin(a) * q)
	_poly(ci, out, col, 0.0)


# The badge on the nurse's pocket: a bottle of poison, firmly crossed out.
static func no_poison(ci: Variant, x: float, y: float) -> void:
	_ball(ci, x, y, 11.5, Color("fffaf0"))
	_poly(ci, [x - 2, y - 7, x + 2, y - 7, x + 2, y - 3, x + 5, y + 1, x + 5, y + 7, x - 5, y + 7, x - 5, y + 1, x - 2, y - 3], Color("7a4ac0"), 0.0)
	ci.draw_arc(Vector2(x, y), 9.5, 0.0, TAU, 20, Color("e8324a"), 2.6, UI.AA)
	_line(ci, x - 6, y - 6, x + 6, y + 6, Color("e8324a"), 2.6)
