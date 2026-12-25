class_name Guests
extends RefCounted

# Fighters who don't belong in ancient Greece at all. They play like anyone
# else, but stay off every screen until they're invited (Cheats), so they're
# kept out of Roster.all() and Looks.ORDER. They have no Story Mode.

const IDS := ["captain", "rex"]

const LOOKS := {
	"captain": {
		"skin": Color("e8b48a"), "hair": Color("5a3a22"), "hair_style": "short",
		"headgear": "hockey", "gear_col": Color("1c1c22"),
		"outfit": "jersey", "cloth": Color("14285a"), "stripe": Color("ffffff"), "trim": Color("9aa3b2"),
		"skirt_col": Color("14285a"), "skirt": 0.62,
		"arms": "sleeve", "arm_col": Color("1c1c22"), "legs": "skates", "leg_col": Color("14285a"),
		"weapon": "stick", "weapon_col": Color("d8b078"),
		"bulk": 1.16, "scale": 1.02,
	},
	# Drawn by RexArt.
	"rex": {"beast": "rex", "scale": 1.0, "body": Color("5a9a4a"), "belly": Color("e4dc9a"), "stripe": Color("2f6a3a"),
		"eye": Color("ffd23a"), "head_pt": Vector2(118, -252)},
}

# Outfits after the first look (which is the "home" name in NAMES).
const NAMES := {"captain": "Home Blues", "rex": "Jungle Green"}
const COSTUMES := {
	"captain": [
		{"name": "Away Whites", "cloth": Color("f4f6fa"), "stripe": Color("14285a"), "leg_col": Color("f4f6fa")},
	],
	"rex": [
		{"name": "Volcano", "body": Color("c8502e"), "belly": Color("f6cf8a"), "stripe": Color("6a1e1a"), "eye": Color("fff07a")},
		{"name": "Midnight", "body": Color("4a4a86"), "belly": Color("b8c4ea"), "stripe": Color("23234e"), "eye": Color("8affc8")},
	],
}

const LINES := {
	"captain": {
		"intro": ["Is there a rink around here? No? I'll make do.",
			"Swords? Spears? That's two minutes for high-sticking.",
			"I left my car running. Let's make it quick."],
		"win": ["Good game. Handshake line?", "He shoots, he scores. You were the net."],
		"super": "GET 'EM, THUNDERPAWS!",
		"perfect": "That's a shutout, folks!",
		"comeback": "Never leave before the third period!",
	},
	"rex": {
		"intro": ["*ROOOAR* (He says hello.)", "*sniffs* ...Snack?", "*tries to crack his knuckles. Can't reach.*"],
		"win": ["*tries to clap. Gives up. Roars instead.*", "*burp* (It was the size of a chariot.)"],
		"super": "CHOMP TIME!",
		"perfect": "*a very smug little wave*",
		"comeback": "*extinction? AGAIN? No thank you.*",
	},
}


static func defs() -> Array:
	var check := {"anim": "check", "dash": [3, 6, 5.0]}
	return [
		{
			"id": "captain", "name": "Captain", "title": "A Long Way From the Rink", "style": "Checking sniper",
			"tagline": "Brought a stick to a spear fight. Winning anyway.",
			"quotes": ["Good game. Handshake line?", "He shoots, he scores."],
			"hp": 1030, "walk": 4.4, "dash": 12.0, "jump": 21.0, "jump_x": 6.2,
			"super_cmd": "FD K",
			"normals": Moves.normals("swing", 1.02, 0, {
				"5P": check.merged({"box": Rect2(20, -226, 100, 92), "startup": 4, "recovery": 6}),
				"2P": {"box": Rect2(30, -150, 112, 60)},
			}),
			"specials": {
				# Neutral goes for the ribs, forward or back for the head: duck that one.
				"sn": Moves.projectile("Slap Shot", {"anim": "slap", "startup": 14, "recovery": 27,
					"proj": {"kind": "puck", "vx": 14.0, "dmg": 56, "w": 42.0, "h": 24.0, "oy": -150.0, "ox": 110.0}}),
				"sf": Moves.projectile("Top Shelf", {"anim": "slap", "startup": 17, "recovery": 28,
					"proj": {"kind": "puck", "vx": 16.0, "dmg": 64, "w": 42.0, "h": 24.0, "oy": -238.0, "ox": 110.0, "level": "high"}}),
				"sd": Moves.custom("Hip Check", {"anim": "tackle", "startup": 6, "active": 7, "recovery": 24, "dmg": 92, "chip": 9,
					"hitstun": 20, "blockstun": 13, "box": Rect2(10, -270, 118, 230), "launch": Vector2(6.5, -14.0),
					"dash": [4, 12, 7.0], "inv": [1, 7], "stop": 10, "ai": "aa"}),
			},
			"super": Moves.super_move(Moves.projectile("Thunderpaws", {"anim": "summon", "startup": 11, "recovery": 36,
				"proj": {"kind": "hamster", "vx": 13.0, "w": 92.0, "h": 78.0, "ox": 80.0, "anchor": "ground", "life": 150,
					"hits": 5, "gap": 4, "dmg": 58, "chip": 6, "pierce": true}})),
			"voice": 1.12, "element": "ice", "win": "win_raise",
		},
		{
			"id": "rex", "name": "Rex", "title": "66 Million Years Late", "style": "Heavy close-up",
			"tagline": "Big head. Big feet. Please don't mention the arms.",
			"quotes": ["*ROOOAR*", "*tries to clap. Gives up.*"],
			"hp": 1060, "walk": 3.6, "dash": 11.5, "jump": 19.0, "jump_x": 5.6,
			"body_half": 62.0, "hurt": Rect2(-70, -262, 146, 262), "beast": true,
			"super_cmd": "BF K",
			"normals": Moves.normals("fist", 1.0, 0, {
				# Those arms: quick, but he has to be right on top of you.
				"5P": {"anim": "arms", "startup": 3, "recovery": 6, "dmg": 26, "box": Rect2(40, -205, 82, 70)},
				"2P": {"anim": "arms", "startup": 3, "recovery": 6, "dmg": 22, "box": Rect2(40, -170, 82, 70)},
				"jP": {"anim": "arms", "box": Rect2(30, -205, 92, 90)},
				# Those legs, on the other hand.
				"5K": {"anim": "stomp", "startup": 8, "recovery": 14, "dmg": 72, "push": 9.0, "box": Rect2(50, -160, 142, 100)},
				"2K": {"anim": "low", "startup": 7, "recovery": 13, "dmg": 56, "box": Rect2(50, -62, 122, 58)},
				"jK": {"anim": "air", "dmg": 72, "box": Rect2(10, -110, 122, 90)},
				"5H": {"anim": "chomp", "startup": 11, "recovery": 21, "dmg": 92, "box": Rect2(70, -270, 162, 130)},
				"2H": {"anim": "tail_low", "startup": 12, "recovery": 25, "dmg": 74, "box": Rect2(50, -100, 190, 96)},
				"jH": {"anim": "chomp", "dmg": 82, "box": Rect2(60, -250, 150, 140)},
			}),
			"specials": {
				"sn": Moves.custom("Tail Whip", {"anim": "tail", "startup": 14, "active": 6, "recovery": 23, "dmg": 90, "chip": 10,
					"hitstun": 22, "blockstun": 15, "push": 11.0, "kd": true, "launch": Vector2(8.0, -8.0), "stop": 10,
					"box": Rect2(50, -200, 210, 120), "ai": "rush"}),
				"sf": Moves.custom("Stampede Tail", {"anim": "tail", "startup": 19, "active": 7, "recovery": 25, "dmg": 94, "chip": 11,
					"hitstun": 22, "blockstun": 14, "push": 10.0, "kd": true, "launch": Vector2(9.0, -9.0), "stop": 10,
					"dash": [3, 20, 13.0], "pinv": [3, 20], "box": Rect2(50, -200, 200, 120), "ai": "zone"}),
				"sd": Moves.custom("Tail Upswing", {"anim": "tail_up", "startup": 7, "active": 9, "recovery": 24, "dmg": 96, "chip": 10,
					"hitstun": 20, "blockstun": 14, "box": Rect2(20, -350, 190, 260), "launch": Vector2(4.5, -17.0),
					"inv": [1, 7], "stop": 10, "ai": "aa"}),
			},
			"super": Moves.super_move(Moves.flurry("Super Chomp", {"anim": "chomp", "startup": 10, "active": 36, "hits": 4, "gap": 9,
				"dmg": 82, "chip": 9, "stop": 9, "dash": [6, 44, 7.5], "box": Rect2(40, -280, 200, 200), "recovery": 28})),
			"voice": 0.48, "element": "earth", "win": "win",
		},
	]
