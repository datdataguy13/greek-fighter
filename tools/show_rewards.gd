extends SceneTree

# Plays the new-outfit reveals (Reward) one after another, a tournament win
# and then the end of a journey, with a few fighters. Uses its own save.
#   /Applications/Godot.app/Contents/MacOS/Godot --path . -s res://tools/show_rewards.gd

const SHOW := [["tournament", "athena"], ["story", "medusa"], ["tournament", "zeus"], ["story", "hera"],
	["tournament", "perseus"], ["story", "achilles"]]
const HOLD := 330   # physics ticks for each

var game: Node
var t := 0


func _initialize() -> void:
	Progress.path = "user://show_rewards.cfg"
	Progress.reset()
	game = (load("res://scripts/game.gd") as GDScript).new()
	root.add_child(game)
	physics_frame.connect(_tick)


func _tick() -> void:
	t += 1
	if t < 5 or (t - 5) % HOLD != 0:
		return
	var k := (t - 5) / HOLD
	if k >= SHOW.size():
		DirAccess.remove_absolute(Progress.path)
		quit()
		return
	Progress.reset()
	var id: String = SHOW[k][1]
	var s: Dictionary = game.session
	s.erase("pending_chronicle")
	s["mode"] = SHOW[k][0]
	if s["mode"] == "tournament":
		var field: Array = []
		for e: String in [id, "hades", "ares", "jason"]:
			field.append({"name": Roster.get_def(e)["name"] if e != id else "Player 1", "cpu": e != id, "id": e, "costume": 0, "pad": 0 if e == id else -1})
		s["tournament"] = Tournament.make(field)
		var rm := Tournament.next_match(s["tournament"])
		while not rm.is_empty():
			Tournament.start_match(s, rm)
			Tournament.record(s, 0)   # the player is always on the left
			rm = Tournament.next_match(s["tournament"])
		game.goto("tournament")
	else:
		s["ids"] = [id, "zeus"]
		s["costumes"] = [0, 0]
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Story.begin(s, rng)
		Progress.record_story(id)
		Progress.news.clear()
		game.goto("ending")
		game.screen.done = true
