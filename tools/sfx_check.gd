extends SceneTree

# Makes every sound effect in sfx.gd and prints its length, loudness and how
# long it took to make. Set SFX_OUT=<folder> to also save each one as a .wav
# file you can listen to.

func _initialize() -> void:
	var sfx := Sfx.new()
	var out := OS.get_environment("SFX_OUT")
	var bad := 0
	var total_ms := 0
	var all := sfx.recipes()
	for item in all:
		var t0 := Time.get_ticks_usec()
		var wav: AudioStreamWAV = item[1].call()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		total_ms += int(ms)
		var data := wav.data
		var n := data.size() / 2
		var peak := 0
		var sum := 0.0
		var clipped := 0
		for i in n:
			var v := data.decode_s16(i * 2)
			peak = maxi(peak, absi(v))
			if absi(v) >= 31990:
				clipped += 1
			sum += float(v) * v
		var rms := sqrt(sum / maxi(1, n)) / 320.0
		var note := ""
		if peak < 3000:
			note = "  TOO QUIET"
			bad += 1
		elif clipped > n / 200:
			note = "  CLIPPING"
			bad += 1
		print("%-14s %4.2fs  peak %3d%%  rms %4.1f%%  %4d clipped  made in %5.1f ms%s" % [item[0],
			float(n) / Sfx.RATE, peak * 100 / 32000, rms, clipped, ms, note])
		if out != "":
			wav.save_to_wav(out.path_join(item[0] + ".wav"))
	sfx.free()
	print("%d sounds made in %d ms, %d problems" % [all.size(), total_ms, bad])
	quit(1 if bad > 0 else 0)
