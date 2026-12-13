class_name Tournament
extends RefCounted

# A knockout tournament for 3 to 8 entrants, each a human or the CPU, each
# with a fighter. The bracket is single elimination; with fewer than 4 or 8
# entrants the first seeds get a bye. Lives in session["tournament"]:
#   entrants  [{name, cpu, id, costume, pad}]: pad is the human's own
#             gamepad (0-3), or -1 when they pass controllers around
#             (more than PADS humans) and the CPU's
#   rounds    [[[a, b, winner], ...], ...]: entrant indices; -1 = bye,
#             -2 = not decided yet; winner -1 until played
#   current   [round, match] being played (set by start_match)
#   sides     which entrant is on each side of the fight being played
#   beaten    per entrant: who they knocked out, in order (for the ode)

const MIN := 3
const MAX := 8
const PADS := 4   # humans past this many pass controllers 1 and 2 around
const BYE := -1
const TBD := -2


static func make(entrants: Array) -> Dictionary:
	var size := 2
	while size < entrants.size():
		size *= 2
	# Standard seeding: 1 meets the last seed, 2 the second-last, and so on;
	# the seeds past the entrants are byes.
	var order := _seed_order(size)
	var first: Array = []
	for k in size / 2:
		var a: int = order[k * 2]
		var b: int = order[k * 2 + 1]
		first.append([a if a < entrants.size() else BYE, b if b < entrants.size() else BYE, -1])
	var rounds: Array = [first]
	var n := size / 2
	while n > 1:
		n /= 2
		var r: Array = []
		for k in n:
			r.append([TBD, TBD, -1])
		rounds.append(r)
	var beaten: Array = []
	for e in entrants:
		beaten.append([])
	var t := {"entrants": entrants, "rounds": rounds, "current": [-1, -1], "sides": [-1, -1], "beaten": beaten}
	_byes(t)
	return t


# [0, 7, 3, 4, 1, 6, 2, 5] for 8: the order seeds are placed in the bracket.
static func _seed_order(size: int) -> Array:
	var order := [0, 1]
	while order.size() < size:
		var n := order.size() * 2
		var next := []
		for s in order:
			next.append(s)
			next.append(n - 1 - s)
		order = next
	return order


static func rounds_count(t: Dictionary) -> int:
	return t["rounds"].size()


# Matches with a bye are won by whoever is there, without a fight.
static func _byes(t: Dictionary) -> void:
	var changed := true
	while changed:
		changed = false
		for r in t["rounds"].size():
			for m in t["rounds"][r].size():
				var mt: Array = t["rounds"][r][m]
				if mt[2] >= 0 or mt[0] == TBD or mt[1] == TBD:
					continue
				if mt[0] == BYE or mt[1] == BYE:
					_set_winner(t, r, m, mt[1] if mt[0] == BYE else mt[0])
					changed = true


static func _set_winner(t: Dictionary, r: int, m: int, who: int) -> void:
	t["rounds"][r][m][2] = who
	if r + 1 < t["rounds"].size():
		t["rounds"][r + 1][m / 2][m % 2] = who


# The next match to play: [round, match], or [] when the tournament is over.
static func next_match(t: Dictionary) -> Array:
	for r in t["rounds"].size():
		for m in t["rounds"][r].size():
			var mt: Array = t["rounds"][r][m]
			if mt[2] < 0 and mt[0] >= 0 and mt[1] >= 0:
				return [r, m]
	return []


static func champion(t: Dictionary) -> int:
	return t["rounds"].back()[0][2]


# Each human's gamepad, in the order they were set up: their own one while
# there are PADS humans or fewer, otherwise -1 (pass the controllers).
static func pad_for(human: int, humans: int) -> int:
	return human if humans <= PADS else -1


# Sets the session up to fight match [r, m]. Everyone keeps their own
# controller: player 2 (gamepad 2) always fights on the right and player 1
# on the left, so their keyboard keys stay theirs too; anyone else fights on
# the left against the CPU. session["seats"] says which gamepad drives each
# side (see Controls.seat).
static func start_match(session: Dictionary, rm: Array) -> void:
	var t: Dictionary = session["tournament"]
	var sides := sides_for(t, rm)
	var a: int = sides[0]
	var b: int = sides[1]
	t["current"] = rm
	t["sides"] = [a, b]
	var e0: Dictionary = t["entrants"][a]
	var e1: Dictionary = t["entrants"][b]
	session["ids"] = [e0["id"], e1["id"]]
	var c1: int = e1["costume"]
	if e0["id"] == e1["id"] and e0["costume"] == c1:
		c1 = (c1 + 1) % Looks.COSTUME_COUNT
	session["costumes"] = [e0["costume"], c1]
	session["sides_cpu"] = [e0["cpu"], e1["cpu"]]
	session["seats"] = seats_for(t, sides)


# Who fights on the left and who on the right in match [r, m].
static func sides_for(t: Dictionary, rm: Array) -> Array:
	var mt: Array = t["rounds"][rm[0]][rm[1]]
	if _side(t["entrants"][mt[0]]) > _side(t["entrants"][mt[1]]):
		return [mt[1], mt[0]]
	return [mt[0], mt[1]]


# The gamepad for each side: the human's own, else the side's usual one.
static func seats_for(t: Dictionary, sides: Array) -> Array:
	return [_pad(t["entrants"][sides[0]], 0), _pad(t["entrants"][sides[1]], 1)]


# Where an entrant would rather stand: 0 left, 1 right, with in-betweens so
# that sorting two of them puts each on the right side.
static func _side(e: Dictionary) -> float:
	if e["cpu"]:
		return 0.9
	match int(e.get("pad", -1)):
		0:
			return 0.0
		1:
			return 1.0
	return 0.5


static func _pad(e: Dictionary, side: int) -> int:
	var pad: int = e.get("pad", -1)
	return pad if not e["cpu"] and pad >= 0 else side


static func entrant(session: Dictionary, side: int) -> Dictionary:
	var t: Dictionary = session["tournament"]
	return t["entrants"][t["sides"][side]]


# The fight for the current match is over: side `winner` (0 or 1) goes through.
static func record(session: Dictionary, winner: int) -> void:
	var t: Dictionary = session["tournament"]
	var rm: Array = t["current"]
	if winner < 0 or rm[0] < 0:
		return
	var w: int = t["sides"][winner]
	var l: int = t["sides"][1 - winner]
	t["beaten"][w].append(l)
	_set_winner(t, rm[0], rm[1], w)
	t["current"] = [-1, -1]
	_byes(t)


static func round_name(t: Dictionary, r: int) -> String:
	var left: int = t["rounds"].size() - r
	match left:
		1:
			return "FINAL"
		2:
			return "SEMI-FINALS"
		3:
			return "QUARTER-FINALS"
	return "ROUND %d" % (r + 1)
