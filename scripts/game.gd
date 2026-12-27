class_name Game
extends Node

# Root of the game: owns the session (who is fighting where, in what) and swaps
# between the title, fighter select, stage select and fight screens.

const LEVELS := [["EASY", 0.15], ["NORMAL", 0.5], ["HARD", 1.0]]

# mode: "story" (a ten-fight journey, see story.gd), "2p" (two humans),
# "cpu" (player 1 vs CPU), "watch" (CPU vs CPU), "labours" (Labours),
# "tournament" (Tournament) or "training" (player 1 vs a dummy)
# costumes: which look each side wears (0 = classic, see Looks.COSTUMES)
var session := {"mode": "2p", "ids": ["achilles", "zeus"], "costumes": [0, 0], "stage": "olympus", "level": 0.5, "level_idx": 1}
var screen: Node


func _ready() -> void:
	Controls.setup()
	# A controller plugged in (or paired) later gets its own buttons too.
	Input.joy_connection_changed.connect(_on_pad)
	add_child(Sfx.new())
	add_child(Music.new())
	add_child(Toast.new())
	var touch := Touch.new()
	touch.game = self
	add_child(touch)
	if OS.has_environment("GF_PROFILE"):
		add_child(PerfLog.new())
	if OS.has_environment("GF_PADLOG"):
		for device in Input.get_connected_joypads():
			printerr("PAD %d connected: %s (known layout: %s, guid %s, set up as %s)" % [device, Input.get_joy_name(device),
				Input.is_joy_known(device), Input.get_joy_guid(device), Controls.pad_types[device] if device < Controls.PADS else "-"])
	# Developer hooks for screenshots/tests: jump straight to a screen.
	for key in ["mode", "stage"]:
		if OS.has_environment("GF_" + key.to_upper()):
			session[key] = OS.get_environment("GF_" + key.to_upper())
	if OS.has_environment("GF_P1"):
		session["ids"] = [OS.get_environment("GF_P1"), OS.get_environment("GF_P2")]
	if OS.has_environment("GF_COSTUMES"):
		var cs := OS.get_environment("GF_COSTUMES").split(",")
		session["costumes"] = [int(cs[0]), int(cs[1])]
	if session["mode"] == "labours":
		Labours.begin(session, int(OS.get_environment("GF_LABOUR")) if OS.has_environment("GF_LABOUR") else 0)
	if OS.get_environment("GF_SCREEN") == "chronicle":
		session["pending_chronicle"] = Chronicle.labours(session["ids"][0])
	if session["mode"] == "story":
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		Story.begin(session, rng)
		session["story"]["idx"] = int(OS.get_environment("GF_FIGHT")) if OS.has_environment("GF_FIGHT") else 0
		Story.setup_fight(session)
	goto(OS.get_environment("GF_SCREEN") if OS.has_environment("GF_SCREEN") else "title")


# A method, not a lambda: Godot's Input outlives the scripts, and letting go
# of a lambda then crashes the game as it quits.
func _on_pad(device: int, _connected: bool) -> void:
	Controls.refresh_pad(device)


func _process(_delta: float) -> void:
	if Controls.quit_combo():
		get_tree().quit()


# GF_PADLOG=1 prints each gamepad button and trigger as it's pressed, to find
# out what an unfamiliar controller sends.
func _input(event: InputEvent) -> void:
	if not OS.has_environment("GF_PADLOG"):
		return
	# printerr: written to the log at once, so a killed game loses nothing.
	if event is InputEventJoypadButton and event.pressed:
		printerr("PAD %d button %d (%s)" % [event.device, event.button_index, Input.get_joy_name(event.device)])
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.6:
		printerr("PAD %d axis %d = %.1f" % [event.device, event.axis, event.axis_value])


func goto(name: String) -> void:
	# One line per screen change, so a crash log shows where the game was.
	# (Logged after the screen is added: the fight screen picks a story or labour's fighters as it starts.)
	var s := session
	if name == "fight":
		Analytics.event("fight-%s" % s["mode"])
	elif name == "ending":
		Analytics.event("story-complete")
	if screen != null:
		screen.queue_free()
	match name:
		"select":
			screen = SelectScreen.new()
		"stage":
			screen = StageSelectScreen.new()
		"fight":
			screen = FightScreen.new()
		"versus":
			screen = VersusScreen.new()
		"story_intro", "ending":
			screen = StoryScreen.new()
			screen.set("kind", "ending" if name == "ending" else "intro")
		"labours":
			screen = LaboursScreen.new()
		"tour_select":
			screen = TourSelectScreen.new()
		"tournament":
			screen = TournamentScreen.new()
		"chronicle":
			screen = ChronicleScreen.new()
		"hall":
			screen = HallScreen.new()
		_:
			Progress.announce_outfit()
			screen = TitleScreen.new()
	screen.set("game", self)
	add_child(screen)
	var what := "%s %s" % [s["mode"], name]
	if name in ["fight", "versus"]:
		what += "  %s(%d) vs %s(%d) at %s" % [s["ids"][0], s["costumes"][0], s["ids"][1], s["costumes"][1], s["stage"]]
	print("[game %s] %s" % [Time.get_time_string_from_system(), what])
