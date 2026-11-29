class_name PerfLog
extends Node

# Once a second, prints where the frame time goes (GF_PROFILE=1 turns it on):
#   logic    - the fight's game logic per frame (see PerfLog.logic_us)
#   draw     - painting per frame, and the slowest frame (FightScreen, Layers)
#   render   - Godot's renderer on the CPU
#   gpu      - the graphics chip
# plus draw calls and whether the Pi's batched drawing (Pen) is in use.

static var frame_us := 0   # painting this frame: FightScreen._draw and Layers
static var draws := 0      # FightScreen._draw calls
var paint_us := 0
var worst_us := 0
static var logic_us := 0   # added to by FightScreen._physics_process
# FightScreen._draw split up: stage, fighters (+ the super-move dimming), fx,
# hud (+ banners). In the Pi build the stage and fighters are painted on
# Layers, which add their time here too.
static var parts := {"stage": 0, "fighters": 0, "fx": 0, "hud": 0}

var frames := 0
var last := 0
var vp: RID


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	last = Time.get_ticks_usec()
	print("PROFILE pen=%s features: pi=%s" % [not UI.AA, OS.has_feature("pi")])


func _process(_delta: float) -> void:
	# Painting happens after _process, so this is the previous frame's.
	paint_us += frame_us
	worst_us = maxi(worst_us, frame_us)
	frame_us = 0
	frames += 1
	var now := Time.get_ticks_usec()
	if now - last < 1000000:
		return
	var n := float(frames)
	print("PROFILE fps=%d frame=%.1fms logic=%.1fms draw=%.1fms (worst %.1fms) render_cpu=%.1fms gpu=%.1fms draw_calls=%d" % [
		frames, (now - last) / n / 1000.0,
		logic_us / n / 1000.0,
		paint_us / n / 1000.0, worst_us / 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(vp),
		RenderingServer.viewport_get_measured_render_time_gpu(vp),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var o := "PARTS (per draw)"
	for k: String in parts:
		o += " %s=%.2fms" % [k, parts[k] / maxf(draws, 1.0) / 1000.0]
		parts[k] = 0
	print(o)
	frames = 0
	paint_us = 0
	draws = 0
	worst_us = 0
	logic_us = 0
	last = now
