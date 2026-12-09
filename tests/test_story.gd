extends SceneTree

# Story mode and soundtrack data checks. Run from the project folder:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_story.gd

var failures := 0


func _initialize() -> void:
	var stages: Array = []
	for s in StageArt.LIST:
		stages.append(s["id"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3

	var complete := true
	var ladders_ok := true
	var tours := true
	var arms_ok := true
	var talks_ok := true
	for id: String in Looks.ORDER:
		var d: Dictionary = Story.DATA.get(id, {})
		for key in ["home", "taunts", "tip", "intro", "rival", "rival_talk", "boss", "boss_talk", "boss_after", "ending_title", "ending"]:
			if not d.has(key):
				complete = false
		if not complete:
			continue
		if d["rival"] == id or d["boss"] == id or d["rival"] == d["boss"] or d["ending"].size() < 3:
			complete = false
		for home in d["home"]:
			if home not in stages:
				complete = false
		# Conversations are 3-4 lines that each fit the versus screen's
		# speech bubble, and the final opponent's last word fits on one line.
		for kind in ["rival_talk", "boss_talk"]:
			var talk: Array = d[kind]
			if talk.size() < 3 or talk.size() > 4:
				talks_ok = false
			for line: String in talk:
				if UI.wrap(line, 28, 400.0).size() > 4:
					talks_ok = false
		if d["boss_after"] == "" or UI.width("%s:  \"%s\"" % ["HIPPOLYTA", d["boss_after"]], 30) > UI.W - 80:
			talks_ok = false

		for run in 20:
			var session := {"ids": [id, "zeus"], "level_idx": 1, "level": 0.5, "stage": "olympus"}
			Story.begin(session, rng)
			var ladder: Array = session["story"]["ladder"]
			var seen := {}
			var places := {}
			for f in ladder:
				seen[f["opp"]] = true
				places[f["stage"]] = true
				if f["opp"] == id or f["stage"] not in stages:
					ladders_ok = false
			if ladder.size() != Story.FIGHTS or seen.size() != Story.FIGHTS:
				ladders_ok = false
			if ladder[8]["opp"] != d["rival"] or ladder[9]["opp"] != d["boss"]:
				ladders_ok = false
			if places.size() < 5:
				tours = false
			# Walk the whole journey: the CPU must get harder, never out of range.
			var last := -9.0
			for i in Story.FIGHTS:
				Story.setup_fight(session)
				if session["level"] < last or session["level"] > 1.0 or Story.talk(session).is_empty() \
						or (Story.after(session) != "") != (i == Story.FIGHTS - 1):
					ladders_ok = false
				last = session["level"]
				if Story.advance(session) != (i == Story.FIGHTS - 1):
					ladders_ok = false

		# Elbows fold the forearm towards the front and knees fold the shin
		# towards the back, in every pose.
		for name: String in Poses.DEFS:
			var pose := Poses.pose(name)
			var j := Rig.solve(pose, Looks.L[id])
			for side in ["f", "b"]:
				var upper: Vector2 = j["el_" + side] - j["sh_" + side]
				var fore: Vector2 = j["hd_" + side] - j["el_" + side]
				var thigh: Vector2 = j["kn_" + side] - j["hp_" + side]
				var shin: Vector2 = j["ft_" + side] - j["kn_" + side]
				if upper.cross(fore) > 0.01 or thigh.cross(shin) < -0.01:
					arms_ok = false
	_expect(complete, "every fighter has a complete story (taunts, tip, intro, rival, final battle, ending)")
	_expect(ladders_ok, "every journey is 10 different opponents, rival 9th, final battle last, getting harder")
	_expect(talks_ok, "the rival and final fights open with a 3-4 line conversation, and every line fits")
	_expect(Story.DATA["medea"]["boss"] == "jason" and Story.DATA["jason"]["boss"] == "medea",
		"Jason and Medea are each other's final battle")
	_expect(tours, "every journey visits at least 5 different arenas")
	_expect(arms_ok, "no pose bends an elbow or a knee the wrong way")

	# Costumes: two per fighter, each named and different from the others,
	# changing only clothes and colors, never what the fighter fights with.
	var costumes_ok := true
	var fixed := ["weapon", "skin", "female", "bulk", "scale", "hair_style", "shield", "quiver"]
	for id: String in Looks.ORDER:
		var list: Array = Looks.COSTUMES.get(id, [])
		if list.size() != Looks.COSTUME_COUNT - 1:
			costumes_ok = false
			continue
		var seen_looks: Array = []
		for c in Looks.COSTUME_COUNT:
			var look := Looks.dress(id, c)
			if look in seen_looks or Looks.costume_name(id, c) == "":
				costumes_ok = false
			seen_looks.append(look)
			for key: String in fixed:
				if look.get(key) != Looks.L[id].get(key):
					costumes_ok = false
			var def := Roster.dressed(id, c)
			if def["look"] != look or def["hp"] != Roster.get_def(id)["hp"] or def["specials"] != Roster.get_def(id)["specials"]:
				costumes_ok = false
	_expect(costumes_ok, "every fighter has 2 named costumes that change the look but not the fighter")
	var dressed_ok := true
	for run in 10:
		var s3 := {"ids": ["medea", "zeus"], "costumes": [2, 0], "level_idx": 1, "level": 0.5, "stage": "olympus"}
		Story.begin(s3, rng)
		for i in Story.FIGHTS:
			Story.setup_fight(s3)
			var f3 := Story.fight(s3)
			if s3["costumes"][0] != 2 or (f3["kind"] != "" and s3["costumes"][1] != 0):
				dressed_ok = false
			Story.advance(s3)
	_expect(dressed_ok, "story mode keeps your costume; the rival and final opponent wear their classic look")

	var session2 := {"ids": ["heracles", "zeus"], "level_idx": 1, "level": 0.5, "stage": "olympus"}
	Story.begin(session2, rng)
	Story.setup_fight(session2)
	var before: float = session2["level"]
	Story.use_continue(session2)
	Story.setup_fight(session2)
	_expect(session2["level"] < before and session2["story"]["continues"] == 1 and session2["story"]["idx"] == 0,
		"a continue replays the same fight a little easier")

	var problems: Array = []
	for id: String in Songs.ALL:
		problems.append_array(Songs.check(id))
	for p in problems:
		printerr("        ", p)
	_expect(problems.is_empty(), "every song's bars and patterns add up")
	var missing := false
	for id in stages + Songs.SCREENS.values():
		if not Songs.ALL.has(id):
			missing = true
	_expect(not missing, "every arena and menu screen has a song")
	var music := Music.new()
	var wav := music.render("victory")
	_expect(wav.data.size() > 20000 and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "the victory fanfare renders and plays once")
	_expect(music.render("title").loop_mode == AudioStreamWAV.LOOP_FORWARD, "the title theme renders as a loop")
	music.free()

	# Banter outside story mode, and each fighter's voice, element and pose.
	var banter_ok := true
	var flavor_ok := true
	for id: String in Looks.ORDER:
		var b: Dictionary = Banter.LINES.get(id, {})
		for key in ["intro", "win", "super", "perfect", "comeback"]:
			if not b.has(key):
				banter_ok = false
		var def := Roster.get_def(id)
		if not Fx.ELEMENTS.has(def["element"]) or not FightScreen.ELEMENT_SFX.has(def["element"]):
			flavor_ok = false
		if not Poses.DEFS.has(def["win"]) or def["voice"] < 0.5 or def["voice"] > 2.0:
			flavor_ok = false
		for other: String in Looks.ORDER:
			var talk := Banter.faceoff(id, other, rng)
			if talk.size() < 2:
				banter_ok = false
			for t in talk:
				# Every face-off line fits its speech bubble in three lines.
				if t[0] not in [0, 1] or UI.wrap(t[1], 30, 340.0).size() > 3 or "{" in t[1]:
					banter_ok = false
			if Banter.win_quote(def, other, rng) == "":
				banter_ok = false
	for p in Banter.PAIRS:
		if not Banter.LINES.has(p[0]) or not Banter.LINES.has(p[1]) or p[0] == p[1]:
			banter_ok = false
	for key: String in Banter.WIN_VS:
		var ids := key.split(">")
		if ids.size() != 2 or not Banter.LINES.has(ids[0]) or not Banter.LINES.has(ids[1]):
			banter_ok = false
	_expect(banter_ok, "every fighter has face-off, win, super, perfect and comeback lines, and matchup lines name real fighters")
	_expect(flavor_ok, "every fighter has a voice, an element with a look and a sound, and a victory pose")

	var sfx := Sfx.new()
	sfx.build_all()
	var names: Array = []
	for item in sfx.recipes():
		names.append(item[0])
	var used: Array = FightScreen.ELEMENT_SFX.values() + FightScreen.PROJ_SFX.values() + FightScreen.STRIKE_SFX.values() + FightScreen.SPLASH_SFX.values()
	used.append_array(["v_hup", "v_hah", "v_yell", "v_hurt", "v_ko", "v_win", "st_round", "st_fight", "st_ko", "st_perfect", "crowd", "charge"])
	var sounds_ok := true
	for n in used:
		if n not in names or (sfx.streams[n] as AudioStreamWAV).data.size() < 400:
			printerr("        missing sound: ", n)
			sounds_ok = false
	_expect(sounds_ok, "every sound the fight screen plays is made")
	var kinds_ok := true
	for d in Roster.all():
		for key: String in d["specials"]:
			var m: Dictionary = d["specials"][key]
			if m.has("proj") and not (FightScreen.PROJ_SFX.has(m["proj"]["kind"]) or FightScreen.STRIKE_SFX.has(m["proj"]["kind"])):
				kinds_ok = false
		if d["super"].has("proj") and not (FightScreen.PROJ_SFX.has(d["super"]["proj"]["kind"]) or FightScreen.STRIKE_SFX.has(d["super"]["proj"]["kind"])):
			kinds_ok = false
	_expect(kinds_ok, "every projectile has its own sound")
	sfx.free()

	if failures == 0:
		print("All tests passed.")
	else:
		print("%d test(s) failed." % failures)
	quit(1 if failures > 0 else 0)


func _expect(condition: bool, description: String) -> void:
	if condition:
		print("  ok    ", description)
	else:
		failures += 1
		printerr("  FAIL  ", description)
