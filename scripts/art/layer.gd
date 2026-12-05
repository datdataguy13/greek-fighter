class_name Layer
extends Node2D

# A canvas item whose drawing is done by `paint` (a Callable taking the item).
# Godot keeps what a CanvasItem drew until it is asked to redraw, so a Layer
# can be moved every frame but repainted only now and then. The Pi build
# draws the stage and each fighter on their own Layers this way (see
# FightScreen._update_layers).

var paint: Callable
var part := ""   # which PerfLog.parts entry its painting time goes to


# A new Layer under `parent`, drawn at depth `z` (below the parent's own
# drawing when z < 0).
static func add(parent: Node, z: int, p_paint: Callable) -> Layer:
	var l := Layer.new()
	l.z_index = z
	l.paint = p_paint
	parent.add_child(l)
	return l


# For a backdrop painted once: blown up a little and slowly drifted
# sideways, so a still picture keeps the feel of a panning camera.
static func drift(l: Layer, sway: float, zoom: float) -> void:
	l.transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0,
		Vector2(-UI.W * (zoom - 1.0) * 0.5 + sway, -UI.H * (zoom - 1.0) * 0.5))


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	paint.call(self)
	var dt := Time.get_ticks_usec() - t0
	PerfLog.frame_us += dt
	if part != "":
		PerfLog.parts[part] += dt
