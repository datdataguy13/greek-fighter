class_name Layer
extends Node2D

# A canvas item whose drawing is done by `paint` (a Callable taking the item).
# Godot keeps what a CanvasItem drew until it is asked to redraw, so a Layer
# can be moved every frame but repainted only now and then. The Pi build
# draws the stage and each fighter on their own Layers this way (see
# FightScreen._update_layers).

var paint: Callable
var part := ""   # which PerfLog.parts entry its painting time goes to


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	paint.call(self)
	var dt := Time.get_ticks_usec() - t0
	PerfLog.frame_us += dt
	if part != "":
		PerfLog.parts[part] += dt
