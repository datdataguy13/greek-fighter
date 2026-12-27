class_name Progress
extends RefCounted

# What the player has done and unlocked, and the game options, saved between
# visits (user://progress.cfg; in a browser that's the site's storage).
#
# Unlocks:
#   persephone          finish Story Mode with any fighter
#   kronos              finish the twelve Labours, then beat the Titan (labour 13)
#   perseus             finish Story Mode as Medusa
#   hera                beat a CPU Zeus in 1 PLAYER VS CPU, then beat Hera when she
#                       enters the arena (any level; FightScreen runs the challenge)
#   gilded costume      finish Story Mode as that fighter
#   marble costume      win a Tournament as that fighter
# GF_UNLOCK_ALL=1 unlocks everything for a session, without saving it.

const PATH := "user://progress.cfg"
const SECRET := ["persephone", "kronos", "perseus", "hera"]
const GILDED := 3   # costume numbers, after the three of Looks.COSTUMES
const MARBLE := 4
const MAX_CHRONICLES := 12
const DEFAULTS := {
	"options": {"gods": true, "hazards": true},
	"story": {},        # fighter id -> times their journey was finished
	"labours": [],      # labour indices completed, by anyone
	"titan": false,     # labour 13 won
	"hera": false,      # beaten when she came to avenge Zeus
	"champions": {},    # fighter id -> tournaments won by a human with them
	"guests": [],       # secret guests invited with a code (Guests, Cheats)
	"fights": 0,
	"chronicles": [],   # {"title", "lines", "date"}, newest first
}

static var path := PATH
static var data := {}
static var _loaded := false
# Things just unlocked, for the next screen to announce (see Game's toast).
static var news: Array = []


static func load_data() -> void:
	_loaded = true
	data = DEFAULTS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		var saved: Variant = cfg.get_value("save", "data", {})
		if saved is Dictionary:
			for k: String in saved:
				if data.has(k) and typeof(saved[k]) == typeof(data[k]):
					data[k] = saved[k]
	for k: String in DEFAULTS["options"]:
		if not data["options"].has(k):
			data["options"][k] = DEFAULTS["options"][k]


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "data", d())
	cfg.save(path)


static func d() -> Dictionary:
	if not _loaded:
		load_data()
	return data


# Starts from nothing (tests use this with a scratch `path`).
static func reset() -> void:
	_loaded = true
	data = DEFAULTS.duplicate(true)
	news.clear()


static func all_unlocked() -> bool:
	return OS.has_environment("GF_UNLOCK_ALL")


static func option(name: String) -> bool:
	return d()["options"].get(name, true)


static func set_option(name: String, on: bool) -> void:
	d()["options"][name] = on
	save()


# --- unlocks ---------------------------------------------------------------

static func fighter_unlocked(id: String) -> bool:
	if all_unlocked():
		return true
	if id in Guests.IDS:
		return id in d()["guests"]
	if id not in SECRET:
		return true
	match id:
		"persephone":
			return not d()["story"].is_empty()
		"kronos":
			return d()["titan"]
		"perseus":
			return d()["story"].get("medusa", 0) > 0
		"hera":
			return d()["hera"]
	return false


static func unlock_hint(id: String) -> String:
	match id:
		"persephone":
			return "Finish Story Mode with any fighter"
		"kronos":
			return "Finish the Labours of Heracles, then defeat the Titan"
		"perseus":
			return "Finish Story Mode as Medusa"
		"hera":
			return "Beat Zeus in 1 Player vs CPU, then face who comes next"
	return ""


static func costume_unlocked(id: String, c: int) -> bool:
	if c >= Looks.outfits(id):
		return false
	if c < GILDED or all_unlocked():
		return true
	if c == GILDED:
		return d()["story"].get(id, 0) > 0
	return d()["champions"].get(id, 0) > 0


static func costume_hint(c: int) -> String:
	return "Finish Story Mode as this fighter" if c == GILDED else "Win a Tournament as this fighter"


static func labours_done() -> int:
	return d()["labours"].size()


static func labour_open(idx: int) -> bool:
	if all_unlocked():
		return true
	if idx >= 12:
		return labours_done() >= 12
	return idx == 0 or (idx - 1) in d()["labours"] or idx in d()["labours"]


# --- recording what happened -----------------------------------------------

static func invite(id: String) -> void:
	if id not in d()["guests"]:
		d()["guests"].append(id)
		save()


# The guests who can be picked, in order.
static func guests() -> Array:
	return Guests.IDS.filter(func(id: String) -> bool: return fighter_unlocked(id))


static func record_fight() -> void:
	d()["fights"] += 1
	save()


# Who storms in after a 1 player vs CPU win against `beaten` ("" = nobody):
# beating up Zeus gets his wife's attention, until she's been beaten too.
static func challenger(beaten: String) -> String:
	return "hera" if beaten == "zeus" and not fighter_unlocked("hera") else ""


static func record_hera() -> void:
	if not d()["hera"]:
		d()["hera"] = true
		news.append("NEW FIGHTER:  HERA, QUEEN OF OLYMPUS")
		save()


static func record_story(id: String) -> void:
	var had_persephone := fighter_unlocked("persephone")
	var had_perseus := fighter_unlocked("perseus")
	var first: bool = d()["story"].get(id, 0) == 0
	d()["story"][id] = d()["story"].get(id, 0) + 1
	if first:
		news.append("NEW OUTFIT:  %s  -  OLYMPIAN GOLD" % Roster.get_def(id)["name"].to_upper())
	if not had_persephone and fighter_unlocked("persephone"):
		news.append("NEW FIGHTER:  PERSEPHONE, QUEEN OF THE UNDERWORLD")
	if not had_perseus and fighter_unlocked("perseus"):
		news.append("NEW FIGHTER:  PERSEUS, SLAYER OF THE GORGON")
	save()


static func record_labour(idx: int) -> void:
	var had := labours_done() >= 12
	if idx >= 12:
		if not d()["titan"]:
			d()["titan"] = true
			news.append("NEW FIGHTER:  KRONOS, KING OF THE TITANS")
	elif idx not in d()["labours"]:
		d()["labours"].append(idx)
		if not had and labours_done() >= 12:
			news.append("THE TITAN STIRS:  A THIRTEENTH LABOUR AWAITS")
	save()


static func record_champion(id: String) -> void:
	var first: bool = d()["champions"].get(id, 0) == 0
	d()["champions"][id] = d()["champions"].get(id, 0) + 1
	if first:
		news.append("NEW OUTFIT:  %s  -  MARBLE STATUE" % Roster.get_def(id)["name"].to_upper())
	save()


static func add_chronicle(title: String, lines: Array) -> void:
	var list: Array = d()["chronicles"]
	list.push_front({"title": title, "lines": lines, "date": Time.get_date_string_from_system()})
	while list.size() > MAX_CHRONICLES:
		list.pop_back()
	save()
