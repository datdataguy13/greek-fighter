class_name Pen
extends RefCounted

# Batches canvas drawing into one triangle list per helper call.
#
# Godot gives every filled circle, polygon and outline its own GPU buffers,
# made fresh each frame. The art here is a few thousand such shapes a frame:
# cheap on a desktop, but the Raspberry Pi's driver chokes on that many
# buffers (it ran at 2-3 fps). A Pen has the same draw_* methods as a
# CanvasItem, turns each shape into triangles, and hands the whole lot to
# the renderer as one triangle array when the drawing is done.
#
#   var ci = Pen.begin(canvas_item)   # a Pen, or the item itself
#   ci.draw_circle(...)               # same calls as on a CanvasItem
#   Pen.end(ci)
#
# Only the Pi build batches (UI.AA is off there, and batching can't
# antialias). Everywhere else begin() returns the CanvasItem unchanged.
# Text can't go into the triangle list, so draw_string flushes what came
# before it and draws the text directly, keeping the drawing order.

var ci: CanvasItem
var depth := 0
var xf := Transform2D.IDENTITY
var pts := PackedVector2Array()
var cols := PackedColorArray()

static var _fans := {}   # segment count -> unit circle as a triangle list


static func begin(target: Variant) -> Variant:
	if target is Pen:
		# A helper called from inside another helper's drawing: share its batch.
		target.depth += 1
		return target
	if UI.AA:
		return target
	var p := Pen.new()
	p.ci = target
	return p


static func end(p: Variant) -> void:
	if p is Pen:
		if p.depth > 0:
			p.depth -= 1
		else:
			p.flush()


func flush() -> void:
	if pts.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), PackedInt32Array(), pts, cols)
	pts = PackedVector2Array()
	cols = PackedColorArray()


# --- transforms ------------------------------------------------------------

func draw_set_transform_matrix(m: Transform2D) -> void:
	xf = m


# Same maths as CanvasItem.draw_set_transform: rotate, then scale the axes.
func draw_set_transform(pos: Vector2, rot := 0.0, scale := Vector2.ONE) -> void:
	var m := Transform2D(rot, pos)
	m.x = Vector2(m.x.x * scale.x, m.x.y * scale.y)
	m.y = Vector2(m.y.x * scale.x, m.y.y * scale.y)
	xf = m


# --- shapes ----------------------------------------------------------------

# Appends local-space triangles (3 points each) in one colour.
func _tris(local: PackedVector2Array, col: Color) -> void:
	pts.append_array(xf * local)
	var c := PackedColorArray()
	c.resize(local.size())
	c.fill(col)
	cols.append_array(c)


static func _fan(n: int) -> PackedVector2Array:
	if not _fans.has(n):
		var f := PackedVector2Array()
		for i in n:
			f.append(Vector2.ZERO)
			f.append(Vector2.from_angle(TAU * i / n))
			f.append(Vector2.from_angle(TAU * (i + 1) / n))
		_fans[n] = f
	return _fans[n]


func draw_circle(pos: Vector2, r: float, col: Color, filled := true, width := -1.0, _aa := false) -> void:
	if not filled:
		draw_arc(pos, r, 0.0, TAU, 32, col, width)
		return
	# Fewer segments for small circles; size measured on screen.
	var on_screen := r * maxf(xf.x.length(), xf.y.length())
	var n := 8 if on_screen < 6.0 else (12 if on_screen < 14.0 else (18 if on_screen < 40.0 else 28))
	var m := xf * Transform2D(0.0, Vector2(r, r), 0.0, pos)
	pts.append_array(m * _fan(n))
	var c := PackedColorArray()
	c.resize(n * 3)
	c.fill(col)
	cols.append_array(c)


func draw_colored_polygon(points: PackedVector2Array, col: Color, _uvs := PackedVector2Array(), _tex: Texture2D = null) -> void:
	var idx := Geometry2D.triangulate_polygon(points)
	if idx.is_empty():
		return
	var t := PackedVector2Array()
	t.resize(idx.size())
	for i in idx.size():
		t[i] = points[idx[i]]
	_tris(t, col)


func draw_polygon(points: PackedVector2Array, colors: PackedColorArray, _uvs := PackedVector2Array(), _tex: Texture2D = null) -> void:
	if colors.size() < points.size():
		draw_colored_polygon(points, colors[0] if colors.size() > 0 else Color.WHITE)
		return
	var idx := Geometry2D.triangulate_polygon(points)
	var t := PackedVector2Array()
	var c := PackedColorArray()
	t.resize(idx.size())
	c.resize(idx.size())
	for i in idx.size():
		t[i] = points[idx[i]]
		c[i] = colors[idx[i]]
	pts.append_array(xf * t)
	cols.append_array(c)


func draw_rect(rect: Rect2, col: Color, filled := true, width := -1.0, _aa := false) -> void:
	if filled:
		var a := rect.position
		var b := rect.end
		_tris(PackedVector2Array([a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]), col)
		return
	# An outline centred on the edges, like CanvasItem's.
	var w := maxf(width, 1.0)
	var h := w * 0.5
	var r := rect
	draw_rect(Rect2(r.position.x - h, r.position.y - h, r.size.x + w, w), col)
	draw_rect(Rect2(r.position.x - h, r.end.y - h, r.size.x + w, w), col)
	draw_rect(Rect2(r.position.x - h, r.position.y + h, w, r.size.y - w), col)
	draw_rect(Rect2(r.end.x - h, r.position.y + h, w, r.size.y - w), col)


func draw_line(a: Vector2, b: Vector2, col: Color, width := -1.0, _aa := false) -> void:
	var d := b - a
	if d.is_zero_approx():
		return
	var n := Vector2(-d.y, d.x).normalized() * (maxf(width, 1.0) * 0.5)
	_tris(PackedVector2Array([a + n, b + n, b - n, a + n, b - n, a - n]), col)


# A strip whose corners use the average of the two segments' normals, the
# way CanvasItem draws an unsmoothed polyline.
func draw_polyline(points: PackedVector2Array, col: Color, width := -1.0, _aa := false) -> void:
	var n := points.size()
	if n < 2:
		return
	var h := maxf(width, 1.0) * 0.5
	var closed := n > 2 and points[0].is_equal_approx(points[n - 1])
	var norms := PackedVector2Array()
	norms.resize(n)
	for i in n:
		var prev := points[i] - points[i - 1] if i > 0 else (points[0] - points[n - 2] if closed else Vector2.ZERO)
		var next := points[i + 1] - points[i] if i < n - 1 else (points[1] - points[0] if closed else Vector2.ZERO)
		var tan := (prev.normalized() + next.normalized()).normalized()
		if tan.is_zero_approx():
			tan = (next if not next.is_zero_approx() else prev).normalized()
		norms[i] = Vector2(-tan.y, tan.x) * h
	var t := PackedVector2Array()
	t.resize((n - 1) * 6)
	var k := 0
	for i in n - 1:
		var a := points[i]
		var b := points[i + 1]
		var na := norms[i]
		var nb := norms[i + 1]
		t[k] = a + na
		t[k + 1] = b + nb
		t[k + 2] = b - nb
		t[k + 3] = a + na
		t[k + 4] = b - nb
		t[k + 5] = a - na
		k += 6
	_tris(t, col)


# A round-ended tube through `points`, `radii[i] + grow` thick at each one.
# Stands in for a chain of circles joined by thick lines (how the Rig draws
# arms and legs) at a fraction of the triangles and script time.
func tube(points: PackedVector2Array, radii: PackedFloat32Array, grow: float, col: Color) -> void:
	var n := points.size()
	draw_circle(points[0], radii[0] + grow, col)
	draw_circle(points[n - 1], radii[n - 1] + grow, col)
	if n < 2:
		return
	var side := PackedVector2Array()
	side.resize(n)
	for i in n:
		var prev := points[i] - points[i - 1] if i > 0 else Vector2.ZERO
		var next := points[i + 1] - points[i] if i < n - 1 else Vector2.ZERO
		var tan := (prev.normalized() + next.normalized()).normalized()
		if tan.is_zero_approx():
			tan = (next if not next.is_zero_approx() else prev).normalized()
		side[i] = Vector2(-tan.y, tan.x) * (radii[i] + grow)
	var t := PackedVector2Array()
	t.resize((n - 1) * 6)
	var k := 0
	for i in n - 1:
		var a := points[i]
		var b := points[i + 1]
		t[k] = a + side[i]
		t[k + 1] = b + side[i + 1]
		t[k + 2] = b - side[i + 1]
		t[k + 3] = a + side[i]
		t[k + 4] = b - side[i + 1]
		t[k + 5] = a - side[i]
		k += 6
	_tris(t, col)


func draw_arc(center: Vector2, r: float, a0: float, a1: float, count: int, col: Color, width := -1.0, _aa := false) -> void:
	var p := PackedVector2Array()
	p.resize(count)
	for i in count:
		p[i] = center + Vector2.from_angle(a0 + (a1 - a0) * i / (count - 1)) * r
	draw_polyline(p, col, width)


# --- text: drawn directly, after what is already batched -------------------

func draw_string(font: Font, pos: Vector2, text: String, align := HORIZONTAL_ALIGNMENT_LEFT,
		width := -1.0, size := 16, col := Color.WHITE) -> void:
	flush()
	ci.draw_set_transform_matrix(xf)
	ci.draw_string(font, pos, text, align, width, size, col)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw_string_outline(font: Font, pos: Vector2, text: String, align := HORIZONTAL_ALIGNMENT_LEFT,
		width := -1.0, size := 16, outline := 1, col := Color.WHITE) -> void:
	flush()
	ci.draw_set_transform_matrix(xf)
	ci.draw_string_outline(font, pos, text, align, width, size, outline, col)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
