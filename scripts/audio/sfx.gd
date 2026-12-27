class_name Sfx
extends Node

# Sound effects synthesised in code, so the project ships no audio files
# and sounds the same on desktop, web and a Raspberry Pi.
#
# Exported builds load every sound pre-made from assets/sfx/ (written by
# tools/bake_sfx.gd during export), so the game never synthesises while it
# runs: on a Raspberry Pi or in the single-threaded web build, making a sound
# freezes the game for as long as it takes. Without the baked files (running
# from the editor) the menu sounds and basic hits are made at start-up and the
# rest one by one over the first frames; a sound asked for before it exists is
# simply skipped.
#
# Voices: one set of grunts, shifted in pitch per fighter (Roster "voice").
# Each side has its own voice channel, so a new grunt cuts off the last one
# instead of piling up.

const RATE := 22050
const BUDGET_USEC := 4000  # time spent making sounds per frame (unbaked only)
const BAKED := "res://assets/sfx"  # pre-made sounds (tools/bake_sfx.gd)

static var inst: Sfx

var streams := {}
var players: Array[AudioStreamPlayer] = []
var voices: Array[AudioStreamPlayer] = []
var next := 0
var rng := RandomNumberGenerator.new()
var _todo: Array = []  # [name, Callable] still to make


static func play(sound: String, volume_db: float = -8.0, pitch: float = 1.0) -> void:
	if inst != null:
		inst._play(sound, volume_db, pitch)


# A fighter's voice: `side` 0 or 1, `pitch` their Roster "voice".
static func voice(side: int, sound: String, pitch: float, volume_db: float = -9.0) -> void:
	if inst == null or not inst.streams.has(sound):
		return
	var p := inst.voices[side]
	p.stream = inst.streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch * inst.rng.randf_range(0.95, 1.05)
	p.play()


func _ready() -> void:
	inst = self
	rng.seed = 7
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for i in 2:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for item in recipes():
		var path := BAKED.path_join(item[0] + ".wav")
		if ResourceLoader.exists(path):
			streams[item[0]] = load(path)
		elif item[0] in ["hit_light", "hit_heavy", "block", "whoosh", "move", "ok", "back", "gong"]:
			streams[item[0]] = item[1].call()
		else:
			_todo.append(item)


func _process(_delta: float) -> void:
	if _todo.is_empty():
		set_process(false)
		return
	var t0 := Time.get_ticks_usec()
	while not _todo.is_empty() and Time.get_ticks_usec() - t0 < BUDGET_USEC:
		var item: Array = _todo.pop_front()
		streams[item[0]] = item[1].call()


# Makes every sound now (for tests and tools).
func build_all() -> void:
	for item in recipes():
		streams[item[0]] = item[1].call()
	_todo.clear()


func _play(sound: String, volume_db: float, pitch: float) -> void:
	if not streams.has(sound):
		return
	var p := players[next]
	next = (next + 1) % players.size()
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch * rng.randf_range(0.94, 1.06)
	p.play()


# Every sound, as [name, how to make it].
func recipes() -> Array:
	return [
		# Menus.
		["move", func() -> AudioStreamWAV: return _tone(0.04, [660.0], 0.25, false)],
		["ok", func() -> AudioStreamWAV: return _sweep(0.1, 660.0, 990.0, 0.3)],
		["back", func() -> AudioStreamWAV: return _sweep(0.1, 440.0, 300.0, 0.3)],
		["gong", func() -> AudioStreamWAV: return _tone(0.7, [196.0, 294.0, 392.0, 588.0], 0.4, false)],
		# Bodies.
		["hit_light", func() -> AudioStreamWAV: return _mix([_thump_s(0.1, 210.0, 0.5, 0.6), _slap_s(0.05, 0.55)])],
		["hit_mid", func() -> AudioStreamWAV: return _mix([_thump_s(0.16, 140.0, 0.7, 0.8), _slap_s(0.07, 0.5)])],
		["hit_heavy", func() -> AudioStreamWAV: return _mix([_thump_s(0.24, 92.0, 0.9, 0.9), _crunch_s(0.13, 0.45)])],
		["hit_throw", func() -> AudioStreamWAV: return _mix([_thump_s(0.4, 58.0, 0.9, 1.0), _rumble_s(0.35, 0.5)])],
		["hit_super", func() -> AudioStreamWAV: return _mix([_thump_s(0.3, 80.0, 0.9, 0.9), _crunch_s(0.14, 0.4), _metal_s(0.5, 330.0, 0.22)])],
		["block", func() -> AudioStreamWAV: return _tone(0.07, [900.0, 1370.0], 0.35, true)],
		["whoosh", func() -> AudioStreamWAV: return _noise_sweep(0.13, 0.22)],
		["jump", func() -> AudioStreamWAV: return _sweep(0.09, 280.0, 560.0, 0.25)],
		["land", func() -> AudioStreamWAV: return _wav(_thump_s(0.08, 70.0, 0.15, 0.5))],
		["ko", func() -> AudioStreamWAV: return _wav(_thump_s(0.7, 55.0, 0.8, 1.0))],
		["super", func() -> AudioStreamWAV: return _sweep(0.55, 180.0, 1100.0, 0.4)],
		# Specials and their elements.
		["proj", func() -> AudioStreamWAV: return _sweep(0.2, 980.0, 260.0, 0.3)],
		["zap", func() -> AudioStreamWAV: return _sweep(0.28, 1500.0, 120.0, 0.4)],
		["thunder", func() -> AudioStreamWAV: return _mix([_crack_s(0.06, 0.8), _rumble_s(1.0, 0.75)])],
		["thunder_small", func() -> AudioStreamWAV: return _mix([_crack_s(0.05, 0.55), _rumble_s(0.35, 0.45), _sweep_s(0.22, 1500.0, 200.0, 0.25)])],
		["wave", func() -> AudioStreamWAV: return _wav(_wash_s(0.8, 0.6, 0.35))],
		["splash", func() -> AudioStreamWAV: return _wav(_wash_s(0.28, 0.55, 0.12))],
		["ghost", func() -> AudioStreamWAV: return _wav(_ghost_s(0.7, 0.4))],
		["fire", func() -> AudioStreamWAV: return _mix([_whoomph_s(0.6, 0.6), _crackle_s(0.6, 0.35)])],
		["crackle", func() -> AudioStreamWAV: return _mix([_whoomph_s(0.25, 0.4), _crackle_s(0.3, 0.45)])],
		["twang", func() -> AudioStreamWAV: return _mix([_pluck_s(0.4, 196.0, 0.6), _noise_s(0.08, 0.25, 0.5)])],
		["chime", func() -> AudioStreamWAV: return _wav(_chime_s(0.7, [1568.0, 2093.0, 2637.0, 3136.0], 0.05, 0.3))],
		["metal", func() -> AudioStreamWAV: return _mix([_metal_s(0.45, 420.0, 0.35), _slap_s(0.04, 0.4)])],
		["rumble", func() -> AudioStreamWAV: return _wav(_rumble_s(0.7, 0.8))],
		["grind", func() -> AudioStreamWAV: return _mix([_grind_s(0.55, 0.55), _thump_s(0.3, 50.0, 0.2, 0.35)])],
		["bloop", func() -> AudioStreamWAV: return _wav(_bloop_s(0.18, 300.0, 900.0, 0.4))],
		["glass", func() -> AudioStreamWAV: return _mix([_noise_s(0.12, 0.45, 0.9), _chime_s(0.35, [2600.0, 3300.0, 3900.0], 0.02, 0.18)])],
		["spit", func() -> AudioStreamWAV: return _wav(_noise_s(0.12, 0.5, 0.55))],
		["spin", func() -> AudioStreamWAV: return _wav(_whirr_s(0.45, 22.0, 0.4))],
		["charge", func() -> AudioStreamWAV: return _wav(_charge_s(0.4, 0.3))],
		["wind", func() -> AudioStreamWAV: return _noise_sweep(0.35, 0.3)],
		# A crow's harsh caw, twice (the Stymphalian birds).
		["caw", func() -> AudioStreamWAV: return _mix([_voice_s(0.5, [620.0, 700.0, 430.0, 640.0, 700.0, 420.0], [1300.0, 2500.0], [900.0, 1800.0], 0.5, 0.55)])],
		# A hamster on a mission.
		["squeak", func() -> AudioStreamWAV: return _mix([_voice_s(0.42, [900.0, 1500.0, 1000.0, 1650.0, 1100.0, 1700.0, 1300.0], [1800.0, 3200.0], [2200.0, 3600.0], 0.45, 0.08)])],
		# A gadfly with a grudge.
		["buzz", func() -> AudioStreamWAV: return _mix([_voice_s(0.5, [170.0, 205.0, 180.0, 230.0, 190.0], [900.0, 1300.0], [2200.0, 2600.0], 0.45, 0.25)])],
		# A cow with something to say (the Augean Stables).
		["moo", func() -> AudioStreamWAV: return _mix([_voice_s(0.95, [118.0, 150.0, 165.0, 158.0, 150.0, 104.0], [300.0, 520.0, 420.0], [800.0, 1050.0, 760.0], 0.55, 0.12)])],
		# A whinny (the mares of Diomedes).
		["neigh", func() -> AudioStreamWAV: return _mix([_voice_s(0.85, [640.0, 1100.0, 880.0, 1040.0, 800.0, 940.0, 690.0, 780.0, 460.0], [1100.0, 2600.0], [900.0, 1900.0], 0.5, 0.4)])],
		# A beast's roar: a growled voice over a rumble (pitched per beast when used as a voice).
		["roar", func() -> AudioStreamWAV: return _mix([_voice_s(0.9, [110.0, 140.0, 80.0], [420.0, 760.0], [300.0, 520.0], 0.7, 0.6), _rumble_s(0.9, 0.45)])],
		# Voices (pitched per fighter when played).
		["v_hup", func() -> AudioStreamWAV: return _wav(_voice_s(0.13, [150.0, 118.0], [600.0, 1000.0], [600.0, 1000.0], 0.55, 0.1))],
		["v_hah", func() -> AudioStreamWAV: return _wav(_voice_s(0.22, [135.0, 170.0, 128.0], [750.0, 1200.0], [700.0, 1150.0], 0.6, 0.18))],
		["v_yell", func() -> AudioStreamWAV: return _wav(_voice_s(0.55, [140.0, 185.0, 175.0], [800.0, 1300.0], [760.0, 1250.0], 0.6, 0.12))],
		["v_hurt", func() -> AudioStreamWAV: return _wav(_voice_s(0.25, [185.0, 110.0], [550.0, 900.0], [480.0, 820.0], 0.55, 0.3))],
		["v_ko", func() -> AudioStreamWAV: return _wav(_voice_s(1.0, [210.0, 150.0, 70.0], [780.0, 1250.0], [450.0, 800.0], 0.55, 0.22))],
		["v_win", func() -> AudioStreamWAV: return _wav(_laugh_s(0.55, 0.55))],
		# Announcer stingers and the crowd.
		["st_round", func() -> AudioStreamWAV: return _wav(_brass_s(0.75, [[0.0, [196.0, 294.0, 392.0]], [0.22, [220.0, 330.0, 440.0]]], 0.4))],
		["st_fight", func() -> AudioStreamWAV: return _mix([_brass_s(0.8, [[0.0, [262.0, 330.0, 392.0, 523.0]]], 0.4), _thump_s(0.35, 70.0, 0.9, 0.7), _crack_s(0.05, 0.3)])],
		["st_ko", func() -> AudioStreamWAV: return _mix([_brass_s(1.0, [[0.0, [392.0, 494.0, 587.0]], [0.18, [349.0, 440.0, 523.0]], [0.36, [196.0, 247.0, 294.0, 392.0]]], 0.38), _rumble_s(0.8, 0.4)])],
		["st_perfect", func() -> AudioStreamWAV: return _wav(_chime_s(0.9, [1047.0, 1319.0, 1568.0, 2093.0], 0.09, 0.4))],
		["crowd", func() -> AudioStreamWAV: return _wav(_crowd_s(2.2, 0.6))],
	]


# --- building blocks ------------------------------------------------------
# The *_s functions return raw samples (-1..1) so they can be layered with
# _mix(); _wav() turns samples into a playable stream.

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _mix(parts: Array) -> AudioStreamWAV:
	var n := 0
	for p: PackedFloat32Array in parts:
		n = maxi(n, p.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for p: PackedFloat32Array in parts:
		for i in p.size():
			out[i] += p[i]
	# Soft-limit so layered sounds don't clip.
	for i in n:
		out[i] = tanh(out[i] * 1.1)
	return _wav(out)


func _buf(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


# A resonant filter (Chamberlin state-variable), stepped a sample at a time.
# `q` is damping: small = ringing, 1.4 = gentle.
class Svf:
	var low := 0.0
	var band := 0.0
	var f := 0.1
	var q := 1.0

	func _init(cutoff: float, damping: float) -> void:
		cut(cutoff)
		q = damping

	func cut(hz: float) -> void:
		f = 2.0 * sin(PI * clampf(hz, 20.0, RATE / 6.0) / RATE)

	func step(x: float) -> void:
		low += f * band
		var high := x - low - q * band
		band += f * high


# A low sine that drops in pitch, plus a burst of filtered noise: punches.
func _thump_s(dur: float, freq: float, noise: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		var env := pow(1.0 - u, 2.2)
		phase += TAU * freq * (1.0 - 0.5 * u) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35)
		out[i] = (sin(phase) * 0.8 + lp * noise * pow(1.0 - u, 4.0)) * env * gain
	return out


# A bright, very short noise burst: skin on skin.
func _slap_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var hp := 0.0
	var prev := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		var x := rng.randf_range(-1.0, 1.0)
		hp = 0.7 * (hp + x - prev)
		prev = x
		out[i] = hp * pow(1.0 - u, 3.0) * gain
	return out


# Coarse, sample-and-held noise: bones and armour.
func _crunch_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var held := 0.0
	for i in out.size():
		var u := float(i) / out.size()
		if i % (5 + int(u * 8.0)) == 0:
			held = rng.randf_range(-1.0, 1.0)
		out[i] = held * pow(1.0 - u, 2.0) * gain
	return out


# The sharp front of a lightning strike.
func _crack_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	for i in out.size():
		var u := float(i) / out.size()
		out[i] = rng.randf_range(-1.0, 1.0) * pow(1.0 - u, 1.5) * gain
	return out


# Deep, rolling low noise: thunder tails, boulders, earthquakes.
func _rumble_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var f := Svf.new(140.0, 0.9)
	var f2 := Svf.new(70.0, 1.2)
	for i in n:
		var u := float(i) / n
		f.step(rng.randf_range(-1.0, 1.0))
		f2.step(f.low)
		var roll := 0.65 + 0.35 * sin(u * 23.0 + sin(u * 7.0) * 3.0)
		out[i] = f2.low * 3.2 * roll * minf(1.0, u * 30.0) * pow(1.0 - u, 1.6) * gain
	return out


# A wave crashing: noise swelling up then washing away.
func _wash_s(dur: float, gain: float, peak: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var f := Svf.new(400.0, 1.0)
	for i in n:
		var u := float(i) / n
		var env := u / peak if u < peak else pow(1.0 - (u - peak) / (1.0 - peak), 1.8)
		f.cut(300.0 + 2600.0 * env)
		f.step(rng.randf_range(-1.0, 1.0))
		out[i] = (f.low + f.band * 0.4) * env * gain
	return out


# An eerie falling wail with a breath of noise: souls and the dead.
func _ghost_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var p1 := 0.0
	var p2 := 0.0
	var f := Svf.new(900.0, 0.3)
	for i in n:
		var u := float(i) / n
		var hz := lerpf(620.0, 300.0, u) * (1.0 + 0.03 * sin(u * 60.0))
		p1 += TAU * hz / RATE
		p2 += TAU * hz * 1.012 / RATE
		f.step(rng.randf_range(-1.0, 1.0))
		var env := sin(PI * minf(1.0, u * 3.0) * 0.5) * pow(1.0 - u, 1.2)
		out[i] = ((sin(p1) + sin(p2)) * 0.4 + f.band * 0.35) * env * gain
	return out


# The soft whoomph of flames catching.
func _whoomph_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var f := Svf.new(200.0, 1.1)
	for i in n:
		var u := float(i) / n
		f.cut(150.0 + 900.0 * sin(PI * minf(1.0, u * 2.5)))
		f.step(rng.randf_range(-1.0, 1.0))
		out[i] = f.low * 1.6 * minf(1.0, u * 12.0) * pow(1.0 - u, 1.4) * gain
	return out


# Sparse pops: fire crackling.
func _crackle_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var pop := 0.0
	for i in n:
		var u := float(i) / n
		if rng.randf() < 0.004:
			pop = rng.randf_range(0.5, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		out[i] = pop * rng.randf_range(0.3, 1.0) * (1.0 - u) * gain
		pop *= 0.8
	return out


# A plucked string (Karplus-Strong): bowstrings.
func _pluck_s(dur: float, freq: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var period := int(RATE / freq)
	var ring := PackedFloat32Array()
	ring.resize(period)
	for k in period:
		ring[k] = rng.randf_range(-1.0, 1.0)
	for i in out.size():
		var k := i % period
		var nk := (i + 1) % period
		var v := ring[k]
		ring[k] = (v + ring[nk]) * 0.497
		out[i] = v * gain
	return out


# Short band of noise; `bright` 0..1 sets how hissy.
func _noise_s(dur: float, gain: float, bright: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var f := Svf.new(600.0 + 3000.0 * bright, 0.7)
	for i in out.size():
		var u := float(i) / out.size()
		f.step(rng.randf_range(-1.0, 1.0))
		out[i] = f.band * 1.4 * pow(1.0 - u, 2.0) * gain
	return out


# Bell-like high tones, each starting `stagger` seconds after the last.
func _chime_s(dur: float, freqs: Array, stagger: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	for k in freqs.size():
		var start := int(k * stagger * RATE)
		var f: float = freqs[k]
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env := exp(-t * 5.0)
			out[i] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.76 * t) * exp(-t * 12.0)) * env * gain / freqs.size() * 2.0
	return out


# Inharmonic partials ringing out: struck bronze.
func _metal_s(dur: float, freq: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var ratios := [1.0, 2.32, 3.95, 5.41, 6.8]
	for i in out.size():
		var t := float(i) / RATE
		var s := 0.0
		for k in ratios.size():
			s += sin(TAU * freq * ratios[k] * t) * exp(-t * (4.0 + k * 3.0)) / (k + 1.0)
		out[i] = s * gain
	return out


# Stone scraping on stone.
func _grind_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var f := Svf.new(420.0, 0.5)
	var jag := 1.0
	for i in n:
		var u := float(i) / n
		if i % 300 == 0:
			jag = rng.randf_range(0.3, 1.0)
		f.step(rng.randf_range(-1.0, 1.0))
		out[i] = f.band * 1.8 * jag * sin(PI * u) * gain
	return out


# A rising, wobbling bubble: potions, apples, magic.
func _bloop_s(dur: float, f0: float, f1: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * lerpf(f0, f1, u * u) * (1.0 + 0.08 * sin(u * 80.0)) / RATE
		out[i] = sin(phase) * sin(PI * u) * gain
	return out


# Something spinning through the air.
func _whirr_s(dur: float, rate_hz: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var f := Svf.new(900.0, 0.6)
	for i in n:
		var u := float(i) / n
		f.step(rng.randf_range(-1.0, 1.0))
		var am := 0.5 + 0.5 * sin(TAU * rate_hz * i / RATE)
		out[i] = f.band * 1.5 * am * sin(PI * u) * gain
	return out


# A rising, trembling tone: something about to strike from below or above.
func _charge_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * lerpf(200.0, 700.0, u) / RATE
		var trem := 0.6 + 0.4 * sin(u * 90.0)
		out[i] = (sin(phase) + 0.4 * signf(sin(phase * 0.5))) * 0.5 * trem * u * gain
	return out


func _sweep_s(dur: float, f0: float, f1: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var phase := 0.0
	for i in n:
		var u := float(i) / n
		phase += TAU * lerpf(f0, f1, u) / RATE
		out[i] = (sin(phase) + 0.3 * sin(phase * 2.0)) * sin(PI * minf(1.0, u * 6.0) * 0.5) * (1.0 - u) * gain
	return out


# A cartoon voice: a buzzy pulse at a gliding pitch, shaped by two vowel
# formants that glide from `fa` to `fb`, plus some breath.
# `pitch` is a list of points the pitch passes through over the sound.
func _voice_s(dur: float, pitch: Array, fa: Array, fb: Array, gain: float, breath: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var f1 := Svf.new(fa[0], 0.25)
	var f2 := Svf.new(fa[1], 0.3)
	var phase := 0.0
	var segs := pitch.size() - 1
	for i in n:
		var u := float(i) / n
		var s := minf(u * segs, segs - 0.0001)
		var hz: float = lerpf(pitch[int(s)], pitch[int(s) + 1], s - int(s))
		hz *= 1.0 + 0.015 * sin(u * dur * 35.0)
		phase = fposmod(phase + hz / RATE, 1.0)
		var src := (1.0 - 2.0 * phase) * 0.7 + rng.randf_range(-1.0, 1.0) * breath
		f1.cut(lerpf(fa[0], fb[0], u))
		f2.cut(lerpf(fa[1], fb[1], u))
		f1.step(src)
		f2.step(src)
		var env := minf(1.0, u * dur * 60.0) * pow(1.0 - u, 0.8)
		out[i] = (f1.band * 0.9 + f2.band * 0.5) * env * gain
	return out


# "Ha-ha-HA!": three voiced bursts, the last one highest.
func _laugh_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var parts := [[0.0, 0.28, 150.0], [0.3, 0.58, 155.0], [0.6, 1.0, 185.0]]
	for p in parts:
		var a := int(p[0] * n)
		var b := int(p[1] * n)
		var syl := _voice_s(float(b - a) / RATE, [p[2], p[2] * 0.85], [800.0, 1250.0], [700.0, 1150.0], gain, 0.35)
		for i in syl.size():
			if a + i < n:
				out[a + i] += syl[i]
	return out


# Brassy chord stabs: [[start seconds, [freqs]], ...].
func _brass_s(dur: float, stabs: Array, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	for k in stabs.size():
		var start := int(stabs[k][0] * RATE)
		var end := int(stabs[k + 1][0] * RATE) if k + 1 < stabs.size() else n
		var freqs: Array = stabs[k][1]
		var last := k == stabs.size() - 1
		var f := Svf.new(400.0, 0.9)
		var phases := []
		phases.resize(freqs.size())
		phases.fill(0.0)
		for i in range(start, end):
			var t := float(i - start) / RATE
			var len_t := float(end - start) / RATE
			var s := 0.0
			for j in freqs.size():
				phases[j] = fposmod(phases[j] + freqs[j] * (1.0 + 0.002 * j) / RATE, 1.0)
				s += 1.0 - 2.0 * phases[j]
			s /= freqs.size()
			f.cut(500.0 + 2500.0 * exp(-t * 6.0) + 300.0)
			f.step(s)
			var env := minf(1.0, t * 60.0) * (pow(1.0 - t / len_t, 1.3) if last else minf(1.0, (len_t - t) * 40.0) * 0.9)
			out[i] = f.low * env * gain * 2.2
	return out


# A stadium cheering: a swelling roar plus a patter of clapping.
func _crowd_s(dur: float, gain: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var roar := [Svf.new(500.0, 0.6), Svf.new(900.0, 0.6), Svf.new(1500.0, 0.7)]
	var clap := 0.0
	for i in n:
		var u := float(i) / n
		var env := minf(1.0, u * 5.0) * pow(1.0 - u, 1.3)
		var s := 0.0
		for k in roar.size():
			var fk: Svf = roar[k]
			fk.cut([500.0, 900.0, 1500.0][k] * (1.0 + 0.15 * sin(u * 9.0 + k * 2.0)))
			fk.step(rng.randf_range(-1.0, 1.0))
			s += fk.band
		if rng.randf() < 0.012 * env:
			clap = rng.randf_range(0.4, 1.0)
		var c := clap * rng.randf_range(-1.0, 1.0)
		clap *= 0.86
		out[i] = (s * 0.55 + c * 0.6) * env * gain
	return out


# --- the original simple voices (still used for menus) ---------------------

func _tone(dur: float, freqs: Array, gain: float, square: bool) -> AudioStreamWAV:
	var out := _buf(dur)
	var n := out.size()
	for i in n:
		var u := float(i) / n
		var s := 0.0
		for f in freqs:
			var v := sin(TAU * f * i / RATE)
			s += signf(v) * 0.6 if square else v
		out[i] = s / freqs.size() * pow(1.0 - u, 2.0) * gain
	return _wav(out)


func _sweep(dur: float, f0: float, f1: float, gain: float) -> AudioStreamWAV:
	return _wav(_sweep_s(dur, f0, f1, gain))


func _noise_sweep(dur: float, gain: float) -> AudioStreamWAV:
	var out := _buf(dur)
	var n := out.size()
	var lp := 0.0
	for i in n:
		var u := float(i) / n
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.08 + 0.3 * u)
		out[i] = lp * sin(PI * u) * gain
	return _wav(out)
