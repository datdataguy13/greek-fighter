class_name Beasts
extends RefCounted

# The monsters of the Labours: boss fighters no one picks, only faces. Each is
# a fighter definition like the Roster's (Roster.get_def finds them too, but
# they're left out of Roster.all(), so they never show up on the select
# screen, in story mode or in the balance runs). BeastArt draws them.
#
# Their bodies are wide and low, so each also has:
#   body_half   half its width, for pushing apart and reach
#   hurt        where it can be hit (facing right, feet at the origin)
#   no_jump     it can't leave the ground

const LOOKS := {
	"nemean_lion": {"beast": "quad", "kind": "lion", "scale": 1.05, "len": 60.0, "height": 88.0, "girth": 50.0,
		"tail_len": 90.0, "body": Color("d9a44a"), "belly": Color("f0d49a"), "mane": Color("a8561e"), "eye": Color("f5d040"),
		"head_pt": Vector2(78, -150)},
	"erymanthian_boar": {"beast": "quad", "kind": "boar", "scale": 1.12, "len": 62.0, "height": 66.0, "girth": 56.0,
		"tail_len": 26.0, "body": Color("5e4636"), "belly": Color("7c6250"), "bristle": Color("2e221a"),
		"snout": Color("d09a8a"), "tusk": Color("f4ecd8"), "eye": Color("e8402a"), "hoof": true, "hoofc": Color("2a201a"),
		"head_pt": Vector2(108, -110)},
	"cretan_bull": {"beast": "quad", "kind": "bull", "scale": 1.14, "len": 66.0, "height": 84.0, "girth": 58.0,
		"tail_len": 80.0, "body": Color("f2ece0"), "belly": Color("ffffff"), "mane": Color("c8beb0"), "horn": Color("e8b830"),
		"muzzle": Color("e8b8a8"), "eye": Color("e8402a"), "hoof": true, "hoofc": Color("4a3a30"),
		"head_pt": Vector2(110, -146)},
	"cerberus": {"beast": "quad", "kind": "dog", "scale": 1.1, "len": 60.0, "height": 86.0, "girth": 50.0,
		"tail_len": 84.0, "body": Color("3e3646"), "belly": Color("5a5064"), "ridge": Color("24202a"),
		"collar": Color("8a1a1a"), "eye": Color("ff7a2a"),
		"head_pt": Vector2(92, -150)},
	"hydra": {"beast": "hydra", "scale": 1.08, "body": Color("3f7a4a"), "belly": Color("c8d890"),
		"frill": Color("b83a3a"), "eye": Color("f5d040"),
		"head_pt": Vector2(128, -196)},
}

# Beasts don't talk. They do make themselves understood.
const LINES := {
	"nemean_lion": {
		"intro": ["*a low rumble that you feel in your teeth*", "RRRAAAAWRRR.", "*yawns, showing every tooth it owns*"],
		"win": ["*licks a paw, very pleased with itself*", "*drags the challenger off for later*"],
		"super": "RRRRRAAAAAAWWWWRRR!",
		"perfect": "*doesn't even look up*", "comeback": "*the mane bristles*"},
	"hydra": {
		"intro": ["HSSSSSSS.", "*every head turns to look at you*", "*five heads hiss. A sixth yawns.*"],
		"win": ["*the heads argue over who gets the biggest bite*", "*nine heads, one smug expression*"],
		"super": "HSSSSRRRAAAAAH!",
		"perfect": "*one head high-fives another*", "comeback": "*it grows another head, out of spite*"},
	"erymanthian_boar": {
		"intro": ["*snorts, paws the ground, snorts again*", "OINK. (menacingly)", "*sharpens a tusk on a boulder*"],
		"win": ["*rolls in the mud, victorious*", "*tramples the challenger, then a tree, for good measure*"],
		"super": "SQUEEEEEEE-RRRAAAH!",
		"perfect": "*snorts with enormous contempt*", "comeback": "*steam pours from its snout*"},
	"cretan_bull": {
		"intro": ["*a snort. The ground shakes a little.*", "MOOOOOOOOO. (it's a threat)", "*stamps once. Twice. Lowers its horns.*"],
		"win": ["*parades around the arena, nose in the air*", "*a smug, golden-horned moo*"],
		"super": "MOOOOOOOOOOOOAAAAARGH!",
		"perfect": "*not even breathing hard*", "comeback": "*eyes glowing red*"},
	"cerberus": {
		"intro": ["*growl* *growl* *GROWL*", "WOOF. WOOF. WOOF. (all at once)", "*three noses sniff you. All three disapprove.*"],
		"win": ["*three tails wag. Well, one tail. It's a snake.*", "*each head gets a bit of the challenger*"],
		"super": "AROOOOOOOOOOOOO!",
		"perfect": "*sits. Good boy. Terrifying boy.*", "comeback": "*the snake-tail rattles*"},
}

const IDS := ["nemean_lion", "hydra", "erymanthian_boar", "cretan_bull", "cerberus"]


# The usual normals, reaching out past a wide body.
static func normals(power: float, speed: int, half: float) -> Dictionary:
	var n: Dictionary = Moves.normals("swing", power, speed)
	for key in n:
		var m: Dictionary = n[key]
		var b: Rect2 = m["box"]
		if b.size.x > 0.0:
			m["box"] = Rect2(b.position.x + half - FighterSim.BODY_HALF, b.position.y, b.size.x, b.size.y)
	return n


static func defs() -> Array:
	return [
		{
			"id": "nemean_lion", "name": "Nemean Lion", "title": "Terror of Nemea", "style": "Beast",
			"tagline": "Golden hide. No blade can pierce it.",
			"quotes": ["*RRRAWR*", "*a satisfied purr, the size of an earthquake*"],
			"hp": 1000, "walk": 4.3, "dash": 12.5, "jump": 20.0, "jump_x": 7.0,
			"body_half": 92.0, "hurt": Rect2(-102, -212, 204, 212),
			"super_cmd": "DF H",
			"normals": normals(0.98, 0, 92.0),
			"specials": {
				"sn": Moves.lunge("Pounce", {"dmg": 84, "recovery": 28, "dash": [6, 20, 15.0], "box": Rect2(90, -210, 150, 130)}),
				"sf": Moves.projectile("Mighty Roar", {"startup": 15, "recovery": 26,
					"proj": {"kind": "roar", "vx": 9.5, "dmg": 50, "w": 90.0, "h": 170.0, "oy": -150.0, "ox": 120.0,
						"life": 58, "hitstun": 24, "push": 8.0}}),
				"sd": Moves.uppercut("Rending Claws", {"dmg": 96, "box": Rect2(80, -310, 120, 260)}),
			},
			"super": Moves.super_move(Moves.flurry("King of Beasts", {"startup": 6, "active": 38, "hits": 8, "gap": 4,
				"dmg": 36, "chip": 4, "dash": [6, 40, 6.0], "box": Rect2(70, -240, 190, 210), "recovery": 26})),
			"voice": 0.5, "element": "bronze", "win": "win",
		},
		{
			"id": "hydra", "name": "Lernaean Hydra", "title": "The Many-Headed", "style": "Beast",
			"tagline": "Cut off one head and two grow back.",
			"quotes": ["*HSSSSS*", "*several heads look smug at once*"],
			"hp": 1080, "walk": 2.2, "dash": 8.0, "jump": 18.0, "jump_x": 5.0, "no_jump": true,
			"body_half": 84.0, "hurt": Rect2(-94, -250, 188, 250),
			"super_cmd": "DF H",
			"normals": normals(1.02, 1, 130.0),
			"specials": {
				"sn": Moves.projectile("Venom Spit", {"startup": 13, "recovery": 24,
					"proj": {"kind": "venom", "vx": 9.0, "vy": -7.0, "g": 0.42, "dmg": 60, "w": 46.0, "h": 40.0,
						"oy": -250.0, "ox": 160.0, "life": 120}}),
				"sf": Moves.remote("Swamp Serpent", {"startup": 15, "recovery": 26,
					"proj": {"kind": "serpent", "delay": 22, "w": 100.0, "h": 220.0, "life": 14, "dmg": 70,
						"level": "low", "launch": Vector2(1.5, -13.0)}}),
				"sd": Moves.custom("Nest of Necks", {"anim": "upper", "startup": 6, "active": 10, "recovery": 20,
					"dmg": 92, "chip": 10, "hitstun": 20, "blockstun": 14, "box": Rect2(60, -380, 190, 260),
					"launch": Vector2(4.5, -16.0), "inv": [1, 6], "stop": 10, "ai": "aa"}),
			},
			"super": Moves.super_move(Moves.flurry("Nine Heads Strike", {"anim": "flurry", "startup": 8, "active": 36,
				"hits": 9, "gap": 4, "dmg": 36, "chip": 4, "box": Rect2(90, -320, 230, 280), "recovery": 26})),
			"voice": 0.65, "element": "witchfire", "win": "win",
		},
		{
			"id": "erymanthian_boar", "name": "Erymanthian Boar", "title": "Ravager of Arcadia", "style": "Beast",
			"tagline": "The size of a chariot. The temper of Ares.",
			"quotes": ["*SNORT*", "*a long, triumphant oink*"],
			"hp": 980, "walk": 3.6, "dash": 13.5, "jump": 18.0, "jump_x": 5.0, "no_jump": true,
			"body_half": 92.0, "hurt": Rect2(-102, -196, 204, 196),
			"super_cmd": "DF H",
			"normals": normals(0.92, 1, 92.0),
			"specials": {
				"sn": Moves.lunge("Tusk Charge", {"dmg": 84, "startup": 15, "recovery": 30, "dash": [8, 26, 16.0], "box": Rect2(90, -200, 150, 150),
					"launch": Vector2(8.0, -11.0)}),
				"sf": Moves.projectile("Mud Fling", {"anim": "ckick", "startup": 12, "recovery": 22,
					"proj": {"kind": "mud", "vx": 9.0, "vy": -9.0, "g": 0.55, "dmg": 50, "w": 50.0, "h": 44.0,
						"oy": -120.0, "ox": 110.0, "life": 110, "hitstun": 22}}),
				"sd": Moves.custom("Gore", {"anim": "upper", "startup": 7, "active": 8, "recovery": 20,
					"dmg": 98, "chip": 10, "hitstun": 20, "blockstun": 14, "box": Rect2(80, -250, 140, 230),
					"launch": Vector2(5.0, -16.0), "inv": [1, 6], "stop": 10, "ai": "aa"}),
			},
			"super": Moves.super_move(Moves.flurry("Wild Stampede", {"anim": "lunge", "startup": 8, "active": 34,
				"hits": 5, "gap": 7, "dmg": 56, "chip": 6, "dash": [8, 42, 13.0], "box": Rect2(80, -220, 200, 220),
				"recovery": 28})),
			"voice": 0.55, "element": "earth", "win": "win",
		},
		{
			"id": "cretan_bull", "name": "Cretan Bull", "title": "Poseidon's White Bull", "style": "Beast",
			"tagline": "A gift from the sea. Nobody wanted it back.",
			"quotes": ["*MOOOO*", "*snorts steam in your face*"],
			"hp": 1030, "walk": 3.0, "dash": 12.0, "jump": 18.0, "jump_x": 5.0, "no_jump": true,
			"body_half": 98.0, "hurt": Rect2(-108, -220, 216, 220),
			"super_cmd": "DF H",
			"normals": normals(0.98, 1, 98.0),
			"specials": {
				"sn": Moves.lunge("Bull Rush", {"dmg": 88, "startup": 16, "active": 12, "dash": [10, 32, 17.0],
					"box": Rect2(90, -230, 160, 170), "launch": Vector2(10.0, -11.0), "recovery": 32}),
				"sf": Moves.projectile("Poseidon's Tide", {"anim": "summon", "startup": 16, "recovery": 26,
					"proj": {"kind": "wave", "vx": 7.5, "w": 110.0, "h": 110.0, "anchor": "ground", "ox": 140.0,
						"life": 120, "dmg": 58, "level": "low"}}),
				"sd": Moves.custom("Horn Toss", {"anim": "upper", "startup": 7, "active": 8, "recovery": 22,
					"dmg": 102, "chip": 10, "hitstun": 20, "blockstun": 14, "box": Rect2(80, -280, 140, 250),
					"launch": Vector2(5.0, -17.0), "inv": [1, 6], "stop": 10, "ai": "aa"}),
			},
			"super": Moves.super_move(Moves.flurry("Wrath of Minos", {"anim": "lunge", "startup": 10, "active": 36,
				"hits": 6, "gap": 6, "dmg": 50, "chip": 6, "dash": [10, 46, 14.0], "box": Rect2(80, -240, 210, 240),
				"recovery": 28})),
			"voice": 0.45, "element": "water", "win": "win",
		},
		{
			"id": "cerberus", "name": "Cerberus", "title": "Hound of Hades", "style": "Beast",
			"tagline": "Three heads. One very good boy. Zero mercy.",
			"quotes": ["*WOOF WOOF WOOF*", "*three heads, one howl*"],
			"hp": 1060, "walk": 4.4, "dash": 12.5, "jump": 19.0, "jump_x": 6.5,
			"body_half": 92.0, "hurt": Rect2(-102, -222, 204, 222),
			"super_cmd": "DF H",
			"normals": normals(0.98, 0, 92.0),
			"specials": {
				"sn": Moves.projectile("Hellfire Breath", {"startup": 13, "recovery": 24,
					"proj": {"kind": "hellfire", "vx": 9.5, "dmg": 22, "hits": 3, "gap": 6, "w": 70.0, "h": 80.0,
						"oy": -170.0, "ox": 130.0, "life": 100}}),
				"sf": Moves.flurry("Triple Bite", {"anim": "jab", "startup": 9, "active": 16, "hits": 3, "gap": 6,
					"dmg": 38, "chip": 4, "dash": [8, 22, 5.0], "box": Rect2(80, -240, 150, 150)}),
				"sd": Moves.uppercut("Leaping Bite", {"dmg": 94, "box": Rect2(70, -320, 140, 260)}),
			},
			"super": Moves.super_move(Moves.flurry("Gates of Hades", {"startup": 6, "active": 38, "hits": 9, "gap": 4,
				"dmg": 34, "chip": 4, "dash": [6, 40, 6.0], "box": Rect2(70, -250, 200, 220), "recovery": 26})),
			"voice": 0.6, "element": "soulfire", "win": "win",
		},
	]
