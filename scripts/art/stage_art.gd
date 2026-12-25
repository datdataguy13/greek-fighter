class_name StageArt
extends RefCounted

# The arenas, drawn in code as layered parallax scenes. Everything is in
# 1280x720 screen space; _x() turns a world x into a screen x for a layer
# (par 0 = fixed sky, 1 = moves with the fighters). To add a stage, add an
# entry to LIST and a matching _<id>() function.

const FLOOR := 620.0  # where fighters' feet stand
const GROUND_TOP := 584.0
const INK := Color("17121c")

const LIST := [
	{"id": "olympus", "name": "Mount Olympus", "sub": "Home of the gods"},
	{"id": "troy", "name": "Walls of Troy", "sub": "The Iliad"},
	{"id": "styx", "name": "River Styx", "sub": "The Underworld"},
	{"id": "labyrinth", "name": "The Labyrinth", "sub": "Crete"},
	{"id": "argo", "name": "Deck of the Argo", "sub": "The Argonautica"},
	{"id": "acropolis", "name": "The Acropolis", "sub": "Athens"},
	{"id": "delphi", "name": "Oracle of Delphi", "sub": "Mount Parnassus"},
	{"id": "cyclops", "name": "Cyclops' Cave", "sub": "The Odyssey"},
	{"id": "olympia", "name": "Olympia Stadium", "sub": "The first Games"},
	{"id": "forge", "name": "Forge of Hephaestus", "sub": "Under Mount Etna"},
	{"id": "hesperides", "name": "Garden of the Hesperides", "sub": "The edge of the world"},
	{"id": "stables", "name": "The Augean Stables", "sub": "Elis. Hold your nose."},
]

# Arenas that belong to one labour: drawn like the rest, but not offered for
# ordinary fights. "song" is whose music plays there (Songs.ALL).
const LABOUR_ONLY := [
	{"id": "erytheia", "name": "Isle of Erytheia", "sub": "Where the sun goes down", "song": "cyclops"},
	{"id": "thrace", "name": "Stables of Diomedes", "sub": "Barbarous Thrace", "song": "troy"},
]

static var _ci: Variant   # a CanvasItem, or a Pen batching for one
static var _cam := 0.0
static var _t := 0.0
static var _xf := Transform2D.IDENTITY


static func all() -> Array:
	return LIST + LABOUR_ONLY


# The music for an arena: its own, unless it borrows another's.
static func song(id: String) -> String:
	for s: Dictionary in LABOUR_ONLY:
		if s["id"] == id:
			return s["song"]
	return id


static func draw(target: Variant, id: String, cam_x: float, time: float, xf: Transform2D = Transform2D.IDENTITY) -> void:
	var ci: Variant = Pen.begin(target)
	_ci = ci
	_cam = cam_x
	_t = time
	_xf = xf
	ci.draw_set_transform_matrix(xf)
	match id:
		"olympus":
			_olympus()
		"troy":
			_troy()
		"styx":
			_styx()
		"labyrinth":
			_labyrinth()
		"argo":
			_argo()
		"acropolis":
			_acropolis()
		"delphi":
			_delphi()
		"cyclops":
			_cyclops()
		"olympia":
			_olympia()
		"forge":
			_forge()
		"hesperides":
			_hesperides()
		"erytheia":
			_erytheia()
		"thrace":
			_thrace()
		"stables":
			_stables()
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Pen.end(ci)


# --- helpers ---------------------------------------------------------------

static func _x(wx: float, par: float) -> float:
	return wx - _cam * par


static func _h(i: float) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)


static func _grad(r: Rect2, top: Color, bot: Color) -> void:
	_ci.draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))


static func _rect(x: float, y: float, w: float, h: float, col: Color, ink := 0.0) -> void:
	_ci.draw_rect(Rect2(x, y, w, h), col)
	if ink > 0.0:
		_ci.draw_rect(Rect2(x, y, w, h), INK, false, ink)


static func _poly(flat: Array, col: Color, ox := 0.0, oy := 0.0, ink := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		pts.append(Vector2(flat[i] + ox, flat[i + 1] + oy))
	_ci.draw_colored_polygon(pts, col)
	if ink > 0.0:
		pts.append(pts[0])
		_ci.draw_polyline(pts, INK, ink, UI.AA)


static func _circle(x: float, y: float, r: float, col: Color) -> void:
	_ci.draw_circle(Vector2(x, y), r, col, true, -1.0, UI.AA)


static func _line(x0: float, y0: float, x1: float, y1: float, col: Color, w: float) -> void:
	_ci.draw_line(Vector2(x0, y0), Vector2(x1, y1), col, w, UI.AA)


static func _cloud(x: float, y: float, s: float, col: Color) -> void:
	for c in [[0, 0, 34], [38, -12, 42], [84, -2, 36], [122, 6, 26], [-34, 8, 24], [44, 14, 40]]:
		_circle(x + c[0] * s, y + c[1] * s, c[2] * s, col)


static func _stars(n: int, max_y: float, col: Color) -> void:
	for i in n:
		var tw := 0.6 + 0.4 * sin(_t * 2.0 + i * 1.7)
		_circle(_h(i + 1.0) * 1280.0, _h(i + 50.0) * max_y, 1.0 + _h(i + 99.0) * 1.6, Color(col, col.a * tw))


# A rolling ridge line across the screen for hills and far mountains.
static func _ridge(par: float, base_y: float, amp: float, freq: float, col: Color, seed := 0.0) -> void:
	var pts := PackedVector2Array([Vector2(-10, 720)])
	var x := -10.0
	while x <= 1300.0:
		var wx := x + _cam * par + seed * 311.0
		var y := base_y - amp * (0.6 * sin(wx * freq) + 0.4 * sin(wx * freq * 2.3 + 1.7))
		pts.append(Vector2(x, y))
		x += 26.0
	pts.append(Vector2(1300, 720))
	_ci.draw_colored_polygon(pts, col)


static func _column(x: float, top: float, bot: float, w: float, col: Color, ink := 3.0) -> void:
	var shade := col.darkened(0.16)
	_rect(x - w * 0.5, top, w, bot - top, col)
	_rect(x + w * 0.12, top, w * 0.38, bot - top, shade)
	for k in [-0.3, -0.1, 0.1, 0.3]:
		_line(x + w * k, top + 6, x + w * k, bot - 6, col.darkened(0.28), 1.5)
	if ink > 0.0:
		_ci.draw_rect(Rect2(x - w * 0.5, top, w, bot - top), INK, false, ink)
	_rect(x - w * 0.72, top - w * 0.3, w * 1.44, w * 0.3, col, ink)
	_rect(x - w * 0.6, top - w * 0.12, w * 1.2, w * 0.18, shade, ink)
	_rect(x - w * 0.68, bot - w * 0.2, w * 1.36, w * 0.24, col, ink)


static func _flame(x: float, y: float, s: float, seed: float, core := Color("ffe27a"), outer := Color("f2762e")) -> void:
	var f1 := sin(_t * 11.0 + seed) * 6.0 * s
	var f2 := sin(_t * 17.0 + seed * 2.0) * 4.0 * s
	_circle(x, y - 20.0 * s, 70.0 * s, Color(outer, 0.13))
	_poly([-22 * s, 0, -26 * s, -26 * s, -8 * s + f2, -44 * s, f1, -84 * s, 12 * s + f2, -46 * s, 26 * s, -24 * s, 20 * s, 0], outer, x, y)
	_poly([-11 * s, 0, -12 * s, -18 * s, f2, -52 * s, 12 * s, -16 * s, 10 * s, 0], core, x, y)


static func _brazier(x: float, y: float, seed: float, core := Color("ffe27a"), outer := Color("f2762e")) -> void:
	_flame(x, y - 96, 1.0, seed, core, outer)
	_poly([-34, -100, 34, -100, 22, -78, -22, -78], Color("6a5a48"), x, y, 3.0)
	_rect(x - 5, y - 78, 10, 70, Color("5a4a3a"), 3.0)
	_poly([-26, 0, -8, -12, 8, -12, 26, 0], Color("5a4a3a"), x, y, 3.0)


static func _floor(top: Color, bot: Color, line: Color, tile := 150.0) -> void:
	_grad(Rect2(0, GROUND_TOP, 1280, 720 - GROUND_TOP), top, bot)
	var first := floorf(_cam / tile) * tile
	var wx := first - tile * 4.0
	while wx < _cam + 1280.0 + tile * 4.0:
		var sx := wx - _cam
		_line(sx, GROUND_TOP, 640.0 + (sx - 640.0) * 1.45, 720.0, line, 2.0)
		wx += tile
	for y in [GROUND_TOP + 22.0, GROUND_TOP + 62.0]:
		_line(0, y, 1280, y, line, 2.0)
	_line(0, GROUND_TOP, 1280, GROUND_TOP, INK, 4.0)


static func _temple(cx: float, base: float, cols: int, gap: float, height: float, col: Color, par: float) -> void:
	var x0 := _x(cx, par) - (cols - 1) * gap * 0.5
	var half := (cols - 1) * gap * 0.5 + gap * 0.6
	var c := _x(cx, par)
	for k in 3:
		_rect(c - half - 30 + k * 12, base - 14.0 * (k + 1), (half + 30 - k * 12) * 2.0, 14, col.darkened(0.06 * k), 3.0)
	var top := base - 42.0 - height
	# The roof's beam ends at top + 18; columns and the shadowed inside start
	# right there, so nothing shows between the roof and the capitals.
	var w := gap * 0.34
	_rect(c - half + 10, top + 18, (half - 10) * 2.0, height - 18, col.darkened(0.45))
	for i in cols:
		_column(x0 + i * gap, top + 18 + w * 0.3, base - 42, w, col)
	_rect(c - half, top - 16, half * 2.0, 34, col, 3.0)
	for i in range(int(-half / 30.0) + 1, int(half / 30.0)):
		_line(c + i * 30.0, top - 10, c + i * 30.0, top + 12, col.darkened(0.3), 3.0)
	_poly([-half - 12, -16, 0, -16 - half * 0.42, half + 12, -16], col.lightened(0.05), c, top, 3.0)
	_circle(c, top - 16 - half * 0.16, half * 0.09, Color("f5c542"))


# --- stages ----------------------------------------------------------------

static func _olympus() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("21409a"), Color("f9cf96"))
	var sx := _x(760, 0.05)
	_circle(sx, 260, 190, Color(1, 0.93, 0.7, 0.18))
	_circle(sx, 260, 130, Color(1, 0.93, 0.7, 0.28))
	_circle(sx, 260, 86, Color("fff1c4"))
	for i in 6:
		_cloud(fposmod(i * 300.0 + _t * 7.0 - _cam * 0.1, 1700.0) - 200.0, 150.0 + _h(i + 3.0) * 150.0, 1.1, Color(1, 1, 1, 0.5))
	for p in [[200, 250, 260], [760, 190, 330], [1350, 270, 240]]:
		var px := _x(p[0], 0.2)
		_poly([-p[2], 520, 0, p[1], p[2], 520], Color("6a78c2"), px)
		_poly([-p[2] * 0.2, p[1] + (520 - p[1]) * 0.2, 0, p[1], p[2] * 0.2, p[1] + (520 - p[1]) * 0.2, p[2] * 0.06, p[1] + 44, -p[2] * 0.08, p[1] + 58],
			Color("eef2ff"), px)
	for i in 9:
		_cloud(_x(i * 230.0 - 80.0, 0.3), 500.0 + _h(i + 9.0) * 26.0, 1.5, Color("fdf6ea"))
	_rect(0, 520, 1280, 80, Color("fdf6ea"))
	_temple(1000, 590, 6, 86, 250, Color("f3ead6"), 0.5)
	for i in 5:
		_cloud(_x(i * 420.0 + 100.0, 0.7), 566.0, 1.2, Color(1, 1, 1, 0.85))
	_floor(Color("f1e8d4"), Color("b5a688"), Color("9a8a6c"))
	_rect(0, GROUND_TOP, 1280, 7, Color("e2b93b"))
	for wx in [140.0, 1760.0]:
		_column(_x(wx, 1.0), 40, GROUND_TOP + 4, 96, Color("f7efdc"), 4.0)
	for wx in [560.0, 1340.0]:
		_brazier(_x(wx, 1.0), GROUND_TOP + 6, wx)


static func _troy() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("160f2a"), Color("b8432a"))
	_stars(60, 300, Color(1, 0.95, 0.85, 0.9))
	_circle(_x(300, 0.04), 130, 54, Color("f6e7c8"))
	_circle(_x(322, 0.04), 118, 50, Color("2a1634"))
	# Burning city behind the wall.
	for i in 9:
		var fx := _x(i * 190.0 + 40.0, 0.25)
		_flame(fx, 390, 1.9 + _h(i + 1.0) * 0.9, i * 3.1)
		_circle(fx + sin(_t * 0.6 + i) * 30.0, 250 - fposmod(_t * 18.0 + i * 37.0, 160.0), 44, Color(0.1, 0.07, 0.12, 0.22))
	# The wall.
	var wall := Color("7a5a48")
	_rect(0, 330, 1280, 270, wall)
	# Sentries pacing the walkway, half hidden by the battlements.
	for i in 3:
		var u := fposmod(_t * 0.05 + i * 0.37, 1.0)
		var back := u > 0.5
		var wx := 200.0 + (1.0 - u * 2.0 if not back else u * 2.0 - 1.0) * 700.0 + i * 260.0
		var sx := _x(wx, 0.35)
		var step := absf(sin(_t * 5.0 + i)) * 3.0
		var sil := Color("2a1a1e")
		_rect(sx - 11, 282 - step, 22, 52, sil)
		_circle(sx, 272 - step, 10, sil)
		_poly([-12, 0, 0, -14, 12, 0], Color("8a2a22"), sx, 266 - step)
		_line(sx + (9 if back else -9), 340, sx + (9 if back else -9), 238 - step, sil, 3.0)
		_poly([-4, 0, 0, -12, 4, 0], Color("c9ccd6"), sx + (9 if back else -9), 238 - step)
	var bx := -fposmod(_cam * 0.35, 96.0)
	while bx < 1290.0:
		_rect(bx, 300, 56, 34, wall, 3.0)
		bx += 96.0
	_line(0, 332, 1280, 332, INK, 3.0)
	for row in 7:
		var y := 360.0 + row * 34.0
		_line(0, y, 1280, y, wall.darkened(0.25), 2.0)
		var ox := -fposmod(_cam * 0.35 + (48.0 if row % 2 == 0 else 0.0), 96.0)
		while ox < 1290.0:
			_line(ox, y, ox, y + 34, wall.darkened(0.25), 2.0)
			ox += 96.0
	for wx in [260.0, 1180.0]:
		var tx := _x(wx, 0.35)
		_rect(tx - 80, 220, 160, 380, wall.lightened(0.06), 4.0)
		for k in 3:
			_rect(tx - 80 + k * 60, 190, 40, 32, wall.lightened(0.06), 3.0)
		_poly([-22, 0, -22, -60, 0, -84, 22, -60, 22, 0], Color("1c1016"), tx, 420, 3.0)
		# A banner snapping in the wind.
		_line(tx, 192, tx, 100, INK, 5.0)
		var flag := PackedVector2Array()
		for k in 7:
			flag.append(Vector2(tx + k * 14.0, 104 + sin(_t * 6.0 - k * 0.8 + wx) * k * 1.6))
		for k in range(6, -1, -1):
			flag.append(Vector2(tx + k * 14.0, 142 + sin(_t * 6.0 - k * 0.8 + wx) * k * 1.6 - k * 2.0))
		_ci.draw_colored_polygon(flag, Color("a8201e"))
		flag.append(flag[0])
		_ci.draw_polyline(flag, INK, 3.0, UI.AA)
		_circle(tx + 40, 122 + sin(_t * 6.0 - 2.3 + wx) * 4.0, 7, Color("c9973a"))
	# The gate.
	var gx := _x(760, 0.35)
	_poly([-110, 0, -110, -190, -60, -250, 60, -250, 110, -190, 110, 0], Color("2a1a18"), gx, 600, 4.0)
	for k in [-55.0, 0.0, 55.0]:
		_line(gx + k, 600, gx + k, 372, Color("5a3a24"), 6.0)
	# The horse.
	var hx := _x(1240, 0.6)
	var wood := Color("9a6a3c")
	for k in [-90.0, -40.0, 50.0, 100.0]:
		_rect(hx + k - 10, 430, 20, 130, wood.darkened(0.15), 3.0)
	_poly([-130, 440, -120, 330, 110, 330, 130, 440], wood, hx, 0, 4.0)
	_poly([70, 340, 110, 210, 150, 196, 200, 250, 176, 268, 150, 250, 140, 340], wood, hx, 0, 4.0)
	_poly([112, 210, 100, 176, 128, 198], wood.darkened(0.2), hx, 0, 3.0)
	_poly([-124, 340, -170, 420, -150, 430, -110, 370], Color("5a3a24"), hx, 0, 3.0)
	_circle(hx + 160, 224, 5, INK)
	for k in [-70.0, -20.0, 30.0, 80.0]:
		_line(hx + k, 334, hx + k, 436, wood.darkened(0.3), 2.5)
	_rect(hx - 150, 556, 300, 16, wood.darkened(0.3), 3.0)
	for k in [-110.0, 110.0]:
		_circle(hx + k, 580, 26, INK)
		_circle(hx + k, 580, 21, wood.darkened(0.1))
		_circle(hx + k, 580, 6, INK)
	_floor(Color("b08a5a"), Color("5c4026"), Color("7c5c3a"), 190.0)
	for wx in [420.0, 980.0, 1560.0]:
		var px := _x(wx, 1.0)
		_line(px, GROUND_TOP + 14, px + 26, GROUND_TOP - 96, Color("6a4a2a"), 5.0)
		_poly([18, -92, 30, -128, 38, -94], Color("c9ccd6"), px, GROUND_TOP, 2.5)
	_circle(_x(700, 1.0), GROUND_TOP + 8, 30, INK)
	_circle(_x(700, 1.0), GROUND_TOP + 8, 26, Color("a8201e"))
	_circle(_x(700, 1.0), GROUND_TOP + 8, 9, Color("c9973a"))


static func _styx() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("07090f"), Color("0f3a3c"))
	_ridge(0.2, 430, 60, 0.006, Color("0c1c22"), 1.0)
	# The river.
	_grad(Rect2(0, 440, 1280, 160), Color("1c7a6c"), Color("0c3a3e"))
	for row in 6:
		var y := 456.0 + row * 24.0
		var pts := PackedVector2Array()
		var x := -20.0
		while x <= 1300.0:
			pts.append(Vector2(x, y + sin((x + _cam * 0.4) * 0.03 + _t * 1.6 + row * 1.3) * 4.0))
			x += 40.0
		_ci.draw_polyline(pts, Color(0.6, 1.0, 0.85, 0.28), 3.0, UI.AA)
	# Charon's boat.
	var bx := fposmod(_t * 14.0, 2300.0) - 200.0 - _cam * 0.4
	var by := 478.0 + sin(_t * 1.4) * 4.0
	_poly([-110, 0, -90, 34, 90, 34, 124, -14, 70, 6, -70, 6], Color("1a1418"), bx, by, 3.0)
	_poly([-14, 8, -22, -70, 0, -96, 20, -70, 14, 8], Color("241c26"), bx - 20, by, 3.0)
	_circle(bx - 12, by - 72, 5, Color("9ff5d8"))
	_line(bx + 40, by + 30, bx + 6, by - 110, Color("3a2a22"), 4.0)
	_circle(bx + 84, by - 30, 26, Color(0.6, 1, 0.8, 0.16))
	_circle(bx + 84, by - 30, 8, Color("c8ffe6"))
	_line(bx + 84, by - 22, bx + 84, by + 4, Color("3a2a22"), 3.0)
	# Wandering souls.
	for i in 9:
		var sx := fposmod(_h(i + 2.0) * 1900.0 + _t * (8.0 + i) - _cam * 0.55, 1500.0) - 100.0
		var sy := 200.0 + _h(i + 7.0) * 230.0 + sin(_t * 1.3 + i) * 16.0
		_circle(sx, sy, 20, Color(0.7, 1, 0.9, 0.10))
		_circle(sx, sy, 11, Color(0.8, 1, 0.92, 0.5))
		_poly([-9, 4, 0, 40 + sin(_t * 3.0 + i) * 6.0, 9, 4], Color(0.8, 1, 0.92, 0.35), sx, sy)
		_circle(sx - 3, sy - 2, 2, Color("0c2a2a"))
		_circle(sx + 4, sy - 2, 2, Color("0c2a2a"))
	# Stalactites.
	for i in 14:
		var tx := _x(i * 170.0 + _h(i + 5.0) * 80.0, 0.8)
		var hgt := 90.0 + _h(i + 11.0) * 170.0
		_poly([-34, -4, 0, hgt, 34, -4], Color("161a22"), tx, 0, 3.0)
	_floor(Color("2a3038"), Color("0e1014"), Color("3c4852"), 170.0)
	for wx in [300.0, 860.0, 1500.0]:
		var px := _x(wx, 1.0)
		_circle(px, GROUND_TOP + 4, 15, INK)
		_circle(px, GROUND_TOP + 4, 12, Color("d8d4c4"))
		_circle(px - 4, GROUND_TOP + 2, 3, INK)
		_circle(px + 5, GROUND_TOP + 2, 3, INK)
		_line(px + 22, GROUND_TOP + 12, px + 60, GROUND_TOP + 4, Color("d8d4c4"), 5.0)
	for wx in [520.0, 1380.0]:
		_brazier(_x(wx, 1.0), GROUND_TOP + 6, wx, Color("d6fff0"), Color("2fd0a0"))


static func _labyrinth() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("1c1612"), Color("4a3a2a"))
	var stone := Color("8a7458")
	# Back wall with dark archways.
	_rect(0, 90, 1280, 510, stone.darkened(0.3))
	for row in 9:
		var y := 90.0 + row * 58.0
		_line(0, y, 1280, y, stone.darkened(0.5), 3.0)
		var ox := -fposmod(_cam * 0.6 + (70.0 if row % 2 == 0 else 0.0), 140.0)
		while ox < 1290.0:
			_line(ox, y, ox, y + 58, stone.darkened(0.5), 3.0)
			ox += 140.0
	var k := 0
	for wx in [200.0, 700.0, 1200.0, 1700.0]:
		var ax := _x(wx, 0.6)
		_poly([-120, 0, -120, -250, -80, -330, 0, -366, 80, -330, 120, -250, 120, 0], Color("0c0a0a"), ax, 600, 5.0)
		if k == 0:
			var ph := fposmod(_t, 14.0)
			if ph < 4.0:
				var u := ph / 4.0
				var mx := ax + lerpf(-80.0, 80.0, u)
				var a := minf(1.0, minf(u, 1.0 - u) * 6.0)
				var sil := Color(0.2, 0.15, 0.13, a)
				var stride := sin(u * 28.0) * 10.0
				_poly([-34, 0, -30, -150, -44, -200, 44, -200, 30, -150, 34, 0, 14, 0, 0, -110, -14, 0], sil, mx, 600)
				_line(mx - 16 + stride, 600, mx - 12, 500, sil, 16.0)
				_line(mx + 16 - stride, 600, mx + 12, 500, sil, 16.0)
				_circle(mx + 6, 380, 30, sil)
				_poly([-26, -18, -52, -50, -36, -14], sil, mx + 6, 380)
				_poly([26, -18, 52, -50, 36, -14], sil, mx + 6, 380)
				_circle(mx + 18, 376, 4, Color(1, 0.3, 0.15, a))
		_poly([-150, 0, -150, -260, -100, -356, 0, -400, 100, -356, 150, -260, 150, 0, 120, 0, 120, -250, 80, -330, 0, -366, -80, -330, -120, -250, -120, 0],
			stone, ax, 600, 4.0)
		if k == 1:
			# Something is in there.
			var blink := 0.0 if fposmod(_t, 4.0) < 0.15 else 1.0
			_poly([-70, -250, -96, -310, -50, -282], Color("2a2220"), ax, 600)
			_poly([70, -250, 96, -310, 50, -282], Color("2a2220"), ax, 600)
			_circle(ax - 26, 372, 7 * blink, Color("ff4a2a"))
			_circle(ax + 26, 372, 7 * blink, Color("ff4a2a"))
			_circle(ax, 372, 60, Color(1, 0.3, 0.15, 0.06))
		k += 1
	for wx in [450.0, 950.0, 1450.0]:
		var tx := _x(wx, 0.6)
		_circle(tx, 300, 130, Color(1, 0.7, 0.3, 0.10))
		_flame(tx, 318, 0.7, wx)
		_poly([-8, 0, 8, 0, 5, 60, -5, 60], Color("4a3424"), tx, 318, 3.0)
	# Bull-horn frieze.
	_rect(0, 60, 1280, 36, stone, 4.0)
	var hx := -fposmod(_cam * 0.6, 180.0)
	while hx < 1300.0:
		_poly([-26, 0, -34, -30, -18, -12, 0, -8, 18, -12, 34, -30, 26, 0], Color("d8c8a0"), hx + 90, 92, 2.5)
		hx += 180.0
	_floor(Color("9a8468"), Color("3c3024"), Color("5e4e3a"), 130.0)
	# Ariadne's thread.
	var thread := PackedVector2Array()
	var x := -20.0
	while x <= 1300.0:
		thread.append(Vector2(x, 676.0 + sin((x + _cam) * 0.012) * 16.0 + sin((x + _cam) * 0.05) * 3.0))
		x += 30.0
	_ci.draw_polyline(thread, Color("c8201e"), 3.5, UI.AA)
	for wx in [120.0, 1780.0]:
		_column(_x(wx, 1.0), 110, GROUND_TOP + 4, 90, stone.lightened(0.1), 4.0)


static func _argo() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("2f7fd6"), Color("bfe6f5"))
	_circle(_x(980, 0.03), 120, 60, Color("fff6cf"))
	for i in 6:
		_cloud(fposmod(i * 330.0 + _t * 10.0 - _cam * 0.08, 1800.0) - 220.0, 100.0 + _h(i + 4.0) * 170.0, 1.2, Color(1, 1, 1, 0.9))
	_ridge(0.12, 420, 26, 0.004, Color("6fa0c8"), 2.0)
	# Sea.
	_grad(Rect2(0, 410, 1280, 200), Color("1f6fb0"), Color("0f3f78"))
	for row in 7:
		var y := 424.0 + row * 24.0
		var pts := PackedVector2Array()
		var x := -20.0
		while x <= 1300.0:
			pts.append(Vector2(x, y + sin((x + _cam * (0.2 + row * 0.08)) * 0.025 + _t * (1.2 + row * 0.2) + row) * (3.0 + row)))
			x += 36.0
		_ci.draw_polyline(pts, Color(1, 1, 1, 0.35), 3.0, UI.AA)
	for i in 3:
		var gx := fposmod(i * 500.0 + _t * 40.0, 1700.0) - 200.0
		var gy := 190.0 + i * 46.0 + sin(_t * 2.0 + i) * 10.0
		var flap := sin(_t * 9.0 + i) * 8.0
		_ci.draw_polyline(PackedVector2Array([Vector2(gx - 16, gy - flap), Vector2(gx, gy), Vector2(gx + 16, gy - flap)]), INK, 3.0, UI.AA)
	var bob := sin(_t * 1.1) * 5.0
	var wood := Color("a8743e")
	# Mast, sail and rigging.
	var mx := _x(950, 0.92)
	_line(mx, 20 + bob, mx - 420, GROUND_TOP - 30 + bob, Color("4a3424"), 3.0)
	_line(mx, 20 + bob, mx + 420, GROUND_TOP - 30 + bob, Color("4a3424"), 3.0)
	var billow := sin(_t * 1.7) * 10.0
	_poly([-250, 70, 250, 70, 236 + billow, 250, 250, 420, -250, 420, -236 + billow, 250], Color("f4ead0"), mx, bob, 4.0)
	_poly([-240 + billow * 0.5, 180, 240 + billow * 0.5, 180, 238 + billow, 240, -238 + billow, 240], Color("2f5fb8"), mx, bob)
	_circle(mx + billow, 330 + bob, 46, Color("e2b93b"))
	_circle(mx + billow, 330 + bob, 30, Color("f4ead0"))
	_rect(mx - 270, 58 + bob, 540, 14, wood.darkened(0.2), 3.0)
	_rect(mx - 13, 10 + bob, 26, GROUND_TOP - 10, wood.darkened(0.1), 4.0)
	# Rail with the crew's shields.
	_rect(0, GROUND_TOP - 62 + bob, 1280, 16, wood, 3.0)
	var rx := -fposmod(_cam, 120.0)
	var n := int(floorf(_cam / 120.0))
	while rx < 1300.0:
		_rect(rx + 52, GROUND_TOP - 48 + bob, 14, 52, wood.darkened(0.15), 3.0)
		var hue: Color = [Color("a8201e"), Color("2f5fb8"), Color("e2b93b"), Color("2f7a4f")][posmod(n, 4)]
		_circle(rx, GROUND_TOP - 30 + bob, 31, INK)
		_circle(rx, GROUND_TOP - 30 + bob, 27, Color("c9973a"))
		_circle(rx, GROUND_TOP - 30 + bob, 20, hue)
		_circle(rx, GROUND_TOP - 30 + bob, 6, Color("c9973a"))
		rx += 120.0
		n += 1
	# Prow.
	var px := _x(1840, 1.0)
	_poly([-60, 20, -30, -150, 10, -260, 60, -290, 96, -250, 60, -236, 40, -150, 40, 20], wood.darkened(0.1), px, GROUND_TOP + bob, 4.0)
	_circle(px + 58, GROUND_TOP - 262 + bob, 7, Color.WHITE)
	_circle(px + 60, GROUND_TOP - 262 + bob, 3.5, INK)
	_floor(Color("c08a4c"), Color("6a4424"), Color("7e5630"), 90.0)


static func _acropolis() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("3f93e0"), Color("d8efff"))
	_circle(_x(260, 0.03), 110, 56, Color("fffbe0"))
	for i in 5:
		_cloud(fposmod(i * 380.0 + _t * 5.0 - _cam * 0.08, 1800.0) - 200.0, 110.0 + _h(i + 6.0) * 120.0, 1.3, Color(1, 1, 1, 0.92))
	_ridge(0.12, 500, 50, 0.004, Color("9db8cf"), 3.0)
	_ridge(0.22, 540, 36, 0.007, Color("8aa67c"), 4.0)
	# The city below.
	for i in 26:
		var hx := _x(i * 96.0 + _h(i + 1.0) * 40.0, 0.3)
		var hh := 26.0 + _h(i + 8.0) * 34.0
		_rect(hx, 566 - hh, 60, hh + 30, Color("f1e4c8"))
		_poly([-6, 0, 30, -18, 66, 0], Color("c8643a"), hx, 566 - hh)
	_temple(760, 590, 8, 78, 230, Color("f6efe0"), 0.5)
	for i in 5:
		var ang := _t * 0.45 + i * TAU / 5.0
		var dx := _x(760, 0.5) + cos(ang) * (260.0 + i * 18.0)
		var dy := 230.0 + sin(ang) * 50.0 + sin(_t * 1.7 + i) * 10.0
		var flap := sin(_t * 11.0 + i * 1.3) * 7.0
		var dir := -1.0 if sin(ang) > 0.0 else 1.0
		var wings := PackedVector2Array([Vector2(dx - 12, dy - flap), Vector2(dx, dy), Vector2(dx + 12, dy - flap)])
		_ci.draw_polyline(wings, INK, 7.0, UI.AA)
		_circle(dx, dy, 6.5, INK)
		_circle(dx, dy, 5, Color.WHITE)
		_ci.draw_polyline(wings, Color("f4f4f8"), 4.0, UI.AA)
		_circle(dx + 6 * dir, dy - 2, 3, Color.WHITE)
	# Athena's statue.
	var sx := _x(1500, 0.7)
	var bronze := Color("7a9a7a")
	_rect(sx - 70, 500, 140, 90, Color("e8dfca"), 4.0)
	_poly([-40, 500, -30, 330, -44, 300, -20, 250, 20, 250, 44, 300, 30, 330, 40, 500], bronze, sx, 0, 4.0)
	_circle(sx, 226, 30, INK)
	_circle(sx, 226, 26, bronze)
	_poly([-30, 222, -6, 176, 30, 190, 34, 222], bronze.darkened(0.15), sx, 0, 3.0)
	_poly([-10, 180, 4, 130, 34, 150, 26, 188], Color("b8c8a8"), sx, 0, 3.0)
	_line(sx + 66, 500, sx + 66, 130, bronze.darkened(0.2), 6.0)
	_poly([58, 132, 66, 92, 74, 132], bronze, sx, 0, 3.0)
	_line(sx + 30, 320, sx + 66, 300, bronze, 12.0)
	_circle(sx - 52, 400, 50, INK)
	_circle(sx - 52, 400, 46, bronze.lightened(0.1))
	_circle(sx - 52, 400, 14, bronze.darkened(0.2))
	# The owl, blinking now and then, perched on the spear arm.
	var owl := Vector2(sx + 44, 280)
	_poly([-14, 10, -16, -14, -10, -24, 10, -24, 16, -14, 14, 10], Color("8a6a4a"), owl.x, owl.y, 2.5)
	_poly([-14, -20, -12, -32, -4, -22], Color("8a6a4a"), owl.x, owl.y, 2.0)
	_poly([14, -20, 12, -32, 4, -22], Color("8a6a4a"), owl.x, owl.y, 2.0)
	var open := fposmod(_t + 1.3, 3.7) > 0.16
	for e in [-6.0, 6.0]:
		_circle(owl.x + e, owl.y - 12, 5.5, Color("ffe27a") if open else Color("6a4a32"))
		if open:
			_circle(owl.x + e, owl.y - 12, 2.5, INK)
	_poly([-3, -7, 0, -1, 3, -7], Color("e8a03a"), owl.x, owl.y)
	# Olive trees.
	for wx in [240.0, 1120.0, 1860.0]:
		var tx := _x(wx, 0.85)
		_poly([-12, 0, -8, -90, -30, -130, 0, -110, 26, -140, 10, -86, 14, 0], Color("6a5038"), tx, GROUND_TOP, 3.0)
		for c in [[-40, -150, 44], [16, -176, 50], [52, -136, 38], [-6, -128, 40]]:
			_circle(tx + c[0], GROUND_TOP + c[1], c[2] + 2, INK)
		for c in [[-40, -150, 44], [16, -176, 50], [52, -136, 38], [-6, -128, 40]]:
			_circle(tx + c[0], GROUND_TOP + c[1], c[2] - 1, Color("7a9a5a"))
		_circle(tx + 6, GROUND_TOP - 186, 26, Color("93b26e"))
	_floor(Color("f4ecda"), Color("b8aa8c"), Color("a0906e"))
	_rect(0, GROUND_TOP, 1280, 6, Color("3a6ad0"))


static func _delphi() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("2a1a4a"), Color("f08a4a"))
	_stars(40, 240, Color(1, 1, 1, 0.8))
	_circle(_x(900, 0.03), 380, 110, Color(1, 0.8, 0.5, 0.25))
	_circle(_x(900, 0.03), 380, 70, Color("ffd9a0"))
	_ridge(0.1, 470, 150, 0.0035, Color("5a3a6a"), 5.0)
	_ridge(0.2, 530, 100, 0.005, Color("3f2a52"), 6.0)
	_ridge(0.35, 580, 50, 0.008, Color("2a1e3a"), 7.0)
	# Cypresses.
	for i in 12:
		var cx := _x(i * 210.0 + _h(i + 3.0) * 90.0, 0.5)
		var ch := 150.0 + _h(i + 13.0) * 110.0
		_poly([-22, 0, -16, -ch * 0.6, 0, -ch, 16, -ch * 0.6, 22, 0], Color("1c2a26"), cx, 596)
	# The round temple: three columns still standing.
	var tx := _x(1150, 0.6)
	var marble := Color("e8d8c0")
	_poly([-230, 0, -210, -26, 210, -26, 230, 0], marble.darkened(0.1), tx, 596, 4.0)
	_poly([-200, -26, -186, -46, 186, -46, 200, -26], marble, tx, 596, 4.0)
	for k in [-130.0, -40.0, 60.0]:
		_column(tx + k, 250, 550, 44, marble)
	_poly([-176, 250, -176, 214, 100, 214, 112, 232, 96, 250], marble, tx, -14, 4.0)
	for k in [150.0, 200.0]:
		_rect(tx + k - 22, 500 - (k - 150.0) * 0.6, 44, 50 + (k - 150.0) * 0.6, marble.darkened(0.12), 3.0)
	# The oracle's tripod and its vapours.
	var ox := _x(640, 0.8)
	for i in 7:
		var u := fposmod(_t * 0.25 + i / 7.0, 1.0)
		_circle(ox + sin(u * 9.0 + i) * 30.0 * u, 470.0 - u * 300.0, 16.0 + u * 44.0, Color(0.85, 0.75, 1.0, 0.22 * (1.0 - u)))
	_poly([-46, 0, -34, -22, 34, -22, 46, 0], Color("c9973a"), ox, 470, 3.0)
	for k in [-34.0, 0.0, 34.0]:
		_line(ox + k * 0.8, 470, ox + k * 1.3, GROUND_TOP, Color("c9973a"), 6.0)
	_circle(ox, 462, 9, Color("d8b8ff"))
	for i in 14:
		var fx := fposmod(_h(i + 21.0) * 1500.0 + sin(_t * 0.7 + i) * 60.0 - _cam * 0.9, 1400.0) - 60.0
		var fy := 380.0 + _h(i + 31.0) * 190.0 + sin(_t * 1.3 + i * 2.0) * 14.0
		_circle(fx, fy, 3.0, Color(1, 0.95, 0.6, 0.5 + 0.5 * sin(_t * 3.0 + i)))
	_floor(Color("b89a86"), Color("4a3440"), Color("6c5258"), 160.0)
	for wx in [260.0, 1640.0]:
		_brazier(_x(wx, 1.0), GROUND_TOP + 6, wx, Color("f0e0ff"), Color("b86ae0"))


static func _cyclops() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("120c0a"), Color("4a2c1c"))
	# The cave mouth: night sea outside.
	var mx := _x(520, 0.3)
	_poly([-250, 600, -280, 380, -200, 220, -60, 150, 110, 170, 230, 280, 270, 440, 250, 600], Color("1a2f5c"), mx)
	_circle(mx + 60, 260, 40, Color("f6eed0"))
	_rect(mx - 270, 470, 540, 130, Color("143060"))
	for row in 3:
		_line(mx - 200, 490 + row * 26, mx + 200, 490 + row * 26, Color(1, 1, 1, 0.18), 3.0)
	_poly([-250, 600, -280, 380, -200, 220, -60, 150, 110, 170, 230, 280, 270, 440, 250, 600, 400, 600, 400, 60, -400, 60, -400, 600],
		Color("2a1a12"), mx)
	_rect(0, 0, 1280, 70, Color("2a1a12"))
	_rect(mx + 399, 60, 1400, 540, Color("2a1a12"))
	_rect(mx - 1800, 60, 1401, 540, Color("2a1a12"))
	# Polyphemus, minding his own business.
	var cx := _x(1420, 0.5)
	var hide := Color("3c2a22")
	_poly([-230, 600, -250, 420, -190, 300, -80, 250, 80, 250, 190, 300, 250, 420, 230, 600], hide, cx, 0, 5.0)
	_circle(cx, 220, 116, INK)
	_circle(cx, 220, 110, hide.lightened(0.06))
	var look := clampf((640.0 - cx) / 600.0, -1.0, 1.0)
	var blink := 0.12 if fposmod(_t, 5.0) < 0.18 else 1.0
	_ci.draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(1.0, blink), 0.0, Vector2(cx, 206)))
	_circle(0, 0, 52, INK)
	_circle(0, 0, 46, Color("fff2c0"))
	_circle(look * 18.0, 4, 24, Color("d8762a"))
	_circle(look * 20.0, 4, 11, INK)
	_ci.draw_set_transform_matrix(_xf)
	_circle(cx, 206, 120, Color(1, 0.8, 0.4, 0.05))
	_line(cx - 60, 150, cx + 60, 142, INK, 12.0)
	_poly([-50, 286, 0, 300, 50, 286, 30, 304, -30, 304], INK, cx, 0)
	for k in [-22.0, 22.0]:
		_poly([-8, 0, 0, -18, 8, 0], Color("f0e8d0"), cx + k, 304, 2.0)
	# The flock.
	for i in 5:
		var sx := _x(360.0 + i * 300.0 + sin(_t * 0.5 + i * 2.0) * 30.0, 0.8)
		var sy := 560.0 + _h(i + 2.0) * 16.0
		for lg in [-22.0, -8.0, 10.0, 24.0]:
			_line(sx + lg, sy + 10, sx + lg, sy + 38, INK, 6.0)
		for c in [[-26, 0, 22], [0, -10, 26], [26, 0, 22], [0, 10, 24], [-14, 8, 20], [14, 8, 20]]:
			_circle(sx + c[0], sy + c[1], c[2] + 3, INK)
		for c in [[-26, 0, 22], [0, -10, 26], [26, 0, 22], [0, 10, 24], [-14, 8, 20], [14, 8, 20]]:
			_circle(sx + c[0], sy + c[1], c[2], Color("f2ecdc"))
		var hd := 1.0 if i % 2 == 0 else -1.0
		_circle(sx + 44 * hd, sy - 6, 15, INK)
		_circle(sx + 44 * hd, sy - 6, 12, Color("3a2e2a"))
		_circle(sx + 48 * hd, sy - 9, 2.5, Color.WHITE)
	_floor(Color("6a4a32"), Color("241610"), Color("46301f"), 180.0)
	# Fire pit.
	var fx := _x(1040, 1.0)
	_circle(fx, GROUND_TOP - 30, 190, Color(1, 0.6, 0.2, 0.08))
	_flame(fx, GROUND_TOP + 8, 1.5, 3.0)
	for k in [-52.0, -26.0, 0.0, 26.0, 52.0]:
		_circle(fx + k, GROUND_TOP + 12, 17, INK)
		_circle(fx + k, GROUND_TOP + 12, 14, Color("5a5052"))
	for i in 10:
		var tx := _x(i * 230.0 + _h(i + 4.0) * 90.0, 1.0)
		_poly([-40, 0, 0, 60 + _h(i + 17.0) * 90.0, 40, 0], Color("1c120e"), tx, 0, 3.0)


static func _olympia() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("2f6fc8"), Color("d8eef6"))
	var sx := _x(300, 0.05)
	_circle(sx, 120, 120, Color(1, 0.96, 0.75, 0.25))
	_circle(sx, 120, 62, Color("fff6d0"))
	for i in 5:
		_cloud(fposmod(i * 340.0 + _t * 9.0 - _cam * 0.1, 1700.0) - 200.0, 90.0 + _h(i + 5.0) * 120.0, 0.9, Color(1, 1, 1, 0.7))
	_ridge(0.12, 400.0, 40.0, 0.004, Color("8aa870"), 2.0)
	_ridge(0.2, 440.0, 24.0, 0.007, Color("6a9058"), 5.0)
	# The temple of Zeus beyond the stadium.
	_temple(1180, 470, 6, 46, 120, Color("eadfc4"), 0.3)
	# The crowd on the embankment, cheering in waves.
	var top := 420.0
	_poly([-40, 560, -40, top + 20, 1320, top + 20, 1320, 560], Color("9a8a5a"))
	var shirts := [Color("e23b2e"), Color("3b7be2"), Color("f4efe0"), Color("e8b830"), Color("2f8a5a"), Color("8a4ab0")]
	for row in 3:
		var y0 := top + 44.0 + row * 34.0
		_rect(0, y0 + 10.0, 1280, 6, Color("b8a676"))
		for i in 36:
			var hx := fposmod(i * 58.0 + row * 29.0 - _cam * (0.45 + row * 0.05), 2088.0) - 60.0
			if hx > 1300.0:
				continue
			var bob := absf(sin(_t * 6.0 + i * 0.9 + row * 1.7)) * 7.0
			var shirt: Color = shirts[int(_h(i * 3.0 + row) * 6.0)]
			_rect(hx - 10, y0 - 8 - bob, 20, 20, shirt)
			_circle(hx, y0 - 16 - bob, 9, Color("c98a5e") if (i + row) % 3 else Color("e8b48a"))
			if (i + row) % 5 == 0:
				_line(hx + 8, y0 - 6 - bob, hx + 16, y0 - 30 - bob * 2.0, shirt.darkened(0.2), 5.0)
	_rect(0, 552, 1280, 34, Color("cdbd8c"))
	_line(0, 552, 1280, 552, INK, 3.0)
	# Pennants on poles along the wall.
	for i in 6:
		var px := _x(i * 340.0 + 60.0, 0.7)
		_line(px, 552, px, 380, Color("6a4a2a"), 5.0)
		var wave := sin(_t * 5.0 + i) * 8.0
		_poly([0, 0, 70, 12 + wave, 0, 34], shirts[i % 6], px, 384, 2.5)
	_floor(Color("e2c48e"), Color("b38c58"), Color("c9a46c"), 170.0)
	# The stone starting line (the balbis) and lane marks.
	var lx := _x(950, 1.0)
	_rect(lx - 300, GROUND_TOP + 30, 600, 12, Color("ece4d2"), 2.5)
	for k in 7:
		_line(lx - 300 + k * 100, GROUND_TOP + 30, lx - 300 + k * 100, GROUND_TOP + 42, INK, 2.5)
	# Victors' pillars with olive wreaths, and the flame.
	for wx in [140.0, 1760.0]:
		var cx := _x(wx, 1.0)
		_column(cx, 260, GROUND_TOP + 4, 80, Color("f2ead8"), 4.0)
		_ci.draw_arc(Vector2(cx, 214), 28, 0.0, TAU, 20, INK, 12.0, UI.AA)
		_ci.draw_arc(Vector2(cx, 214), 28, 0.0, TAU, 20, Color("6a9a3a"), 7.0, UI.AA)
		for k in 8:
			var a := k * TAU / 8.0
			_circle(cx + cos(a) * 28.0, 214 + sin(a) * 28.0, 6, Color("8aba4a"))
	for wx in [520.0, 1380.0]:
		_brazier(_x(wx, 1.0), GROUND_TOP + 6, wx)


static func _forge() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("120606"), Color("5a1a0a"))
	# Cavern walls with lava falling down them.
	for i in 7:
		var fx := _x(i * 320.0 + 80.0, 0.2)
		var w := 18.0 + _h(i + 7.0) * 16.0
		_rect(fx - w * 1.6, 0, w * 3.2, 520, Color(1, 0.35, 0.05, 0.10))
		_rect(fx - w * 0.5, 0, w, 520, Color("e2502a"))
		for k in 6:
			var yy := fposmod(_t * 160.0 + k * 90.0 + i * 37.0, 540.0)
			_rect(fx - w * 0.3, yy, w * 0.6, 26, Color("ffd24a"))
	_ridge(0.25, 300.0, 70.0, 0.006, Color("2a0e0a"), 3.0)
	_ridge(0.35, 420.0, 40.0, 0.009, Color("1c0806"), 8.0)
	# The lava lake behind the forge floor.
	_grad(Rect2(0, 470, 1280, 120), Color("ff8a2a"), Color("c2300e"))
	for i in 8:
		var bx := fposmod(i * 190.0 - _cam * 0.45 + sin(_t + i) * 20.0, 1500.0) - 100.0
		var r := 8.0 + absf(sin(_t * 2.0 + i * 1.3)) * 10.0
		_circle(bx, 500.0 + _h(i + 2.0) * 60.0, r, Color("ffd24a"))
	# Two Cyclops smiths at a giant anvil, hammering in turn.
	var ax := _x(1050, 0.5)
	_poly([-150, 0, -110, -70, -200, -100, 200, -100, 150, -70, 190, 0], Color("3a3238"), ax, 560, 4.0)
	_rect(ax - 190, -112 + 560, 380, 14, Color("5a5058"), 3.0)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var cx := ax + side * 300.0
		var body := Color("2a1612")
		_poly([-80, 560, -90, 400, -50, 330, 50, 330, 90, 400, 80, 560], body, cx, 0, 4.0)
		_circle(cx, 300, 54, INK)
		_circle(cx, 300, 50, body.lightened(0.06))
		_circle(cx + side * -8.0, 292, 16, Color("ffd24a"))
		_circle(cx + side * -8.0, 292, 7, INK)
		# The hammer rises slowly, then slams down onto the anvil.
		var ph := fposmod(_t * 0.8 + k * 0.5, 1.0)
		var up := ph / 0.8 if ph < 0.8 else 1.0 - (ph - 0.8) / 0.2
		var ang := lerpf(0.15, -1.9, up * up * (3.0 - 2.0 * up))
		var sh := Vector2(cx - side * 50.0, 360)
		var dir := Vector2(-side * cos(ang), sin(ang))
		var hand := sh + dir * 170.0
		_line(sh.x, sh.y, hand.x, hand.y, INK, 30.0)
		_line(sh.x, sh.y, hand.x, hand.y, body.lightened(0.1), 22.0)
		var perp := Vector2(-dir.y, dir.x) * 34.0
		_line(hand.x - perp.x, hand.y - perp.y, hand.x + perp.x, hand.y + perp.y, INK, 30.0)
		_line(hand.x - perp.x, hand.y - perp.y, hand.x + perp.x, hand.y + perp.y, Color("6a6268"), 22.0)
		if ph > 0.97 or ph < 0.08:
			var hit := Vector2(ax - side * 90.0, 448)
			_circle(hit.x, hit.y, 60, Color(1, 0.8, 0.3, 0.35))
			_ci.draw_colored_polygon(_spark_star(hit, 70.0, 22.0, 9, _t * 9.0), Color("ffe27a"))
	# Rim light from the lava.
	_rect(0, 0, 1280, 720, Color(1, 0.3, 0.05, 0.05))
	_floor(Color("3a2420"), Color("120806"), Color("5a2a1a"), 160.0)
	# Glowing cracks in the floor.
	var glow := 0.55 + 0.45 * sin(_t * 3.0)
	for i in 8:
		var cx2 := _x(i * 260.0 + 70.0, 1.0)
		_line(cx2, GROUND_TOP + 18, cx2 + 40, GROUND_TOP + 46, Color(1, 0.55, 0.1, glow), 4.0)
		_line(cx2 + 40, GROUND_TOP + 46, cx2 + 26, GROUND_TOP + 90, Color(1, 0.55, 0.1, glow), 3.0)
	# Embers drifting up.
	for i in 18:
		var ex := fposmod(_h(i + 31.0) * 1500.0 - _cam * 0.8 + sin(_t * 1.5 + i) * 30.0, 1400.0) - 60.0
		var ey := 640.0 - fposmod(_t * (60.0 + _h(i) * 70.0) + i * 53.0, 640.0)
		_circle(ex, ey, 2.0 + _h(i + 3.0) * 2.5, Color(1, 0.7, 0.2, 0.85))
	for wx in [140.0, 1760.0]:
		_brazier(_x(wx, 1.0), GROUND_TOP + 6, wx)


# A spiky burst (for the forge's anvil sparks).
static func _spark_star(c: Vector2, r_out: float, r_in: float, n: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var a := rot + i * PI / n
		var r := r_out if i % 2 == 0 else r_in
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func _hesperides() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("2a2258"), Color("f39a4a"))
	_grad(Rect2(0, 300, 1280, 160), Color(0, 0, 0, 0), Color(1, 0.75, 0.4, 0.5))
	_stars(30, 160.0, Color(1, 1, 1, 0.6))
	# Atlas on the far horizon, holding up the sky.
	var atx := _x(300, 0.08)
	var shade := Color("2a1838")
	_circle(atx, 140, 130, Color("3a2a6a"))
	for i in 14:
		_circle(atx + (_h(i + 70.0) - 0.5) * 210.0, 140 + (_h(i + 80.0) - 0.5) * 210.0, 2.0, Color(1, 0.95, 0.7, 0.8))
	_ci.draw_arc(Vector2(atx, 140), 130, 0.0, TAU, 40, Color(1, 0.85, 0.5, 0.35), 4.0, UI.AA)
	_poly([-120, 430, -110, 330, -70, 290, -96, 230, -60, 240, -30, 268, 30, 268, 60, 240, 96, 230, 70, 290, 110, 330, 120, 430], shade, atx)
	_circle(atx, 262, 28, shade)
	# The setting sun on the sea.
	var sx := _x(780, 0.06)
	_circle(sx, 420, 150, Color(1, 0.7, 0.3, 0.25))
	_circle(sx, 420, 80, Color("ffd27a"))
	_rect(0, 420, 1280, 60, Color("c86a4a"))
	for k in 5:
		var w := 120.0 - k * 18.0
		_rect(sx - w * 0.5 + sin(_t * 2.0 + k) * 6.0, 428 + k * 10, w, 4, Color(1, 0.9, 0.6, 0.7))
	_ridge(0.25, 470.0, 30.0, 0.006, Color("4a6a3a"), 4.0)
	_ridge(0.4, 520.0, 22.0, 0.009, Color("35562e"), 9.0)
	# The golden apple tree, with Ladon coiled around the trunk.
	var tx := _x(1300, 0.6)
	_poly([-36, 590, -26, 420, -54, 330, -20, 350, 0, 300, 20, 350, 56, 330, 28, 420, 40, 590], Color("6a4226"), tx, 0, 4.0)
	for c in [[-120, 300, 90], [0, 250, 110], [120, 300, 90], [-60, 200, 80], [70, 190, 80], [0, 330, 80]]:
		_circle(tx + c[0], c[1], c[2] + 4, INK)
	for c in [[-120, 300, 90], [0, 250, 110], [120, 300, 90], [-60, 200, 80], [70, 190, 80], [0, 330, 80]]:
		_circle(tx + c[0], c[1], c[2], Color("3f8a3a"))
	for c in [[-60, 260, 50], [60, 230, 50], [0, 180, 40]]:
		_circle(tx + c[0], c[1], c[2], Color("5aa84a"))
	for i in 12:
		var a := Vector2(tx + (_h(i + 40.0) - 0.5) * 300.0, 170.0 + _h(i + 41.0) * 190.0)
		var glint := 0.5 + 0.5 * sin(_t * 3.0 + i)
		_circle(a.x, a.y, 15, INK)
		_circle(a.x, a.y, 12, Color("f5c542"))
		_circle(a.x - 4, a.y - 4, 4, Color(1, 1, 0.85, glint))
	var coil := PackedVector2Array()
	for k in 22:
		var u := k / 21.0
		coil.append(Vector2(tx + sin(u * 12.0 + _t * 0.8) * 44.0, 580.0 - u * 250.0))
	var head: Vector2 = coil[21] + Vector2(50.0 + sin(_t * 1.3) * 10.0, -20.0 + sin(_t * 0.9) * 8.0)
	coil.append(head)
	_ci.draw_polyline(coil, INK, 26.0, UI.AA)
	_ci.draw_polyline(coil, Color("2f7a5a"), 18.0, UI.AA)
	_ci.draw_polyline(coil, Color("6fc08a"), 5.0, UI.AA)
	_poly([-10, -14, 36, -6, 40, 6, -10, 14], Color("2f7a5a"), head.x, head.y, 3.0)
	var blink := 0.3 if fposmod(_t, 6.0) < 0.2 else 1.0
	_circle(head.x + 14, head.y - 4, 4.5 * blink, Color("ffe14a"))
	_floor(Color("6aa84a"), Color("2f5a2a"), Color("4f8a3a"), 160.0)
	# Flowers in the grass and blossoms on the breeze.
	for i in 14:
		var fx := _x(i * 140.0 + _h(i + 60.0) * 80.0, 1.0)
		var fy := GROUND_TOP + 16.0 + _h(i + 61.0) * 90.0
		var petal: Color = [Color("f4efe0"), Color("f5c542"), Color("e88aa8")][i % 3]
		for k in 5:
			var a := k * TAU / 5.0
			_circle(fx + cos(a) * 6.0, fy + sin(a) * 6.0, 5, petal)
		_circle(fx, fy, 4, Color("e8a030"))
	for i in 12:
		var bx := fposmod(_h(i + 90.0) * 1400.0 + _t * 40.0 - _cam * 0.8, 1400.0) - 60.0
		var by := fposmod(_h(i + 91.0) * 600.0 + _t * 30.0, 620.0)
		_circle(bx + sin(_t * 2.0 + i) * 14.0, by, 4, Color(1, 0.85, 0.9, 0.8))
	# Fireflies as the light goes.
	for i in 10:
		var ff := Vector2(fposmod(_h(i + 120.0) * 1300.0 + sin(_t * 0.7 + i) * 60.0, 1300.0), 380.0 + _h(i + 121.0) * 180.0 + sin(_t * 1.1 + i * 2.0) * 20.0)
		var on := maxf(0.0, sin(_t * 2.5 + i * 1.9))
		_circle(ff.x, ff.y, 9, Color(1, 0.95, 0.5, 0.25 * on))
		_circle(ff.x, ff.y, 3, Color(1, 0.95, 0.6, on))
	for wx in [140.0, 1760.0]:
		_column(_x(wx, 1.0), 200, GROUND_TOP + 4, 84, Color("f2ead8"), 4.0)


# Geryon's island in the far west, red with the sunset it is named for.
static func _erytheia() -> void:
	_grad(Rect2(0, 0, 1280, 440), Color("3a1638"), Color("f2703a"))
	_stars(18, 110.0, Color(1, 0.9, 0.8, 0.5))
	var sx := _x(700, 0.05)
	_circle(sx, 400, 210, Color(1, 0.6, 0.25, 0.22))
	_circle(sx, 400, 150, Color("ff9a3a"))
	_circle(sx, 400, 128, Color("ffc85a"))
	for c in [[180, 150, 1.1], [620, 110, 0.8], [1080, 180, 1.2]]:
		_cloud(_x(c[0] + fposmod(_t * 5.0, 300.0), 0.08), c[1], c[2], Color(0.75, 0.25, 0.3, 0.55))
	# The western ocean, and the golden cup of Helios that heroes borrow to cross it.
	_grad(Rect2(0, 420, 1280, 110), Color("d8553a"), Color("5a1f3a"))
	for k in 6:
		var w := 230.0 - k * 26.0
		_rect(sx - w * 0.5 + sin(_t * 1.8 + k) * 8.0, 428 + k * 13, w, 4, Color(1, 0.85, 0.5, 0.7))
	var bx := _x(330, 0.12)
	var by := 446.0 + sin(_t * 1.2) * 3.0
	_poly([-46, -26, 46, -26, 34, 4, 14, 14, -14, 14, -34, 4], Color("f5c542"), bx, by, 3.0)
	_line(bx - 40, by - 20, bx + 40, by - 20, Color("fff0a8"), 3.0)
	# Red crags, then the pasture the herd grazes on.
	_ridge(0.2, 480.0, 46.0, 0.007, Color("6a2438"), 2.0)
	_ridge(0.35, 520.0, 28.0, 0.009, Color("7a2e2e"), 7.0)
	_ridge(0.5, 556.0, 12.0, 0.008, Color("8a4630"), 3.0)
	for i in 7:
		var far := i % 2 == 0
		var par := 0.55 if far else 0.75
		var wx := 120.0 + i * 235.0 + sin(_t * 0.25 + i * 2.0) * 16.0
		_cow(_x(wx, par), 552.0 if far else 574.0, 0.62 if far else 0.86, 1.0 if i % 3 != 1 else -1.0, i)
	_floor(Color("a8583a"), Color("4a1f1c"), Color("7a3a2a"), 170.0)
	for i in 22:
		var gx := _x(i * 88.0 + _h(i + 30.0) * 60.0, 1.0)
		var gy := GROUND_TOP + 12.0 + _h(i + 31.0) * 100.0
		var bend := sin(_t * 1.8 + i) * 4.0
		for k in 3:
			_line(gx + k * 6.0, gy, gx + k * 6.0 + (k - 1) * 5.0 + bend, gy - 16.0, Color("d8884a"), 3.0)
	# Broken standing stones at the edges of the arena.
	for wx in [110.0, 1790.0]:
		_poly([-46, 0, -40, -210, -14, -246, 22, -228, 40, -160, 48, 0], Color("5a2a30"), _x(wx, 1.0), GROUND_TOP + 8, 4.0)
		_line(_x(wx, 1.0) - 22, GROUND_TOP - 190, _x(wx, 1.0) - 26, GROUND_TOP - 30, Color("8a4a48"), 6.0)


# One of Geryon's red cattle, feet at (x, y): grazing, looking up now and then.
static func _cow(x: float, y: float, s: float, dir: float, n: int, coat := Color.TRANSPARENT, kick := 0.0) -> void:
	var red := Color("a82a1e") if n % 2 == 0 else Color("8f2418")
	if coat.a > 0.0:
		red = coat
	var up := smoothstep(0.55, 0.8, sin(_t * 0.5 + n * 2.3))
	_ci.draw_set_transform_matrix(_xf * Transform2D(0.16 * kick * dir, Vector2(s * dir, s), 0.0, Vector2(x, y)))
	for lx in [-44.0, -30.0, 28.0, 42.0]:
		var foot := Vector2(lx, 0)
		if lx < 0.0:
			foot = foot.lerp(Vector2(-132.0 - lx * 0.4, -96.0 + (lx + 44.0) * 1.8), kick)   # both barrels
		var hip := Vector2(lx, -40)
		_line(hip.x, hip.y, foot.x, foot.y, INK, 13.0)
		var hoof := foot.move_toward(hip, 6.0)
		_line(hip.x, hip.y, hoof.x, hoof.y, red.darkened(0.25), 8.0)
	var swish := sin(_t * 2.4 + n) * 9.0
	_line(-58, -76, -68 + swish, -32, INK, 5.0)
	_circle(-68 + swish, -30, 6, INK)
	_poly([-60, -84, -20, -90, 30, -88, 56, -80, 60, -52, 40, -30, -40, -28, -62, -46], red, 0, 0, 4.0)
	if coat.a > 0.0:
		_poly([-48, -82, -22, -86, -14, -66, -30, -52, -50, -60], Color("5a3620"))
		_poly([10, -85, 40, -82, 44, -62, 22, -54, 6, -68], Color("5a3620"))
		_poly([-30, -30, -8, -30, -12, -19, -26, -19], Color("f0a8a0"), 0, 0, 2.5)
	var hd := Vector2(84, lerpf(-18.0, -96.0, up))
	_line(50, -68, hd.x - 6, hd.y, INK, 30.0)
	_line(50, -68, hd.x - 6, hd.y, red, 23.0)
	_poly([-16, -14, 12, -12, 28, 2, 26, 14, 8, 14, -16, 8], red, hd.x, hd.y, 3.5)
	_poly([16, -4, 30, 2, 27, 14, 14, 13], Color("d8a07a"), hd.x, hd.y, 2.0)
	for hx in [-8.0, 6.0]:
		_poly([hx - 4, -12, hx + 2, -34, hx + 6, -12], Color("f0e6d0"), hd.x, hd.y, 2.5)
	_circle(hd.x + 6, hd.y - 3, 3, INK)
	_ci.draw_set_transform_matrix(_xf)


const STALL_PAR := 0.7


static func _stall_x(k: int) -> float:
	return _x(250.0 + k * 370.0, STALL_PAR)


# Diomedes' yard in Thrace: a cold dawn, a stable with four dark stalls, and
# bronze troughs with something in them that isn't hay.
static func _thrace() -> void:
	_grad(Rect2(0, 0, 1280, 720), Color("3a4a66"), Color("d8b8a0"))
	for c in [[120, 120, 1.3], [560, 80, 1.0], [980, 140, 1.4]]:
		_cloud(_x(c[0] + fposmod(_t * 9.0, 400.0), 0.06), c[1], c[2], Color(0.85, 0.85, 0.92, 0.45))
	# Mountains with snow on them.
	for m in [[180, 190, 260], [470, 130, 330], [800, 200, 280], [1130, 120, 350], [1430, 190, 270]]:
		var mx := _x(m[0], 0.12)
		_poly([-m[2], 520, 0, m[1], m[2], 520], Color("5a6680"), mx)
		_poly([-m[2] * 0.22, m[1] + (520 - m[1]) * 0.22, 0, m[1], m[2] * 0.22, m[1] + (520 - m[1]) * 0.22, m[2] * 0.08, m[1] + 40, -m[2] * 0.06, m[1] + 62], Color("e8ecf4"), mx)
	_ridge(0.25, 470.0, 34.0, 0.006, Color("4a5a58"), 5.0)
	for i in 16:
		var px := _x(i * 110.0 + _h(i + 3.0) * 50.0, 0.35)
		var ph := 80.0 + _h(i + 8.0) * 60.0
		for k in 3:
			_poly([-26 + k * 6, 500 - k * ph * 0.28, 0, 500 - ph * 0.5 - k * ph * 0.28, 26 - k * 6, 500 - k * ph * 0.28], Color("2c4038"), px)
	_ridge(0.4, 512.0, 14.0, 0.009, Color("5a6048"), 1.0)
	# The stable: one long roof over four stalls.
	var l := _stall_x(0) - 170.0
	var r := _stall_x(3) + 170.0
	_rect(l, 372, r - l, 212, Color("5e4632"), 4.0)
	var plank := l + 30.0
	while plank < r - 4.0:
		_line(plank, 376, plank, 582, Color("4a3626"), 3.0)
		plank += 30.0
	_poly([l - 34, 378, l + 26, 300, r - 26, 300, r + 34, 378], Color("8a6a3e"), 0, 0, 4.0)
	for k in 3:
		_line(l - 14 + k * 16, 358 - k * 20, r + 14 - k * 16, 358 - k * 20, Color("6e5230"), 4.0)
	for k in 4:
		var x := _stall_x(k)
		_rect(x - 112, 400, 224, 184, Color("16121c"), 5.0)
		_rect(x - 122, 392, 244, 14, Color("7a5a3a"), 3.0)
		# Its trough, chained to the post.
		_poly([-34, -26, 34, -26, 26, 4, -26, 4], Color("b8863a"), x + 150, 584, 3.0)
		for b in [-14.0, 8.0]:
			_line(x + 150 + b, 560, x + 158 + b, 544, Color("f0e8d0"), 6.0)
			_circle(x + 159 + b, 542, 5, Color("f0e8d0"))
		for q in 4:
			_circle(x + 118 + q * 2, 520 + q * 11, 4, Color("8a8a94"))
	_floor(Color("7a6a50"), Color("3a3028"), Color("5e5040"), 165.0)
	# Hoof prints, a few bones, and one lost sandal.
	for i in 16:
		var hx := _x(i * 124.0 + _h(i + 30.0) * 60.0, 1.0)
		var hy := GROUND_TOP + 14.0 + _h(i + 31.0) * 96.0
		if i % 5 == 2:
			_line(hx - 16, hy, hx + 16, hy + 5, Color("e8e0c8"), 6.0)
			for e in [-18.0, 18.0]:
				_circle(hx + e, hy + e * 0.15 - 2, 5, Color("e8e0c8"))
				_circle(hx + e, hy + e * 0.15 + 6, 5, Color("e8e0c8"))
		else:
			_ci.draw_arc(Vector2(hx, hy), 8.0, 0.4, PI - 0.4, 8, Color("4e4234"), 4.0, UI.AA)
	var sx := _x(1130, 1.0)
	_poly([-22, 0, -16, -8, 14, -8, 24, -2, 20, 6, -18, 6], Color("8a5a34"), sx, 690, 2.5)
	_line(sx - 6, 682, sx + 2, 674, Color("6a4226"), 4.0)
	for wx in [70.0, 1830.0]:
		_rect(_x(wx, 1.0) - 16, 330, 32, GROUND_TOP - 322, Color("4a3626"), 4.0)
		_rect(_x(wx, 1.0) - 26, 318, 52, 18, Color("c9973a"), 4.0)


# Diomedes' mares, over the stage: hungry ones stamp in the dark of their
# stalls, tame ones graze outside. The one in `out` is off biting someone.
static func mares(target: Variant, cam_x: float, time: float, tame: Array, out: Array) -> void:
	_cam = cam_x
	var ci: Variant = Pen.begin(target)
	for k in 4:
		var x := _stall_x(k)
		if k in out or x < -260.0 or x > 1540.0:
			continue
		var dir := 1.0 if k % 2 == 0 else -1.0
		if k in tame:
			Rig.draw(ci, Transform2D(0.0, Vector2(0.72 * dir, 0.72), 0.0, Vector2(x, 602.0)), Beasts.MARES[k], BeastArt.grazing(time + k * 1.7), {"time": time + k})
			continue
		var p := BeastArt.rest()
		p["hy"] = sin(time * 2.0 + k) * 5.0
		p["fn"] = Vector2(8.0, -maxf(0.0, sin(time * 5.0 + k * 2.0)) * 20.0)
		p["tail"] = sin(time * 3.0 + k) * 0.4
		var at := Vector2(x - 14.0 * dir, 580.0)
		Rig.draw(ci, Transform2D(0.0, Vector2(0.66 * dir, 0.66), 0.0, at), Beasts.MARES[k], p, {"time": time + k, "flash": 0.62, "flash_col": Color("16121c")})
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		ci.draw_circle(at + Vector2(78.0 * dir, -112.0 + p["hy"] * 0.66), 4.0, Color(1.0, 0.25, 0.12, 0.75 + 0.25 * sin(time * 4.0 + k)))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Pen.end(ci)


const COATS := ["f4ece0", "d8a86a", "e8dccb"]


# Inside the stables of King Augeas: thirty years, three thousand cattle, no
# shovel. The big doors stand open on the two rivers that will do the job.
static func _stables() -> void:
	_grad(Rect2(0, 0, 1280, 600), Color("4a2e1c"), Color("8a5a34"))
	# Sunlight, hills and the rivers Alpheus and Peneus, through the doors.
	var dx := _x(860, 0.45)
	_grad(Rect2(dx - 190, 170, 380, 414), Color("8fd0f0"), Color("e8f4d0"))
	_circle(dx + 90, 240, 34, Color("fff2a8"))
	_poly([-190, 420, -120, 350, -30, 400, 60, 340, 190, 410, 190, 584, -190, 584], Color("7fb058"), dx)
	_poly([-60, 404, -40, 404, -70, 470, -20, 584, -130, 584, -110, 470], Color("4aa8e0"), dx)
	_poly([80, 380, 96, 380, 90, 460, 150, 584, 50, 584, 60, 460], Color("4aa8e0"), dx)
	# The plank wall either side of the doorway.
	for i in 40:
		var px := _x(-120.0 + i * 52.0, 0.45)
		if px > 1290.0 or px < -60.0 or (px + 50.0 > dx - 188.0 and px < dx + 188.0):
			continue
		_rect(px, 120, 50, 464, Color("7a4e2c") if i % 2 == 0 else Color("6f4627"))
		_line(px + 14, 150 + _h(i + 2.0) * 120.0, px + 14, 330 + _h(i + 5.0) * 160.0, Color("5e3a20"), 2.5)
	for d in [-1.0, 1.0]:
		_rect(dx + d * 200 - 14, 160, 28, 424, Color("5a3620"), 4.0)
	_rect(dx - 226, 142, 452, 30, Color("5a3620"), 4.0)
	# Sunbeams with dust in them.
	_poly([-150, 172, 120, 172, 420, 600, -330, 600], Color(1, 0.95, 0.7, 0.10), dx)
	for i in 12:
		_circle(dx - 260 + fposmod(_h(i + 40.0) * 520.0 + _t * 9.0, 520.0), 220.0 + _h(i + 41.0) * 330.0 + sin(_t + i) * 10.0, 2.5, Color(1, 0.95, 0.7, 0.6))
	# Roof beams and lanterns.
	_rect(0, 0, 1280, 96, Color("3a2214"))
	_rect(0, 92, 1280, 24, Color("5a3620"), 4.0)
	for i in 8:
		var bx := _x(-60.0 + i * 260.0, 0.6)
		_poly([-12, 584, -12, 110, 12, 110, 12, 584], Color("6a4226"), bx, 0, 3.5)
		_poly([-70, 116, -52, 116, -10, 190, -10, 218], Color("6a4226"), bx, 0, 3.0)
		_poly([70, 116, 52, 116, 10, 190, 10, 218], Color("6a4226"), bx, 0, 3.0)
	# The herd in its stalls, then the rail in front of it.
	for i in 7:
		var cx := _x(70.0 + i * 260.0 + sin(_t * 0.3 + i * 2.0) * 6.0, 0.6)
		if cx > -130.0 and cx < 1410.0:
			_cow(cx, 582.0, 1.34, 1.0 if i % 3 != 1 else -1.0, i, Color(COATS[i % 3]))
	for i in 8:
		var hx := _x(-60.0 + i * 260.0, 0.6)
		_poly([-40, 584, -34, 568, -18, 558, 8, 556, 28, 564, 40, 584], Color("d8b04a"), hx, 0, 3.0)
		for k in 4:
			_line(hx - 26 + k * 15, 580, hx - 20 + k * 15, 565, Color("a8822e"), 2.5)
	_line(0, 552, 1280, 552, INK, 12.0)
	_line(0, 552, 1280, 552, Color("8a5a34"), 7.0)
	_floor(Color("a07840"), Color("4e3318"), Color("7e5a2c"), 175.0)
	for i in 34:
		var sx := _x(i * 58.0 + _h(i + 60.0) * 40.0, 1.0)
		var sy := GROUND_TOP + 10.0 + _h(i + 61.0) * 112.0
		_line(sx, sy, sx + 22.0 * cos(i * 1.3), sy + 7.0 * sin(i * 2.1), Color("e0bc5a"), 3.0)
	# The shovel nobody has ever used, still wearing its cobweb.
	var vx := _x(640, 1.0)
	_line(vx, 480, vx + 22, 596, INK, 11.0)
	_line(vx, 480, vx + 22, 596, Color("c89a5a"), 6.0)
	_poly([-14, 0, 16, -4, 20, 24, 6, 36, -8, 28], Color("9aa0a8"), vx + 22, 590, 3.0)
	for k in 3:
		_line(vx + 2, 492 + k * 10, vx + 28, 480 + k * 16, Color(1, 1, 1, 0.55), 1.5)


# The cow at each end of the stables (Arena.cows), backside to the fight.
static func end_cows(target: Variant, cam_x: float, time: float, cows: Array) -> void:
	var ci: Variant = Pen.begin(target)
	_ci = ci
	_cam = cam_x
	_t = time
	_xf = Transform2D.IDENTITY
	for side in cows.size():
		var x := _x(6.0 if side == 0 else 1894.0, 1.0)
		if x < -200.0 or x > 1480.0:
			continue
		var cow: Dictionary = cows[side]
		var shake := sin(time * 60.0) * 3.0 if cow["wind"] > 0 else 0.0
		var k: float = clampf(cow["kick"] / 14.0, 0.0, 1.0)
		_cow(x + shake, 608.0, 1.45, -1.0 if side == 0 else 1.0, side * 2, Color(COATS[0]), k)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	Pen.end(ci)
