extends SceneTree

# Story mode and soundtrack data checks. Run from the project folder:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/test_story.gd

var failures := 0


func _initialize() -> void:
	# Never touch the player's own save.
	Progress.path = "user://test_progress.cfg"
	Progress.reset()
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
	used.append_array(["v_hup", "v_hah", "v_yell", "v_hurt", "v_ko", "v_win", "st_round", "st_fight", "st_ko", "st_perfect", "crowd", "charge", "roar", "neigh", "moo", "squeak"])
	var sounds_ok := true
	for n in used:
		if n not in names or (sfx.streams[n] as AudioStreamWAV).data.size() < 400:
			printerr("        missing sound: ", n)
			sounds_ok = false
	_expect(sounds_ok, "every sound the fight screen plays is made")
	var kinds_ok := true
	for d in Roster.all() + (Beasts.IDS + Guests.IDS).map(func(id: String) -> Dictionary: return Roster.get_def(id)):
		for key: String in d["specials"]:
			var m: Dictionary = d["specials"][key]
			if m.has("proj") and not (FightScreen.PROJ_SFX.has(m["proj"]["kind"]) or FightScreen.STRIKE_SFX.has(m["proj"]["kind"])):
				kinds_ok = false
		if d["super"].has("proj") and not (FightScreen.PROJ_SFX.has(d["super"]["proj"]["kind"]) or FightScreen.STRIKE_SFX.has(d["super"]["proj"]["kind"])):
			kinds_ok = false
	_expect(kinds_ok, "every projectile has its own sound")
	sfx.free()

	_unlocks(stages)
	_guests()
	_labours(stages)
	_tournaments()
	_chronicles()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))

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


func _unlocks(stages: Array) -> void:
	Progress.reset()
	var locked := not Progress.fighter_unlocked("persephone") and not Progress.fighter_unlocked("kronos") \
		and Progress.fighter_unlocked("zeus") and not Progress.costume_unlocked("zeus", Progress.GILDED)
	_expect(locked, "a new save has Persephone, Kronos and the earned outfits locked")
	var rng := RandomNumberGenerator.new()
	var hidden := true
	for run in 20:
		var session := {"ids": ["zeus", "hades"], "level_idx": 1, "level": 0.5, "stage": "olympus"}
		Story.begin(session, rng)
		for f in session["story"]["ladder"].slice(0, Story.FIGHTS - 2):
			if f["opp"] in Progress.SECRET:
				hidden = false
	_expect(hidden, "locked fighters don't turn up along someone else's journey")
	Progress.record_story("zeus")
	_expect(Progress.fighter_unlocked("persephone") and Progress.costume_unlocked("zeus", Progress.GILDED)
		and not Progress.costume_unlocked("hades", Progress.GILDED), "finishing a journey unlocks Persephone and that fighter's gold outfit")
	_expect(Progress.news.size() == 1 and Progress.new_outfit == ["zeus", Progress.GILDED], "...and both are announced")
	_expect(Reward.claim("hades") == null and Reward.claim("zeus").costume == Progress.GILDED and Reward.claim("zeus") == null, "...the outfit once, on the fighter who earned it")
	_expect(Progress.challenger("medusa", "hades") == "" and Progress.challenger("medusa", "athena", true) == "perseus",
		"Perseus storms in at the end of Medusa's journey, not before")
	_expect(not Progress.fighter_unlocked("perseus"), "Perseus stays locked until Medusa's journey is done")
	Progress.record_story("medusa")
	_expect(not Progress.fighter_unlocked("perseus") and Progress.challenger("medusa", "hades") == "perseus"
		and Progress.challenger("zeus", "hades", true) == "", "after Medusa's journey Perseus comes looking for her, still locked")
	Progress.record_challenger("perseus")
	Progress.load_data()
	_expect(Progress.fighter_unlocked("perseus") and Progress.challenger("medusa", "athena", true) == "", "beating Perseus unlocks him for good")
	_expect(Progress.challenger("jason", "hades") == "" and Progress.challenger("jason", "zeus") == "hera" and not Progress.fighter_unlocked("hera"),
		"beating Zeus brings Hera into the arena, still locked")
	Progress.record_challenger("hera")
	Progress.load_data()
	_expect(Progress.fighter_unlocked("hera") and Progress.challenger("jason", "zeus") == "", "beating Hera unlocks her for good, and she stops barging in")
	Progress.record_champion("hades")
	_expect(Progress.costume_unlocked("hades", Progress.MARBLE), "winning a tournament carves that fighter in marble")
	_expect(Progress.new_outfit == ["hades", Progress.MARBLE], "...and shows it off")
	Progress.announce_outfit()
	_expect(Progress.new_outfit.is_empty() and "MARBLE" in Progress.news.back(), "...or a notice does, when nobody saw it")
	Progress.record_champion("hades")
	_expect(Progress.new_outfit.is_empty(), "winning again unlocks nothing new")
	var opens := true
	for k in 12:
		if not Progress.labour_open(k) or (k < 11 and Progress.labour_open(k + 1)):
			opens = false
		Progress.record_labour(k)
	_expect(opens, "each labour opens once the one before it is done")
	_expect(Progress.labour_open(Labours.TITAN) and not Progress.fighter_unlocked("kronos"), "all twelve labours wake the Titan")
	Progress.record_labour(Labours.TITAN)
	_expect(Progress.fighter_unlocked("kronos"), "beating the Titan unlocks Kronos")
	Progress.record_champion(Guests.IDS[0])
	_expect(Progress.new_outfit.is_empty(), "a guest champion isn't promised an outfit they don't have")
	Progress.save()
	Progress.load_data()
	_expect(Progress.fighter_unlocked("kronos") and Progress.d()["story"].get("zeus", 0) == 1, "progress is saved and loaded back")
	var looks_ok := true
	for id: String in Looks.ORDER:
		for c in range(Looks.COSTUME_COUNT, Looks.ALL_COSTUMES):
			var look := Looks.dress(id, c)
			if look == Looks.L[id] or look["weapon"] != Looks.L[id]["weapon"] or Looks.costume_name(id, c) == "":
				looks_ok = false
	_expect(looks_ok, "every fighter has an Olympian Gold and a Marble Statue outfit")
	for id: String in Progress.SECRET:
		_expect(Story.DATA.has(id) and Banter.LINES.has(id) and Chronicle.EPITHETS.has(id), "%s has a story, banter and an epithet" % id)
	Progress.reset()


func _labours(stages: Array) -> void:
	var ok := true
	var fits := true
	var rule_keys := ["wins", "seconds", "time_loser", "dmg_in", "special_in", "regen", "hp", "meter_gain", "no_jump",
		"hazard", "hazard_every", "flood", "gods", "second_wind"]
	stages = stages + StageArt.LABOUR_ONLY.map(func(s: Dictionary) -> String: return s["id"])
	var songs_ok := true
	for s: Dictionary in StageArt.all():
		songs_ok = songs_ok and Songs.ALL.has(StageArt.song(s["id"]))
	_expect(songs_ok, "every arena has music, the labours' own ones too")
	_expect(Labours.LIST.size() == 13, "twelve labours and the Titan")
	for k in Labours.LIST.size():
		var l: Dictionary = Labours.LIST[k]
		if l["stage"] not in stages or l.get("deed", "") == "":
			ok = false
		if l["opp"] not in Looks.ORDER and not Roster.is_beast(l["opp"]):
			ok = false
		for key: String in l["rules"]:
			if key not in rule_keys:
				ok = false
		if l["rules"].has("hazard") and not Arena.HAZARD_WARN.has(l["rules"]["hazard"]):
			ok = false
		if UI.wrap(l["story"], 26, 660.0).size() > 4 or UI.wrap(l["goal"], 26, 660.0).size() > 3 or UI.width(String(l["name"]).to_upper(), 28) > 330.0:
			fits = false
	_expect(ok, "every labour has a real opponent, arena, deed and rules")
	var talk_ok := true
	for l: Dictionary in Labours.LIST:
		for ex: Array in l.get("talk", []):
			for line: Array in ex:
				if line.size() != 2 or int(line[0]) not in [0, 1] or String(line[1]) == "":
					talk_ok = false
	_expect(talk_ok and Labours.LIST[2].has("talk"), "a labour's scripted face-off is well formed (Artemis has words for you)")
	_expect(fits, "every labour's name, story and twist fit the labours screen")
	Progress.reset()
	var session := {"ids": ["achilles", "zeus"], "costumes": [1, 0], "level_idx": 1, "level": 0.5, "stage": "olympus"}
	Labours.begin(session, 7)
	Labours.setup_fight(session)
	_expect(session["ids"] == ["achilles", "diomedes"] and session["costumes"][0] == 1 and session["stage"] == "thrace", "a labour sets up its own fight")
	Labours.won(session)
	_expect(7 in Progress.d()["labours"], "winning it completes the labour")
	var hind := Labours.opp_def({"labour": {"idx": 2}}, Roster.get_def("artemis"))
	_expect(hind["walk"] > Roster.get_def("artemis")["walk"], "the golden hind is faster than Artemis usually is")
	Progress.reset()


# Guests appear only once invited, and wrong codes invite nobody.
func _guests() -> void:
	Progress.reset()
	_expect(Progress.guests().is_empty() and Cheats.try_code("zeus") == "" and Cheats.try_code("") == "" and Progress.guests().is_empty(), "guests stay away until a real code is typed")
	var ok := Cheats.GUEST.values().all(func(id: String) -> bool: return id in Guests.IDS)
	for id: String in Guests.IDS:
		Progress.invite(id)
		ok = ok and Progress.fighter_unlocked(id) and id in Progress.guests()
		var L: Dictionary = Banter._lines(id)
		for key in ["intro", "win", "super", "perfect", "comeback"]:
			ok = ok and L.has(key)
		for c in Looks.ALL_COSTUMES:
			ok = ok and Progress.costume_unlocked(id, c) == (c < Looks.outfits(id))
		for c in Looks.outfits(id):
			ok = ok and Looks.costume_name(id, c) != "" and Looks.dress(id, c).get("weapon") == Guests.LOOKS[id].get("weapon")
	Progress.load_data()
	_expect(ok and Progress.guests() == Guests.IDS, "an invited guest has lines and outfits, and is remembered")
	Progress.reset()


func _tournaments() -> void:
	var ok := true
	for n in range(Tournament.MIN, Tournament.MAX + 1) + [16]:
		var entrants := []
		for k in n:
			entrants.append({"name": "E%d" % k, "cpu": k > 0, "id": Looks.ORDER[k], "costume": 0})
		var session := {"tournament": Tournament.make(entrants)}
		var t: Dictionary = session["tournament"]
		var fights := 0
		while true:
			var rm := Tournament.next_match(t)
			if rm.is_empty():
				break
			Tournament.start_match(session, rm)
			# The human (entrant 0) is always on the left.
			var sides: Array = t["sides"]
			if (sides[0] == 0 or sides[1] == 0) and sides[0] != 0:
				ok = false
			Tournament.record(session, fights % 2)
			fights += 1
			if fights > 20:
				break
		var champ := Tournament.champion(t)
		if fights != n - 1 or champ < 0:
			ok = false
		var beaten := 0
		for list: Array in t["beaten"]:
			beaten += list.size()
		if beaten != n - 1:
			ok = false
	_expect(ok, "every bracket of 3 to 8 (and 16) plays n-1 matches to one champion, byes and all, with a lone human on the left")
	# A 16 field: your entrants, then CPU fighters nobody has yet.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mine := [{"name": "Player 1", "cpu": false, "id": "zeus", "costume": 1, "pad": 0},
		{"name": "", "cpu": true, "id": "hades", "costume": 0, "pad": -1},
		{"name": "Player 2", "cpu": false, "id": "ares", "costume": 0, "pad": 1},
		{"name": "", "cpu": true, "id": "nemean_lion", "costume": 0, "pad": -1}]
	var pool: Array = Looks.ORDER + Beasts.IDS
	var full := Tournament.field(mine, 16, pool, rng)
	var ids := {}
	var names := {}
	var beasts_plain := true
	for e: Dictionary in full:
		ids[e["id"]] = true
		names[e["name"]] = true
		if Roster.is_beast(e["id"]) and e["costume"] != 0:
			beasts_plain = false
	_expect(full.size() == 16 and ids.size() == 16 and names.size() == 16,
		"a 16 tournament fills up with 12 CPU fighters nobody has, every name different")
	_expect(not full[0]["cpu"] and not full[1]["cpu"] and full[2]["cpu"], "humans are the top seeds")
	_expect(beasts_plain, "beasts always wear their own hide (no outfits)")
	var big := Tournament.make(full)
	var half := [-1, -1]
	for m in big["rounds"][0].size():
		for k in 2:
			if big["rounds"][0][m][k] < 2:
				half[big["rounds"][0][m][k]] = m / 4
	_expect(half[0] != half[1], "the two humans start in opposite halves of a 16 bracket")
	var few := Tournament.field([{"name": "", "cpu": true, "id": "zeus", "costume": 0, "pad": -1}], 8, ["zeus", "ares"], rng)
	var few_names := {}
	for e: Dictionary in few:
		few_names[e["name"]] = true
	_expect(few.size() == 8 and few_names.size() == 8 and few_names.has("Zeus IV"),
		"with too few fighters to go round, repeats are numbered (Zeus II, III, IV)")
	var beast_mirror := {"tournament": Tournament.make([{"name": "Cerberus", "cpu": true, "id": "cerberus", "costume": 0},
		{"name": "Cerberus II", "cpu": true, "id": "cerberus", "costume": 0}])}
	Tournament.start_match(beast_mirror, Tournament.next_match(beast_mirror["tournament"]))
	_expect(beast_mirror["costumes"] == [0, 0], "a beast mirror match doesn't try to dress a beast")
	var mirror := {"tournament": Tournament.make([{"name": "A", "cpu": false, "id": "zeus", "costume": 0},
		{"name": "B", "cpu": true, "id": "zeus", "costume": 0}])}
	Tournament.start_match(mirror, Tournament.next_match(mirror["tournament"]))
	_expect(mirror["costumes"][0] != mirror["costumes"][1], "a mirror match in a tournament puts the two in different outfits")
	# Everyone keeps their own controller: player 2 (pad 1) on the right,
	# player 1 (pad 0) on the left, players 3 and 4 on their own pads.
	var people := [{"name": "Player 1", "cpu": false, "id": "zeus", "costume": 4, "pad": 0},
		{"name": "Player 2", "cpu": false, "id": "ares", "costume": 1, "pad": 1},
		{"name": "Player 3", "cpu": false, "id": "hades", "costume": 0, "pad": 2},
		{"name": "Hera", "cpu": true, "id": "hera", "costume": 2, "pad": -1}]
	var cases := [[1, 3, [3, 1], [0, 1]], [0, 1, [0, 1], [0, 1]], [2, 1, [2, 1], [2, 1]],
		[1, 2, [2, 1], [2, 1]], [3, 0, [0, 3], [0, 1]], [2, 3, [2, 3], [2, 1]]]
	var seats_ok := true
	for c: Array in cases:
		var t2 := {"entrants": people, "rounds": [[[c[0], c[1], -1]]], "current": [-1, -1], "sides": [-1, -1], "beaten": [[], [], [], []]}
		var s2 := {"tournament": t2}
		Tournament.start_match(s2, [0, 0])
		if t2["sides"] != c[2] or s2["seats"] != c[3]:
			seats_ok = false
			printerr("    %s vs %s: sides %s seats %s" % [c[0], c[1], t2["sides"], s2["seats"]])
	_expect(seats_ok, "tournament humans fight on their own controller's side (P2 right, P1 left, P3/P4 on their pads)")
	var t3 := {"entrants": people, "rounds": [[[0, 3, -1]]], "current": [-1, -1], "sides": [-1, -1], "beaten": [[], [], [], []]}
	var s3 := {"tournament": t3}
	Tournament.start_match(s3, [0, 0])
	_expect(s3["costumes"] == [4, 2], "each entrant's chosen outfit goes into the fight")
	var hu := {"cpu": false}
	var cp := {"cpu": true}
	_expect(Tournament.assign_pads([hu, cp, hu, hu, hu]) == [0, -1, 1, 2, 3] and Tournament.assign_pads([hu, hu, hu, hu, hu]) == [-1, -1, -1, -1, -1],
		"up to 4 humans get their own pad; more pass the controllers")
	var picked := [{"cpu": false, "pad": 2}, hu, cp, {"cpu": false, "pad": 0}]
	_expect(Tournament.assign_pads(picked) == [2, 1, -1, 0] and Tournament.player_numbers(picked) == [3, 2, 0, 1],
		"players keep the controller they picked with, and its number")


func _chronicles() -> void:
	var log := []
	var kinds := ["", "", "", "", "", "", "", "", "rival", "boss"]
	for k in Story.FIGHTS:
		log.append({"opp": Looks.ORDER[k + 1], "stage": StageArt.LIST[k % StageArt.LIST.size()]["id"], "kind": kinds[k],
			"rounds": [2, k % 2], "hp": [0.1, 0.5, 0.9][k % 3], "perfect": 2 if k == 3 else 0, "tries": 1 if k == 5 else 0})
	var songs := [Chronicle.story("zeus", log, 0), Chronicle.story("medea", log, 3), Chronicle.labours("heracles"),
		Chronicle.titan("kronos"), Chronicle.tournament("Player 1", "achilles", [{"name": "Zeus", "id": "zeus"},
			{"name": "Player 2", "id": "hades"}], 4)]
	var ok := true
	for song: Dictionary in songs:
		if song["title"] == "" or song["lines"].size() < 6:
			ok = false
		for line: String in song["lines"]:
			if "%" in line or UI.wrap(line, 24, 900.0).size() > 3 or line.contains("  "):
				ok = false
				printerr("        ", line)
	_expect(ok, "every chronicle comes out as whole lines of verse that fit the scroll")
	_expect(songs[0]["lines"].size() >= Story.FIGHTS + 4, "a journey's chronicle sings of every fight")
