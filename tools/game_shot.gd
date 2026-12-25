extends Node

# Screenshot helper: boots the real game (see the GF_* variables in game.gd).
#   GF_FAST=<n>      run the simulation n times faster (to reach the end of a match)
#   GF_PAUSE_AT=<n>  open the pause menu after n frames
#   GF_CONTROLS_AT=<n>  open the CONTROLS overlay after n frames (title or
#                    fight); GF_CROW=<row>,<col> picks the highlighted row
#   GF_SEL=<n>       highlight a title menu row
#   GF_TOUR=<setup|bracket>  tournament: fill in fighters and outfits
#                    (GF_TOUR_N entrants, GF_TOUR_SIZE=16, GF_TOUR_BEASTS=1,
#                    GF_TOUR_SEL row), and with "bracket" draw it;
#                    "champion" plays it out (beasts win) and crowns
#   GF_HAZARD_AT=<n> start the arena's hazard after n frames (a fight)
#   GF_BODY_AT=<n>[,<n>]  fell one of Geryon's bodies after n frames
#   GF_TAME=<k>[,<k>]  those of Diomedes' mares are already tame
#   GF_COW_AT=<n>    player 1 is thrown at the left-hand cow after n frames (stables)
#   GF_MOVE_AT=<n>:<key>  player 1 does a special (sn, sf, sd) or "super" after n frames
#   GF_KO_AT=<n>     player 2 falls after n frames (Diomedes: the mares' dinner)
#   GF_GOD_AT=<n>:<god>  have that god intervene after n frames
#   GF_DRAW_AT=<n>   player 1 up a round, then time runs out on an even round (a tiebreak)
#   GF_CPAGE=<0|1>   CONTROLS page (1 = GAMEPADS); GF_CTYPE=<kind> shows that
#                    controller kind (Pads.ORDER) as a preview; GF_CPICK=<id>
#                    rings that button as if picked for changing

var frames := 0


func _ready() -> void:
	Progress.path = "user://shot_progress.cfg"   # never the player's own save
	if OS.has_environment("GF_FAST"):
		Engine.physics_ticks_per_second = 60 * int(OS.get_environment("GF_FAST"))
		Engine.max_physics_steps_per_frame = 64
	add_child((load("res://scripts/game.gd") as GDScript).new())


func _process(_delta: float) -> void:
	frames += 1
	if OS.has_environment("GF_PAUSE_AT") and frames == int(OS.get_environment("GF_PAUSE_AT")):
		var fight: Node = get_child(0).get("screen")
		fight.set("paused", true)
	if OS.has_environment("GF_HAZARD_AT") and frames == int(OS.get_environment("GF_HAZARD_AT")):
		get_child(0).get("screen").get("sim").arena._start_hazard()
	if OS.has_environment("GF_BODY_AT") and str(frames) in OS.get_environment("GF_BODY_AT").split(","):
		var g3: FighterSim = get_child(0).get("screen").get("sim").f[1]
		g3.hp = g3.body_floor()
		if g3._body_falls():
			g3._launch(7.0, -13.0, false)
			get_child(0).get("screen")._handle_events()
	if OS.has_environment("GF_TAME") and frames == 5:
		for k in OS.get_environment("GF_TAME").split(","):
			get_child(0).get("screen").get("sim").arena.tame.append(int(k))
	if OS.has_environment("GF_COW_AT") and frames == int(OS.get_environment("GF_COW_AT")):
		var cs: FightSim = get_child(0).get("screen").get("sim")
		cs.f[0].x = 190.0
		cs.f[1].x = 420.0
		cs.f[0]._launch(-9.0, -8.0, false)
		cs.arena._add({"kind": "pile", "x": 620.0, "w": 84.0, "h": 34.0, "life": 600, "dmg": 18, "launch": Vector2(4.5, -8.0), "block": false})
	if OS.has_environment("GF_MOVE_AT"):
		var mv := OS.get_environment("GF_MOVE_AT").split(":")
		if frames == int(mv[0]):
			var me: FighterSim = get_child(0).get("screen").get("sim").f[0]
			me.start(me.def["super"] if mv[1] == "super" else me.def["specials"][mv[1]], mv[1])
	if OS.has_environment("GF_KO_AT") and frames == int(OS.get_environment("GF_KO_AT")):
		var loser: FighterSim = get_child(0).get("screen").get("sim").f[1]
		loser.hp = 1
		loser.take_hazard({"kind": "mare", "name": "Podargos", "x": loser.x - 50.0, "vx": 15.0, "dmg": 50, "block": false, "launch": Vector2(5.0, -12.0)})
	if OS.has_environment("GF_GOD_AT"):
		var g := OS.get_environment("GF_GOD_AT").split(":")
		if frames == int(g[0]):
			var arena: Arena = get_child(0).get("screen").get("sim").arena
			arena.god = g[1]
			arena.god_t = 0
			arena.sim.emit("god", null, {"id": g[1], "stage": "warn"})
	if OS.has_environment("GF_DRAW_AT") and frames == int(OS.get_environment("GF_DRAW_AT")):
		var ds: FightSim = get_child(0).get("screen").get("sim")
		ds.f[0].wins = 1
		ds.f[0].hp = ds.f[0].max_hp
		ds.f[1].hp = ds.f[1].max_hp
		ds.timer = 1
	if OS.has_environment("GF_TOUR") and frames == 2:
		var ts: Node = get_child(0).get("screen")
		for k in Tournament.MAX:
			ts.setup["slots"][k]["pick"] = k * 2 + 1
			ts.setup["slots"][k]["costume"] = k % Looks.ALL_COSTUMES
		ts.setup["count"] = int(OS.get_environment("GF_TOUR_N")) if OS.has_environment("GF_TOUR_N") else 4
		ts.setup["size"] = int(OS.get_environment("GF_TOUR_SIZE")) if OS.has_environment("GF_TOUR_SIZE") else 8
		ts.setup["beasts"] = OS.has_environment("GF_TOUR_BEASTS")
		ts.sel = int(OS.get_environment("GF_TOUR_SEL")) if OS.has_environment("GF_TOUR_SEL") else 5
		ts._refresh_portraits()
		if OS.get_environment("GF_TOUR") in ["bracket", "champion"]:
			ts._begin()
		if OS.get_environment("GF_TOUR") == "champion":
			# Play it out on paper, a beast winning whenever one is there.
			var sess: Dictionary = ts.game.session
			var rm := Tournament.next_match(sess["tournament"])
			while not rm.is_empty():
				Tournament.start_match(sess, rm)
				Tournament.record(sess, 1 if Roster.is_beast(sess["ids"][1]) else 0)
				rm = Tournament.next_match(sess["tournament"])
			ts._crown()
	if OS.has_environment("GF_SEL") and frames == 2:
		get_child(0).get("screen").set("sel", int(OS.get_environment("GF_SEL")))
	if OS.has_environment("GF_CONTROLS_AT") and frames == int(OS.get_environment("GF_CONTROLS_AT")):
		var screen: Node = get_child(0).get("screen")
		var c := ControlsScreen.new()
		if OS.has_environment("GF_CROW"):
			var rc := OS.get_environment("GF_CROW").split(",")
			c.row = int(rc[0])
			c.col = int(rc[1])
		if OS.has_environment("GF_CPAGE"):
			c.page = int(OS.get_environment("GF_CPAGE"))
		if OS.has_environment("GF_CPICK"):
			c.picked = int(OS.get_environment("GF_CPICK"))
		if OS.has_environment("GF_CTYPE"):
			c.preview = Pads.ORDER.find(OS.get_environment("GF_CTYPE"))
		screen.set("controls", c)
		screen.add_child(c)
