class_name Progress
extends RefCounted

# What the player has done and unlocked, and the game options, saved between
# visits (user://progress.cfg; in a browser that's the site's storage).
#
# Unlocks:
#   persephone          finish Story Mode with any fighter
#   kronos              finish the twelve Labours, then beat the Titan (labour 13)
#   perseus             finish Story Mode as Medusa, then beat Perseus when he enters
#                       the arena (after that, any 1 PLAYER VS CPU win as Medusa
#                       brings him back, so a lost chance costs no second journey)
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
	"perseus": false,   # beaten when he came for Medusa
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
# [fighter id, costume] just earned, until a screen shows it off (Reward).
static var new_outfit: Array = []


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
	new_outfit = []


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
			return d()["perseus"]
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
			if d()["story"].get("medusa", 0) > 0:
				return "He is looking for Medusa. Win a 1 Player vs CPU fight as her"
			return "Finish Story Mode as Medusa, then face who comes next"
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


# Who storms in after `me` beats a CPU `beaten` ("" = nobody). `finale`: that
# was the last fight of a journey. Beating up Zeus gets his wife's attention,
# and Perseus comes for a Medusa who has finished her journey, each until
# they've been beaten too.
static func challenger(me: String, beaten: String, finale := false) -> String:
	if not finale and beaten == "zeus" and not fighter_unlocked("hera"):
		return "hera"
	if me == "medusa" and (finale or d()["story"].get("medusa", 0) > 0) and not fighter_unlocked("perseus"):
		return "perseus"
	return ""


# A challenger ("hera" or "perseus") was beaten, and joins the fighters.
static func record_challenger(id: String) -> void:
	if not d()[id]:
		d()[id] = true
		var def := Roster.get_def(id)
		news.append("NEW FIGHTER:  %s, %s" % [def["name"].to_upper(), def["title"].to_upper()])
		save()


static func record_story(id: String) -> void:
	var had_persephone := fighter_unlocked("persephone")
	var first: bool = d()["story"].get(id, 0) == 0
	d()["story"][id] = d()["story"].get(id, 0) + 1
	if first:
		new_outfit = [id, GILDED]
	if not had_persephone and fighter_unlocked("persephone"):
		news.append("NEW FIGHTER:  PERSEPHONE, QUEEN OF THE UNDERWORLD")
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
	if first and MARBLE < Looks.outfits(id):   # the guests have no marble
		new_outfit = [id, MARBLE]
	save()


# Nobody got to show the new outfit off (the player quit first): a notice instead.
static func announce_outfit() -> void:
	if not new_outfit.is_empty():
		news.append("NEW OUTFIT:  %s  -  %s" % [Roster.get_def(new_outfit[0])["name"].to_upper(),
			Looks.costume_name(new_outfit[0], new_outfit[1]).to_upper()])
		new_outfit = []


static func add_chronicle(title: String, lines: Array) -> void:
	var list: Array = d()["chronicles"]
	list.push_front({"title": title, "lines": lines, "date": Time.get_date_string_from_system()})
	while list.size() > MAX_CHRONICLES:
		list.pop_back()
	save()
