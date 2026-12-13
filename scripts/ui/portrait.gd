class_name Portrait
extends Control

# A clipped head-and-shoulders view of a fighter, drawn with the same Rig as
# the in-game character so it stays crisp at any size.
#
# The Rig drawing is a whole fighter (hundreds of shapes), so it is painted
# once into a small off-screen image and the portrait just shows that image.
# It is repainted only when the portrait is asked to redraw (queue_redraw),
# i.e. when its look, mouth or dimming changes.

var look := {}
var bg := Color("2a3350")
var flip := false
var zoom := 2.2
var mouth := 0
var dim := false
var border := Color("17121c")
var border_w := 4.0
var mark := ""   # drawn instead of a fighter when there's no look (a locked fighter: "?")

var _vp: SubViewport
var _painter: Node2D


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_painter = Node2D.new()
	_painter.draw.connect(_paint)
	_vp.add_child(_painter)
	add_child(_vp)


func set_look(p_look: Dictionary) -> void:
	look = p_look
	queue_redraw()


func _draw() -> void:
	# Repaint the off-screen image this frame, then show it.
	_vp.size = Vector2i(size.ceil())
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_painter.queue_redraw()
	draw_texture(_vp.get_texture(), Vector2.ZERO)


func _paint() -> void:
	var ci := _painter
	ci.draw_rect(Rect2(Vector2.ZERO, size), bg)
	UI.halftone(ci, Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.10), 16.0)
	if not look.is_empty():
		var pose: Dictionary = Poses.pose("stand").duplicate()
		pose["mouth"] = mouth
		var s: float = zoom * look.get("scale", 1.0)
		var sign := -1.0 if flip else 1.0
		var head := Vector2(16.0 * sign, -258.0) * s
		if look.has("beast"):
			# Beasts' heads are bigger and sit somewhere else entirely.
			s *= 0.62
			var hp: Vector2 = look["head_pt"]
			head = Vector2(hp.x * sign, hp.y) * s
		var anchor := Vector2(size.x * 0.5, size.y * 0.5) - head
		var opts := {"time": 0.5}
		if dim:
			opts["flash"] = 0.6
			opts["flash_col"] = Color("30303a")
		Rig.draw(ci, Transform2D(0.0, Vector2(s * sign, s), 0.0, anchor), look, pose, opts)
	elif mark != "":
		var fs := int(size.y * 0.62)
		UI.text(ci, Vector2(0, size.y * 0.5 + fs * 0.36), mark, fs, Color("9aa4c0"), HORIZONTAL_ALIGNMENT_CENTER, size.x, maxi(2, fs / 10))
	ci.draw_rect(Rect2(Vector2.ZERO, size), border, false, border_w)
