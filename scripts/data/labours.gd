class_name Labours
extends RefCounted

# The Labours of Heracles: twelve challenge fights, each with a twist on the
# rules (see FightSim.rules), for any fighter to take on. Each one opens when
# the one before it is done. Finishing all twelve wakes a thirteenth: Kronos,
# escaped from Tartarus. Beating him unlocks him (Progress).
#
# Per labour:
#   opp          who is fought
#   stage        where
#   story, goal  the setting, and what is different about this fight
#   deed         how the chronicle sings of it
#   rules        FightSim rules on top of the usual ones
#   level        added to the CPU's level
#   speed        the opponent walks and dashes this much faster
#   talk         the face-off before the fight, instead of the usual banter:
#                a list of exchanges, one picked at random ([side, line], ...)

const LIST := [
	{"name": "The Nemean Lion", "opp": "nemean_lion", "stage": "acropolis",
		"story": "A lion with a golden hide that no blade can pierce is terrorising the hills of Nemea.",
		"goal": "Its hide turns weapons aside: specials and projectiles barely scratch it. Use your fists and feet.",
		"deed": "strangled the lion of Nemea, whose hide no bronze could pierce",
		"rules": {"special_in": [1.0, 0.25]}},
	{"name": "The Lernaean Hydra", "opp": "hydra", "stage": "styx",
		"story": "In the swamps of Lerna lurks a serpent with nine heads. Cut one off, and two grow back.",
		"goal": "The Hydra heals whenever you let up, and grows more heads every round. Keep the pressure on.",
		"deed": "burned the necks of the many-headed Hydra",
		"rules": {"regen": [0.0, 16.0]}},
	{"name": "The Ceryneian Hind", "opp": "artemis", "stage": "delphi", "speed": 1.2,
		"story": "After a year's chase you finally catch the golden-horned hind. Then a silver arrow pins your cloak to a tree. Artemis will not stand for the insult.",
		"goal": "Face the goddess of the hunt. One round, 45 seconds: if time runs out, she takes her deer back and you go home empty-handed.",
		"deed": "caught the golden hind and stared down Artemis for it",
		"rules": {"wins": 1, "seconds": 45, "time_loser": 0},
		"talk": [
			[[1, "Put. Down. My. Deer."], [0, "Your deer? It was just wandering around!"],
				[1, "It was WANDERING around MY forest. Forty-five seconds. Then you're the one being hunted."]],
			[[1, "A whole year, chasing my hind. Do you know how creepy that is?"], [0, "It's a labour! I have a list!"],
				[1, "Then add 'shot by a goddess' to it."]],
			[[0, "Lady Artemis! I can explain..."], [1, "Can you explain it in forty-five seconds? Because that's what you've got."]],
		]},
	{"name": "The Erymanthian Boar", "opp": "erymanthian_boar", "stage": "cyclops",
		"story": "A boar the size of a chariot is tearing up Mount Erymanthos, and it has found a nice cave to sulk in.",
		"goal": "Everything it lands hurts nearly half again as much. Mind the Tusk Charge.",
		"deed": "snared the raging boar of Erymanthos in the snow",
		"rules": {"dmg_in": [1.4, 1.0]}},
	{"name": "The Augean Stables", "opp": "poseidon", "stage": "stables",
		"story": "Thirty years of muck, to be cleared in one day. Heracles turned two rivers through them. The floor is still wet.",
		"goal": "The floor is flooded, so you slide. Mind the piles, the loose bull, and the cow at each end: hit her, or get knocked into her, and she kicks.",
		"deed": "turned two rivers through the stables of Augeas",
		"rules": {"flood": true, "hazard": "barn"}},
	{"name": "The Stymphalian Birds", "opp": "hermes", "stage": "olympus",
		"story": "Man-eating birds with bronze feathers darken the sky over Lake Stymphalia.",
		"goal": "Every few seconds the flock dives at you. Block, or get out from under it.",
		"deed": "drove the bronze-feathered birds from Stymphalia",
		"rules": {"hazard": "birds", "hazard_every": 300}},
	{"name": "The Cretan Bull", "opp": "cretan_bull", "stage": "labyrinth",
		"story": "Poseidon sent King Minos a white bull from the sea. Minos kept it. Poseidon made it mad. Now it's your problem.",
		"goal": "A mountain of muscle that charges across the whole arena. Block the Bull Rush, then make it pay.",
		"deed": "wrestled the bull of Crete to its knees",
		"rules": {"hp": [1.0, 1.15]}},
	{"name": "The Mares of Diomedes", "opp": "diomedes", "stage": "thrace",
		"story": "In barbarous Thrace, the giant king Diomedes feeds strangers to his four mares. You've come to take them away. He has invited you to dinner.",
		"goal": "The mares bite whoever they reach first. Jump or block them, or let them catch Diomedes from behind, or while he's busy. A mare that bites him is tamed.",
		"deed": "fed Diomedes to his own mares, and led them home tame",
		"rules": {"wins": 1, "seconds": 120, "hp": [1.0, 1.6], "hazard": "mares", "hazard_every": 420},
		"talk": [
			[[1, "A guest! The girls were just asking about dinner."], [0, "I'm here for the horses."], [1, "Funny. They said the same about you."]],
			[[0, "Your horses are eating a man's sandal."], [1, "They're not vicious. They're PECKISH."], [0, "Where's the rest of him?"], [1, "...Peckish."]],
			[[1, "Podargos, Lampon, Xanthos, Deinos! Come and meet lunch!"], [0, "When did YOU last feed them?"], [1, "Why do you ask? Why are they looking at me like that?"]],
		]},
	{"name": "The Belt of Hippolyta", "opp": "hippolyta", "stage": "troy",
		"story": "The war-belt of the Amazon queen. She might just give it to you. She might not.",
		"goal": "Toe to toe: nobody may jump.",
		"deed": "won the war-belt of the Amazon queen",
		"rules": {"no_jump": [true, true]}},
	{"name": "The Cattle of Geryon", "opp": "geryon", "stage": "erytheia",
		"story": "On a red island in the far west, three-bodied Geryon guards his cattle. His two-headed dog, Orthrus, guards Geryon.",
		"goal": "One long round against three warriors: shield, spear, axe. Fell each in turn. You catch your breath when one drops. Mind the dog.",
		"deed": "drove home the red cattle of three-bodied Geryon",
		"rules": {"wins": 1, "seconds": 180, "hp": [1.0, 2.6], "second_wind": 0.45, "hazard": "orthrus", "hazard_every": 660},
		"talk": [
			[[1, "HALT! Who goes there?"], [0, "I'm here for the cattle."], [1, "He wants the cattle."], [1, "Tell him no."], [1, "I was GOING to tell him no!"],
				[0, "...Should I come back later?"], [1, "NO!"]],
			[[0, "Three of you? That hardly seems fair."], [1, "We only have the one pair of legs."], [1, "Do you know how long it takes us to agree on a direction?"],
				[0, "So if I run left..."], [1, "Left!"], [1, "Right!"], [1, "JUST HIT HIM!"]],
			[[1, "Those are OUR cows. Every one has a name."], [0, "What's that one called?"],
				[1, "Bessie."], [1, "Hector."], [1, "We are STILL discussing it."]],
		]},
	{"name": "The Apples of the Hesperides", "opp": "atalanta", "stage": "hesperides",
		"story": "Golden apples grow at the edge of the world, guarded by nymphs and a hundred-headed dragon.",
		"goal": "The golden apples fill everyone's super meter three times as fast.",
		"deed": "plucked the golden apples from the garden at the world's end",
		"rules": {"meter_gain": 3.0}},
	{"name": "Cerberus", "opp": "cerberus", "stage": "styx", "level": 0.2,
		"story": "The last labour: bring up the three-headed hound of the underworld. Hades agreed, as long as you use no weapons. Cerberus agreed to nothing.",
		"goal": "Three heads, three lives: you must win three rounds. He needs only two.",
		"deed": "led three-headed Cerberus up into the light",
		"rules": {"wins": [3, 2]}},
	{"name": "The Titan's Return", "opp": "kronos", "stage": "olympus", "level": 0.3,
		"story": "The labours are done, and the gates of Tartarus are shaking. Kronos, King of the Titans, has broken free.",
		"goal": "The gods meddle throughout. Defeat the Titan and send him back.",
		"deed": "cast crooked-scheming Kronos back into Tartarus",
		"rules": {"gods": true, "hp": [1.0, 1.25]}},
]
const TITAN := 12
# CPU level at the first labour, for EASY / NORMAL / HARD; it climbs from there.
const BASE := [-0.15, 0.3, 0.7]
const CLIMB := 0.04


# Starts labour `idx` for session["ids"][0].
static func begin(session: Dictionary, idx: int) -> void:
	var prev: Dictionary = session.get("labour", {})
	session["labour"] = {"idx": idx, "me": prev.get("me", session["ids"][0]),
		"costume": prev.get("costume", session.get("costumes", [0, 0])[0])}


# Points the session at the current fight of the labour.
static func setup_fight(session: Dictionary) -> void:
	var lb: Dictionary = session["labour"]
	var l: Dictionary = LIST[lb["idx"]]
	var opp: String = l["opp"]
	session["ids"] = [lb["me"], opp]
	session["costumes"] = [lb["costume"], 1 if opp == lb["me"] and lb["costume"] == 0 else 0]
	session["stage"] = l["stage"]
	session["level"] = BASE[session["level_idx"]] + CLIMB * lb["idx"] + l.get("level", 0.0)


static func rules(session: Dictionary) -> Dictionary:
	return LIST[session["labour"]["idx"]]["rules"].duplicate(true)


# The opponent, made faster for a labour with "speed".
static func opp_def(session: Dictionary, def: Dictionary) -> Dictionary:
	var k: float = LIST[session["labour"]["idx"]].get("speed", 1.0)
	if k == 1.0:
		return def
	var d := def.duplicate()
	for key in ["walk", "dash", "jump_x"]:
		d[key] = def[key] * k
	return d


# The player won the fight: the labour is done.
static func won(session: Dictionary) -> void:
	var lb: Dictionary = session["labour"]
	var had_all := Progress.labours_done() >= 12
	Progress.record_labour(lb["idx"])
	if lb["idx"] < TITAN and not had_all and Progress.labours_done() >= 12:
		session["pending_chronicle"] = Chronicle.labours(lb["me"])
	elif lb["idx"] == TITAN:
		session["pending_chronicle"] = Chronicle.titan(lb["me"])
