extends SceneTree

# Makes every sound effect in sfx.gd and saves it to assets/sfx/<name>.wav, so
# exported builds load them instead of synthesising them while the game runs.
# Synthesising takes about a quarter of a second of CPU on a Mac and several
# seconds on a Raspberry Pi or in the single-threaded web build, where each
# sound being made freezes the game for that long.
# tools/export.sh runs this before exporting; the .wav files are build output
# and stay out of git. Without them the game falls back to the synth in sfx.gd.
#   godot --headless --path . -s res://tools/bake_sfx.gd

# Plain 16-bit PCM: the files are small (under 1 MB for all of them) and cost
# nothing to decode while mixing.
const IMPORT := """[remap]

importer="wav"
type="AudioStreamWAV"

[params]

compress/mode=0
"""


func _initialize() -> void:
	var dir := ProjectSettings.globalize_path(Sfx.BAKED)
	DirAccess.make_dir_recursive_absolute(dir)
	var sfx := Sfx.new()
	var n := 0
	for item in sfx.recipes():
		var wav: AudioStreamWAV = item[1].call()
		var path := dir.path_join(item[0] + ".wav")
		if wav.save_to_wav(path) != OK:
			push_error("could not write " + path)
			quit(1)
			return
		if not FileAccess.file_exists(path + ".import"):
			var f := FileAccess.open(path + ".import", FileAccess.WRITE)
			f.store_string(IMPORT)
		n += 1
	sfx.free()
	print("baked %d sounds" % n)
	quit()
