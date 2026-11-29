class_name PerfLog
extends Node

# Once a second, prints where the frame time goes (GF_PROFILE=1 turns it on):
#   logic    - the fight's game logic per frame (see PerfLog.logic_us)
#   draw     - building the drawing (all _draw calls; see PerfLog.draw_us)
#   render   - Godot's renderer on the CPU
#   gpu      - the graphics chip
# plus draw calls and whether the Pi's batched drawing (Pen) is in use.

static var draw_us := 0    # added to by FightScreen._draw
static var logic_us := 0   # added to by FightScreen._physics_process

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
	frames += 1
	var now := Time.get_ticks_usec()
	if now - last < 1000000:
		return
	var n := float(frames)
	print("PROFILE fps=%d frame=%.1fms logic=%.1fms draw=%.1fms render_cpu=%.1fms gpu=%.1fms draw_calls=%d" % [
		frames, (now - last) / n / 1000.0,
		logic_us / n / 1000.0,
		draw_us / n / 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(vp),
		RenderingServer.viewport_get_measured_render_time_gpu(vp),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	frames = 0
	draw_us = 0
	logic_us = 0
	last = now
