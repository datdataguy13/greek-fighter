extends Node

# Frame-cost benchmark: runs a CPU-vs-CPU fight with vsync off and prints
# the average frame time plus how much drawing each frame sends to the GPU.
# Draw calls and primitives are the steady numbers to compare; frame times
# on a Mac vary a lot from run to run. GF_PI=1 measures the Pi look.
#   GF_MODE=watch GF_SCREEN=fight GF_STAGE=troy godot --path . -s res://tools/bench_run.gd

var frames := 0
var t0 := 0
var last := 0
var worst := 0


func _ready() -> void:
	Progress.path = "user://shot_progress.cfg"   # never the player's own save
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	add_child((load("res://scripts/game.gd") as GDScript).new())
	t0 = Time.get_ticks_usec()
	last = t0


func _process(_delta: float) -> void:
	frames += 1
	var now := Time.get_ticks_usec()
	if frames > 60:
		worst = maxi(worst, now - last)
	last = now
	if frames == 60:
		t0 = now
	if frames == 660:
		var ms := (now - t0) / 600.0 / 1000.0
		print("BENCH stage=%s avg_ms=%.2f fps=%.0f worst_ms=%.1f draw_calls=%d primitives=%d" % [
			OS.get_environment("GF_STAGE"), ms, 1000.0 / ms, worst / 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		get_tree().quit()
