class_name Looks
extends RefCounted

# What each fighter looks like. Pure art data, read by Rig; gameplay lives in
# roster.gd. See rig.gd for what each key does.

const L := {
	"zeus": {
		"skin": Color("e8b085"), "hair": Color("f2f2f2"), "hair_style": "curly", "beard": "curly",
		"headgear": "laurel", "gear_col": Color("e8c14a"),
		"outfit": "bare", "skirt_col": Color("f4f1e6"), "trim": Color("e2b93b"), "sash": Color("f4f1e6"),
		"weapon": "bolt", "arms": "bracer", "metal": Color("e8c14a"), "legs": "sandals",
		"bulk": 1.2, "scale": 1.08,
	},
	"poseidon": {
		"skin": Color("c98a5e"), "hair": Color("1f6f7a"), "hair_style": "long", "beard": "curly", "beard_col": Color("2a8a94"),
		"headgear": "crown", "gear_col": Color("e8c14a"), "crest": Color("4fd0e0"),
		"outfit": "bare", "skirt_col": Color("1f7f8a"), "trim": Color("7fe0d0"),
		"weapon": "trident", "weapon_col": Color("e8c14a"), "arms": "bracer", "metal": Color("e8c14a"), "legs": "sandals",
		"bulk": 1.22, "scale": 1.1,
	},
	"hades": {
		"skin": Color("cfc8dc"), "hair": Color("1c1820"), "hair_style": "long", "beard": "short",
		"headgear": "crown", "gear_col": Color("4a4458"), "crest": Color("b04adf"), "eye_col": Color("7fe8ff"),
		"outfit": "chiton", "cloth": Color("2c2140"), "trim": Color("8a5ad0"),
		"cape": Color("1c1528"), "cape_trim": Color("8a5ad0"),
		"weapon": "bident", "weapon_col": Color("8a8a9a"), "legs": "boots", "leg_col": Color("2a2030"),
		"bulk": 1.02, "scale": 1.05,
	},
	"athena": {
		"female": true, "skin": Color("e9b98d"), "hair": Color("6a4426"), "hair_style": "long",
		"headgear": "helm", "gear_col": Color("e8c14a"), "crest": Color("3a6ad0"),
		"outfit": "armor", "metal": Color("e8c14a"), "skirt_col": Color("f4f1e6"), "trim": Color("3a6ad0"), "skirt": 0.8,
		"weapon": "spear", "shield": "gorgon", "shield_col": Color("3a6ad0"),
		"legs": "greaves", "arms": "bracer", "bulk": 0.98, "scale": 1.0,
	},
	"ares": {
		"skin": Color("b9764f"), "headgear": "corinthian", "gear_col": Color("5a4a42"), "crest": Color("c8201e"),
		"eye_col": Color("ff4a2a"),
		"outfit": "armor", "metal": Color("4a3c3c"), "skirt_col": Color("8a1a1a"), "trim": Color("c8201e"),
		"cape": Color("8a1a1a"), "weapon": "kopis", "weapon_col": Color("c8ccd6"),
		"legs": "greaves", "leg_col": Color("4a3c3c"), "arms": "bracer", "arm_col": Color("4a3c3c"),
		"pauldron": true, "bulk": 1.25, "scale": 1.08,
	},
	"artemis": {
		"female": true, "skin": Color("e5ad80"), "hair": Color("a8502a"), "hair_style": "ponytail",
		"headgear": "diadem", "gear_col": Color("d8dde8"),
		"outfit": "chiton", "cloth": Color("2f7a4f"), "trim": Color("d8dde8"), "one_shoulder": true, "skirt": 0.5,
		"weapon": "bow", "quiver": true, "legs": "boots", "leg_col": Color("6a4a2a"),
		"arms": "wrap", "arm_col": Color("6a4a2a"), "bulk": 0.86, "scale": 0.95,
	},
	"hermes": {
		"skin": Color("ebb58a"), "hair": Color("d8b04a"), "hair_style": "short",
		"headgear": "wingcap", "gear_col": Color("e8c14a"),
		"outfit": "chiton", "cloth": Color("eef4ff"), "trim": Color("4a9ae0"), "one_shoulder": true, "skirt": 0.45,
		"cape": Color("4a9ae0"), "cape_len": 74.0,
		"weapon": "caduceus", "legs": "wings", "leg_col": Color("e8c14a"), "bulk": 0.86, "scale": 0.97,
	},
	"achilles": {
		"skin": Color("e3a878"), "hair": Color("e0b84a"), "hair_style": "long",
		"headgear": "helm", "gear_col": Color("c9973a"), "crest": Color("c8201e"),
		"outfit": "armor", "metal": Color("c9973a"), "skirt_col": Color("a8201e"), "trim": Color("e8d8a0"),
		"cape": Color("a8201e"), "cape_len": 92.0,
		"weapon": "spear", "shield": "sun", "shield_col": Color("2a2a34"),
		"legs": "greaves", "arms": "bracer", "bulk": 1.1, "scale": 1.03,
	},
	"odysseus": {
		"skin": Color("d9a071"), "hair": Color("4a3222"), "hair_style": "short", "beard": "short",
		"headgear": "pilos", "gear_col": Color("b8a888"),
		"outfit": "chiton", "cloth": Color("7a6a3a"), "trim": Color("3a6a9a"), "one_shoulder": true,
		"weapon": "sword", "quiver": true, "arms": "wrap", "arm_col": Color("5a4630"), "legs": "sandals",
		"bulk": 1.02, "scale": 1.0,
	},
	"jason": {
		"skin": Color("e6b080"), "hair": Color("5a3a22"), "hair_style": "curly",
		"outfit": "armor", "metal": Color("e8e4d8"), "skirt_col": Color("3a6ad0"), "trim": Color("3a6ad0"),
		"cape": Color("e8b830"), "fleece": true, "cape_len": 112.0,
		"weapon": "sword", "legs": "greaves", "leg_col": Color("c9973a"), "arms": "bracer", "arm_col": Color("c9973a"),
		"bulk": 1.0, "scale": 1.0,
	},
	"atalanta": {
		"female": true, "skin": Color("d99a6c"), "hair": Color("8a2a1a"), "hair_style": "ponytail",
		"headgear": "headband", "crest": Color("f0e8d8"),
		"outfit": "chiton", "cloth": Color("e07a2a"), "trim": Color("f0e8d8"), "one_shoulder": true, "skirt": 0.42,
		"weapon": "none", "arms": "wrap", "arm_col": Color("f0e8d8"), "legs": "sandals",
		"bulk": 0.9, "scale": 0.97,
	},
	"heracles": {
		"skin": Color("c98d62"), "hair": Color("3a2616"), "beard": "short",
		"headgear": "lion", "gear_col": Color("d0a050"),
		"outfit": "bare", "skirt_col": Color("c09048"), "trim": Color("7a4a2a"),
		"cape": Color("c09048"), "cape_len": 104.0,
		"weapon": "club", "arms": "wrap", "arm_col": Color("7a4a2a"), "legs": "sandals",
		"bulk": 1.42, "scale": 1.14,
	},
	"hippolyta": {
		"female": true, "skin": Color("c68a5f"), "hair": Color("1c1418"), "hair_style": "braid",
		"headgear": "diadem", "gear_col": Color("e8c14a"),
		"outfit": "armor", "metal": Color("b8823a"), "skirt_col": Color("6a2a8a"), "trim": Color("e8c14a"), "belt": Color("e8c14a"),
		"weapon": "axe", "legs": "greaves", "arms": "bracer", "pauldron": true, "bulk": 1.02, "scale": 1.03,
	},
	"medusa": {
		"female": true, "skin": Color("9fc7a0"), "hair": Color("3f8a4f"), "headgear": "snakes",
		"eye_col": Color("ffe14a"),
		"outfit": "chiton", "cloth": Color("2a5a5a"), "trim": Color("d8b84a"), "skirt": 0.85,
		"weapon": "none", "arms": "bracer", "arm_col": Color("d8b84a"), "legs": "sandals", "leg_col": Color("d8b84a"),
		"bulk": 0.92, "scale": 1.0,
	},
	"medea": {
		"female": true, "skin": Color("dca577"), "hair": Color("1e1622"), "hair_style": "long",
		"headgear": "tiara", "gear_col": Color("f0c23a"), "eye_col": Color("9cff6a"),
		"outfit": "chiton", "cloth": Color("5a1e6e"), "trim": Color("f0c23a"), "skirt": 0.9,
		"cape": Color("1f5a3c"), "cape_len": 98.0,
		"weapon": "staff", "weapon_col": Color("9cff6a"),
		"arms": "bracer", "arm_col": Color("f0c23a"), "legs": "sandals", "leg_col": Color("f0c23a"),
		"bulk": 0.88, "scale": 0.98,
	},
	"persephone": {
		"female": true, "skin": Color("f0c4a0"), "hair": Color("3a1e2a"), "hair_style": "long",
		"headgear": "laurel", "gear_col": Color("f06a9a"), "eye_col": Color("c84a8a"),
		"outfit": "chiton", "cloth": Color("3a8a4a"), "trim": Color("f06a9a"), "skirt": 0.95,
		"cape": Color("2a1a3a"), "cape_trim": Color("f06a9a"), "cape_len": 96.0,
		"weapon": "staff", "weapon_col": Color("ff4a6a"),
		"arms": "bracer", "arm_col": Color("c9973a"), "legs": "sandals", "leg_col": Color("c9973a"),
		"bulk": 0.88, "scale": 0.97,
	},
	"kronos": {
		"skin": Color("a89c8c"), "hair": Color("d8d4cc"), "hair_style": "long", "beard": "long", "beard_col": Color("e0dcd4"),
		"headgear": "crown", "gear_col": Color("6a5a3a"), "crest": Color("f0c23a"), "eye_col": Color("ffb03a"),
		"outfit": "bare", "skirt_col": Color("3a2e24"), "trim": Color("c9973a"),
		"cape": Color("2a2030"), "cape_trim": Color("c9973a"), "cape_len": 120.0,
		"weapon": "scythe", "weapon_col": Color("d9dde6"),
		"arms": "bracer", "arm_col": Color("6a5a3a"), "metal": Color("6a5a3a"), "legs": "greaves", "leg_col": Color("6a5a3a"),
		"bulk": 1.36, "scale": 1.16,
	},
	"perseus": {
		"skin": Color("d8a070"), "hair": Color("2e1c16"), "hair_style": "curly",
		"headgear": "headband", "crest": Color("e8c14a"),
		"outfit": "armor", "metal": Color("b8c4d4"), "skirt_col": Color("1f6a72"), "trim": Color("e8c14a"),
		"cape": Color("b02a2e"), "cape_len": 88.0,
		"weapon": "harpe", "weapon_col": Color("e4e8f0"), "shield": "mirror", "shield_col": Color("a8d8ec"),
		"legs": "wings", "leg_col": Color("e8c14a"), "arms": "bracer", "arm_col": Color("e8c14a"),
		"bulk": 0.98, "scale": 1.0,
	},
	"hera": {
		"female": true, "skin": Color("e8b890"), "hair": Color("4a2418"), "hair_style": "bun",
		"headgear": "crown", "gear_col": Color("f0c23a"), "crest": Color("1fa8a0"), "eye_col": Color("2a8a9a"),
		"outfit": "chiton", "cloth": Color("f6f2ea"), "trim": Color("1f7fa8"), "skirt": 1.72,
		"cape": Color("14607e"), "cape_trim": Color("f0c23a"), "cape_len": 150.0,
		"weapon": "peacock", "weapon_col": Color("e8c14a"),
		"arms": "bracer", "arm_col": Color("f0c23a"), "legs": "sandals", "leg_col": Color("f0c23a"),
		"bulk": 0.92, "scale": 1.03,
	},
}

const ORDER := ["zeus", "poseidon", "hades", "athena", "ares", "artemis", "hermes",
	"achilles", "odysseus", "jason", "atalanta", "heracles", "hippolyta", "medusa", "medea",
	"persephone", "kronos", "perseus", "hera"]


# Two alternate costumes per fighter, after their classic look (costume 0).
# Each one changes only colors and clothing on top of the classic look; a
# null removes a key. Weapons, skin, build and size are never touched, so a
# fighter is always recognizable and plays exactly the same.
const COSTUMES := {
	"zeus": [
		{"name": "Storm King", "outfit": "chiton", "cloth": Color("34406a"), "skirt_col": Color("34406a"), "trim": Color("9ad8ff"),
			"sash": null, "headgear": "crown", "gear_col": Color("c9ccd6"), "crest": Color("7fd8ff"),
			"cape": Color("1f2640"), "cape_trim": Color("9ad8ff"), "cape_len": 118.0, "metal": Color("c9ccd6")},
		{"name": "Titan Slayer", "outfit": "armor", "metal": Color("c9973a"), "skirt_col": Color("5a2a8a"), "trim": Color("e8c14a"),
			"sash": null, "headgear": "helm", "gear_col": Color("c9973a"), "crest": Color("f2f2f2"),
			"pauldron": true, "legs": "greaves", "leg_col": Color("c9973a")},
	],
	"poseidon": [
		{"name": "Deep Trench", "outfit": "chiton", "one_shoulder": true, "cloth": Color("1c2a4a"), "skirt_col": Color("1c2a4a"), "trim": Color("4fd0e0"), "gear_col": Color("e8735a"),
			"crest": Color("ffd0a0"), "cape": Color("13324a"), "cape_trim": Color("4fd0e0"), "cape_len": 110.0, "metal": Color("7fa8b8")},
		{"name": "Atlantean Armor", "outfit": "armor", "metal": Color("3aa8a0"), "skirt_col": Color("e8e4d0"), "trim": Color("e8c14a"),
			"pauldron": true, "legs": "greaves", "leg_col": Color("3aa8a0")},
	],
	"hades": [
		{"name": "Lord of Riches", "cloth": Color("201c18"), "trim": Color("f0c23a"), "cape": Color("2a1e10"),
			"cape_trim": Color("f0c23a"), "gear_col": Color("f0c23a"), "crest": Color("ff8a2a"), "eye_col": Color("ffb04a"),
			"leg_col": Color("2a1e10")},
		{"name": "Helm of Darkness", "outfit": "armor", "metal": Color("3a3a46"), "skirt_col": Color("2c2140"), "trim": Color("6ae0a0"),
			"headgear": "corinthian", "gear_col": Color("2a2a34"), "crest": Color("6ae0a0"), "eye_col": Color("9affc8"),
			"cape": Color("121a16"), "cape_trim": Color("6ae0a0"), "pauldron": true, "legs": "greaves", "leg_col": Color("3a3a46")},
	],
	"athena": [
		{"name": "Goddess of Wisdom", "outfit": "chiton", "cloth": Color("f4f1e6"), "trim": Color("3a6ad0"), "skirt": 1.0,
			"headgear": "diadem", "gear_col": Color("e8c14a"), "cape": Color("3a6ad0"), "cape_len": 110.0,
			"legs": "sandals", "leg_col": Color("c9973a"), "arms": "bare"},
		{"name": "Night Owl", "metal": Color("8a94a8"), "skirt_col": Color("2a2a4a"), "trim": Color("c8ccd8"),
			"gear_col": Color("8a94a8"), "crest": Color("e8e8f0"), "shield_col": Color("2a2a4a")},
	],
	"ares": [
		{"name": "Black and Gold", "metal": Color("26222a"), "skirt_col": Color("1a1a1a"), "trim": Color("e8c14a"),
			"gear_col": Color("26222a"), "crest": Color("e8c14a"), "cape": Color("141218"), "cape_trim": Color("e8c14a"),
			"leg_col": Color("26222a"), "arm_col": Color("26222a"), "eye_col": Color("ffd04a")},
		{"name": "Berserker", "outfit": "bare", "skirt_col": Color("5a3a2a"), "trim": Color("c8201e"),
			"gear_col": Color("8a8a90"), "crest": Color("1a1a1a"), "metal": Color("8a8a90"), "cape": null,
			"arms": "wrap", "arm_col": Color("5a3a2a"), "legs": "boots", "leg_col": Color("5a3a2a")},
	],
	"artemis": [
		{"name": "Moonlight", "cloth": Color("2a3a6a"), "trim": Color("e8ecf8"), "gear_col": Color("e8ecf8"),
			"leg_col": Color("3a3050"), "arm_col": Color("3a3050"), "cape": Color("1a2244"), "cape_trim": Color("e8ecf8"), "cape_len": 90.0},
		{"name": "Winter Hunt", "cloth": Color("e8ecf0"), "trim": Color("7ab0d8"), "leg_col": Color("a89878"),
			"arm_col": Color("a89878"), "cape": Color("b8a890"), "fleece": true, "cape_len": 92.0},
	],
	"hermes": [
		{"name": "Express Delivery", "cloth": Color("c8302a"), "trim": Color("f0c23a"), "cape": Color("f0c23a"),
			"gear_col": Color("f0c23a")},
		{"name": "Trickster", "cloth": Color("2a2a3a"), "trim": Color("9a6ae0"), "cape": Color("1a1a2a"),
			"cape_trim": Color("9a6ae0"), "gear_col": Color("a8a8b8"), "leg_col": Color("a8a8b8")},
	],
	"achilles": [
		{"name": "Myrmidon", "metal": Color("2a2a30"), "gear_col": Color("2a2a30"), "crest": Color("e8c14a"),
			"skirt_col": Color("1a1a1a"), "trim": Color("c9973a"), "cape": Color("1a1a20"), "cape_trim": Color("c9973a"),
			"shield_col": Color("c9973a")},
		{"name": "Armor of Hephaestus", "metal": Color("f0c23a"), "gear_col": Color("f0c23a"), "crest": Color("f4f1e6"),
			"skirt_col": Color("f4f1e6"), "trim": Color("3a6ad0"), "cape": Color("3a6ad0"), "shield_col": Color("3a6ad0")},
	],
	"odysseus": [
		{"name": "King of Ithaca", "cloth": Color("6a2a5a"), "trim": Color("e8c14a"), "headgear": "crown",
			"gear_col": Color("e8c14a"), "crest": Color("c8201e"), "cape": Color("4a1a3a"), "cape_len": 100.0},
		{"name": "Veteran of Troy", "outfit": "armor", "metal": Color("9a7a4a"), "skirt_col": Color("3a6a9a"), "trim": Color("e8d8a0"),
			"headgear": "helm", "gear_col": Color("9a7a4a"), "crest": Color("3a6a9a"), "legs": "greaves", "leg_col": Color("9a7a4a")},
	],
	"jason": [
		{"name": "Argonaut", "outfit": "chiton", "cloth": Color("e8e4d8"), "trim": Color("2a4a8a"), "one_shoulder": true,
			"skirt": 0.5, "skirt_col": null, "headgear": "headband", "crest": Color("2a4a8a"),
			"legs": "sandals", "leg_col": Color("7a4a2a"), "arms": "wrap", "arm_col": Color("7a4a2a")},
		{"name": "Prince of Iolcos", "metal": Color("c9973a"), "skirt_col": Color("8a1a4a"), "trim": Color("e8c14a"),
			"headgear": "crown", "gear_col": Color("e8c14a"), "crest": Color("8a1a4a"), "leg_col": Color("e8c14a"), "arm_col": Color("e8c14a")},
	],
	"atalanta": [
		{"name": "Calydonian Hunt", "cloth": Color("6a4a2e"), "trim": Color("c8a060"), "crest": Color("c8a060"),
			"cape": Color("8a5a3a"), "fleece": true, "cape_len": 78.0, "arm_col": Color("c8a060"),
			"legs": "boots", "leg_col": Color("4a3020")},
		{"name": "Golden Apple", "cloth": Color("f0c23a"), "trim": Color("c8302a"), "crest": Color("c8302a"),
			"arm_col": Color("c8302a"), "leg_col": Color("c8302a")},
	],
	"heracles": [
		{"name": "Olympian", "headgear": "laurel", "gear_col": Color("e8c14a"), "skirt_col": Color("f4f1e6"), "trim": Color("e8c14a"),
			"cape": Color("c8302a"), "cape_len": 110.0, "sash": Color("c8302a"), "arms": "bracer", "arm_col": Color("e8c14a")},
		{"name": "Bronze Champion", "outfit": "armor", "metal": Color("9a6a3a"), "skirt_col": Color("5a3a2a"), "trim": Color("c8a060"),
			"pauldron": true, "legs": "greaves", "leg_col": Color("9a6a3a"), "arm_col": Color("9a6a3a")},
	],
	"hippolyta": [
		{"name": "Amazon Raider", "outfit": "chiton", "cloth": Color("a83a2a"), "trim": Color("e8c14a"), "one_shoulder": true,
			"skirt": 0.45, "skirt_col": null, "pauldron": false, "cape": Color("c89848"), "fleece": true, "cape_len": 80.0,
			"legs": "boots", "leg_col": Color("5a3a2a"), "arms": "wrap", "arm_col": Color("5a3a2a")},
		{"name": "Queen of Themiscyra", "metal": Color("dcdce6"), "skirt_col": Color("1a4a6a"), "trim": Color("e8c14a"),
			"headgear": "crown", "gear_col": Color("e8c14a"), "crest": Color("3a9ad0"), "cape": Color("1a4a6a")},
	],
	"medusa": [
		{"name": "Crimson Coils", "hair": Color("c84a2a"), "cloth": Color("3a1a1e"), "trim": Color("e8c14a")},
		{"name": "Golden Scales", "hair": Color("2a6a5a"), "cloth": Color("c99a2a"), "trim": Color("2a5a4a"),
			"arm_col": Color("2a5a4a"), "leg_col": Color("2a5a4a")},
	],
	"medea": [
		{"name": "Daughter of the Sun", "cloth": Color("c8302a"), "trim": Color("f0c23a"), "cape": Color("f08a2a"),
			"cape_trim": Color("f0c23a"), "eye_col": Color("ffb04a"), "weapon_col": Color("ffb04a")},
		{"name": "Hecate's Witch", "cloth": Color("1a1a24"), "trim": Color("9cff6a"), "cape": Color("2a1a3a"),
			"cape_trim": Color("9cff6a"), "gear_col": Color("c8ccd8"), "arm_col": Color("c8ccd8"), "leg_col": Color("c8ccd8")},
	],
	"persephone": [
		{"name": "Queen of Shades", "cloth": Color("2a1e3a"), "trim": Color("b04adf"), "gear_col": Color("8a6ad0"),
			"cape": Color("120c1c"), "cape_trim": Color("b04adf"), "headgear": "crown", "crest": Color("ff4a6a"),
			"arm_col": Color("8a8a9a"), "leg_col": Color("8a8a9a")},
		{"name": "Maiden of Spring", "cloth": Color("f4f1e6"), "trim": Color("7ad05a"), "gear_col": Color("ffd04a"),
			"cape": Color("7ad05a"), "cape_trim": Color("f4f1e6"), "arm_col": Color("7ad05a"), "leg_col": Color("7ad05a")},
	],
	"kronos": [
		{"name": "Golden Age", "skirt_col": Color("f4f1e6"), "trim": Color("e8c14a"), "gear_col": Color("e8c14a"),
			"crest": Color("fff3d6"), "cape": Color("c9902a"), "cape_trim": Color("fff3d6"), "metal": Color("e8c14a"),
			"arm_col": Color("e8c14a"), "leg_col": Color("e8c14a")},
		{"name": "Lord of Tartarus", "outfit": "armor", "metal": Color("2a2630"), "skirt_col": Color("4a1a1a"), "trim": Color("ff6a2a"),
			"gear_col": Color("2a2630"), "crest": Color("ff6a2a"), "cape": Color("1a1014"), "cape_trim": Color("ff6a2a"),
			"pauldron": true, "arm_col": Color("2a2630"), "leg_col": Color("2a2630")},
	],
	"perseus": [
		{"name": "Prince of Argos", "outfit": "chiton", "one_shoulder": true, "cloth": Color("f4f1e6"), "trim": Color("3a6ad0"),
			"skirt": 0.5, "skirt_col": null, "cape": Color("3a6ad0"), "headgear": "laurel", "gear_col": Color("e8c14a")},
		{"name": "Cap of Hades", "metal": Color("3a3a4a"), "skirt_col": Color("2c2140"), "trim": Color("8a5ad0"),
			"cape": Color("1c1528"), "cape_trim": Color("8a5ad0"), "headgear": "helm", "gear_col": Color("3a3a4a"), "crest": Color("8a5ad0"),
			"leg_col": Color("8a8a9a"), "arm_col": Color("3a3a4a")},
	],
	"hera": [
		{"name": "Peacock Throne", "cloth": Color("14607e"), "trim": Color("f0c23a"), "cape": Color("1f8a5a"), "cape_trim": Color("7fe0d0"),
			"crest": Color("7fe0d0")},
		{"name": "Wedding Day", "cloth": Color("fbe4ea"), "trim": Color("c8a04a"), "cape": Color("fffaf4"), "cape_trim": Color("e89ab0"),
			"headgear": "laurel", "gear_col": Color("e89ab0")},
	],
}
const COSTUME_COUNT := 3  # the classic look and the two above, open to everyone
# Two more for each fighter that have to be earned (Progress): Olympian Gold
# (finish Story Mode as them) and Marble Statue (win a Tournament as them).
const ALL_COSTUMES := 5
const EARNED := ["Olympian Gold", "Marble Statue"]
const _COLOR_KEYS := ["cloth", "skirt_col", "metal", "gear_col", "trim", "cape", "cape_trim", "arm_col", "leg_col",
	"sash", "belt", "crest", "shield_col"]

static var _dressed := {}


# How many outfits a fighter has in all, and how many need no earning.
static func outfits(id: String) -> int:
	return Guests.COSTUMES[id].size() + 1 if Guests.LOOKS.has(id) else ALL_COSTUMES


static func free_outfits(id: String) -> int:
	return mini(COSTUME_COUNT, outfits(id))


# The name of costume `c` (0 is the classic look).
static func costume_name(id: String, c: int) -> String:
	if Guests.LOOKS.has(id):
		return Guests.NAMES[id] if c == 0 else Guests.COSTUMES[id][c - 1]["name"]
	if c >= COSTUME_COUNT:
		return EARNED[c - COSTUME_COUNT]
	return "Classic" if c == 0 else COSTUMES[id][c - 1]["name"]


# Fighter `id` in costume `c`: the classic look with the costume's changes.
static func dress(id: String, c: int) -> Dictionary:
	var guest: bool = Guests.LOOKS.has(id)
	var classic: Dictionary = Guests.LOOKS[id] if guest else L[id]
	if c <= 0:
		return classic
	var key := "%s/%d" % [id, c]
	if not _dressed.has(key):
		var look: Dictionary = classic.duplicate()
		var changes: Dictionary = Guests.COSTUMES[id][c - 1] if guest else COSTUMES[id][c - 1] if c < COSTUME_COUNT else _earned(id, c)
		for k: String in changes:
			if k == "name":
				continue
			if changes[k] == null:
				look.erase(k)
			else:
				look[k] = changes[k]
		_dressed[key] = look
	return _dressed[key]


# The earned costumes, made from the classic look: everything gilded, or the
# whole fighter carved in marble.
static func _earned(id: String, c: int) -> Dictionary:
	var out := {}
	var gold := c == COSTUME_COUNT
	for k: String in _COLOR_KEYS:
		if L[id].has(k) or k in ["trim", "gear_col"]:
			var dark: bool = k in ["skirt_col", "cloth", "cape"]
			if gold:
				out[k] = Color("b8862a") if dark else Color("f0c23a")
			else:
				out[k] = Color("d8d2c6") if dark else Color("ece8e0")
	if gold:
		out["trim"] = Color("fff3d6")
		out["cape_trim"] = Color("fff3d6")
		if L[id].has("cape"):
			out["cape"] = Color("c9902a")
		out["weapon_col"] = Color("f0c23a")
	else:
		for k in ["skin", "hair", "beard_col", "weapon_col"]:
			out[k] = Color("e4e0d8") if k == "skin" else Color("d0cac0")
		out["eye_col"] = Color("c8c2b8")
	return out
