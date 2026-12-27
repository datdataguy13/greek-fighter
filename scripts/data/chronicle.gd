class_name Chronicle
extends RefCounted

# Victory chronicles: once a journey, the labours or a tournament is won, the
# game writes it up as a short epic in mock-Homeric verse, from what actually
# happened (who was fought where, how close it was, how many continues).
# Each one is {"title", "lines"}; Progress keeps the latest few.

const EPITHETS := {
	"zeus": "cloud-gathering Zeus", "poseidon": "earth-shaking Poseidon", "hades": "unsmiling Hades",
	"athena": "grey-eyed Athena", "ares": "battle-hungry Ares", "artemis": "arrow-pouring Artemis",
	"hermes": "swift-sandalled Hermes", "achilles": "swift-footed Achilles", "odysseus": "many-wiled Odysseus",
	"jason": "golden-fleeced Jason", "atalanta": "fleet-footed Atalanta", "heracles": "lion-cloaked Heracles",
	"hippolyta": "war-belted Hippolyta", "medusa": "snake-haired Medusa", "medea": "spell-weaving Medea",
	"persephone": "flower-crowned Persephone", "kronos": "Kronos of the crooked counsel",
	"perseus": "mirror-bearing Perseus", "hera": "ox-eyed Hera",
}
const PLACES := {
	"olympus": "upon the snowy peak of Olympus", "troy": "beneath the high walls of Troy",
	"styx": "beside the dark-flowing Styx", "labyrinth": "in the winding halls of the Labyrinth",
	"argo": "upon the deck of the swift ship Argo", "acropolis": "upon the rock of Athens",
	"delphi": "at Delphi, the navel of the world", "cyclops": "in the Cyclops' reeking cave",
	"olympia": "on the sands of Olympia", "forge": "amid the fires of Hephaestus",
	"hesperides": "in the garden at the edge of the world",
	"stables": "ankle-deep in the stables of Augeas",
}
const COUNTS := ["", "once", "twice", "three times", "four times", "five times"]


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


static func epithet(id: String) -> String:
	return EPITHETS.get(id, Roster.get_def(id)["name"])


static func name_of(id: String) -> String:
	return Roster.get_def(id)["name"]


# Story mode. `log`: one entry per fight won, in order: {opp, stage, kind
# ("", "rival", "boss"), rounds [won, lost], hp (health left, 0-1), perfect
# (rounds won untouched), tries (continues used on it)}.
static func story(hero: String, log: Array, continues: int) -> Dictionary:
	var me := name_of(hero)
	var lines: Array = [
		"Sing, O Muse, of %s," % epithet(hero),
		"who crossed the breadth of Greece and met ten foes in battle,",
		"and say how each one fell.",
		"",
	]
	for k in log.size():
		var e: Dictionary = log[k]
		var foe := epithet(e["opp"])
		var place: String = PLACES.get(e["stage"], "far from home")
		var line := ""
		if e["kind"] == "rival":
			line = "Then came %s, the old rival, %s; long they had waited, and %s waited no more." % [foe, place, me]
		elif e["kind"] == "boss":
			line = "Last of all stood %s %s, and the sky itself held its breath." % [foe, place]
		elif e["tries"] > 0:
			line = "%s the Fates said no; yet %s returned %s and broke %s." % [_cap(COUNTS[mini(e["tries"], 5)]), me, place, foe]
		elif e["perfect"] >= 2:
			line = "%s, %s laid no finger on %s, and went home ashamed." % [_cap(place), foe, me]
		elif e["rounds"][1] > 0:
			line = "%s stumbled first %s, but rose again and humbled %s." % [me, place, foe]
		elif e["hp"] < 0.25:
			line = "Hard-pressed was %s %s, near to death, yet %s fell at last." % [me, place, foe]
		else:
			line = ["%s met %s %s, and sent them home in sorrow." % [me, foe, place],
				"%s %s fell to %s, like an oak before the axe." % [_cap(foe), place, me],
				"%s, %s was overcome, and the crowd cried out." % [_cap(place), foe]][k % 3]
		lines.append(line)
	lines.append("")
	if continues == 0:
		lines.append("Not once did %s fall in all that long road: no death could claim them." % me)
	else:
		lines.append("%s fell %s on that long road, and rose each time, as heroes do." % [me, COUNTS[mini(continues, 5)] if continues <= 5 else "many times"])
	lines.append("So ends the song of %s. Pour out the wine." % me)
	return {"title": "The Song of %s" % me, "lines": lines}


static func labours(hero: String) -> Dictionary:
	var me := name_of(hero)
	var lines: Array = ["Sing, O Muse, of %s, who took up the labours of Heracles" % epithet(hero), "and saw them through to the end:", ""]
	if hero == "heracles":
		lines = ["Sing, O Muse, of %s, who did his twelve labours all over again," % epithet(hero), "just to prove the first time was no fluke:", ""]
	for k in Labours.TITAN:
		lines.append("%s %s;" % ["Who" if k == 0 else "who", Labours.LIST[k]["deed"]])
	lines[lines.size() - 1] = String(lines.back()).trim_suffix(";") + "."
	lines.append("")
	lines.append("Far below, in Tartarus, an old Titan stirred and opened one eye.")
	return {"title": "The Labours of %s" % me, "lines": lines}


static func titan(hero: String) -> Dictionary:
	var me := name_of(hero)
	return {"title": "%s and the Titan" % me, "lines": [
		"Sing, O Muse, of the day the Titan came back.",
		"Out of Tartarus climbed %s, hungry for his throne," % epithet("kronos"),
		"and the gods of Olympus hid behind their cups.",
		"",
		"But %s stood fast upon the mountain, and would not run." % epithet(hero),
		"Thunder fell and the sea came over the peaks, and still %s fought on," % me,
		"until the King of the Titans lay in the snow.",
		"",
		"Back into the dark they cast him, and barred the gate.",
		"Yet Time cannot be held for ever. Even now, he waits.",
	]}


# A tournament: `beaten` is who the champion beat, round by round.
static func tournament(champ_name: String, hero: String, beaten: Array, entrants: int) -> Dictionary:
	var lines: Array = [
		"Sing, O Muse, of the great games, where %d champions gathered" % entrants,
		"and only one would carry home the crown of olive.",
		"",
	]
	var rounds := ["In the first round", "In the second", "In the third", "In the fourth"]
	for k in beaten.size():
		var foe: Dictionary = beaten[k]
		var who: String = foe["name"]
		var what := epithet(foe["id"]) if who == name_of(foe["id"]) else "%s, fighting as %s" % [who, name_of(foe["id"])]
		var first: String = rounds[mini(k, rounds.size() - 1)] if k < beaten.size() - 1 else "And in the final"
		lines.append("%s %s overcame %s." % [first, champ_name, what])
	lines.append("")
	lines.append("So %s, as %s, was crowned with olive," % [champ_name, epithet(hero)])
	lines.append("and the poets have been arguing about it ever since.")
	return {"title": "An Ode for %s" % champ_name, "lines": lines}
