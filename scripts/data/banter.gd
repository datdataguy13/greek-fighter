class_name Banter
extends RefCounted

# What fighters say outside story mode (story.gd has the story's own talk).
#
# Per fighter, in LINES:
#   intro     said at the face-off before a fight, when no matchup line fits
#   win       extra win quotes, on top of the roster's "quotes"
#   super     shouted when their super starts
#   perfect   after winning a round without being touched
#   comeback  after winning a round with almost no health left
#
# PAIRS are face-offs for fighters the myths connect: the first fighter
# speaks first, then they take turns. WIN_VS replaces the win quote when one
# fighter beats that particular opponent. MIRROR is for a fighter against
# themselves ({name} becomes the fighter's name).

const LINES := {
	"zeus": {
		"intro": ["Kneel, and I'll only use the SMALL thunderbolt.",
			"A challenger! Hera did say I needed a hobby.",
			"Let's be quick. I have a feast at six and a smiting at seven."],
		"win": ["Olympus thanks you for your donation of dignity.",
			"Lightning never strikes twice? I do. Constantly."],
		"super": "BEHOLD! Mostly volts!",
		"perfect": "Not a scratch. Someone make a statue of this.",
		"comeback": "All part of my divine plan. Probably.",
	},
	"poseidon": {
		"intro": ["I've drowned bigger things than you. Before breakfast.",
			"Smell that? Salt. And fear. Mostly fear.",
			"My brother got the sky. I got THIS. Lucky you."],
		"win": ["Go and towel off. You've been thoroughly soaked.",
			"Low tide for you. Permanently."],
		"super": "SURF'S UP!",
		"perfect": "Not a drop on me.",
		"comeback": "The tide always turns. That's literally my job.",
	},
	"hades": {
		"intro": ["Let's be quick. I've got a queue of souls out the door.",
			"The Underworld has great reviews. Nobody ever leaves.",
			"Cerberus says hi. All three of him."],
		"win": ["Take a number. The queue is quite long.",
			"I'll have your paperwork ready."],
		"super": "Doors open! Everybody in!",
		"perfect": "Death, taxes and me. Undefeated.",
		"comeback": "I've been dead tired before. Never stopped me.",
	},
	"athena": {
		"intro": ["I've prepared notes on you. They're not flattering.",
			"Shall we? I've already planned your mistakes.",
			"Brute force? How original. How doomed."],
		"win": ["Strategy: one. You: zero.",
			"I'd explain how I won, but there'd be a test."],
		"super": "Lesson time!",
		"perfect": "Flawless. Exactly as calculated.",
		"comeback": "Calculated. Every bit of it. Shush.",
	},
	"ares": {
		"intro": ["FIGHT! FIGHT! ...Oh, it's ME fighting. EVEN BETTER!",
			"I brought snacks. They're swords.",
			"No talking! Only HITTING!"],
		"win": ["MORE! WHO'S NEXT?!",
			"Good fight. Do it again. NOW."],
		"super": "WAAAAAAR!",
		"perfect": "Not a scratch? BORING! Again!",
		"comeback": "PAIN IS JUST WAR SAYING HELLO!",
	},
	"artemis": {
		"intro": ["Hold still. It's more polite.",
			"I hunt by moonlight. You'll do in daylight.",
			"Three steps closer and you're a trophy."],
		"win": ["Clean shot. As always.",
			"I'd hang you on the wall, but you're not much of a trophy."],
		"super": "The hunt is on!",
		"perfect": "Never touched me. They never do.",
		"comeback": "A wounded hunter is the dangerous kind.",
	},
	"hermes": {
		"intro": ["Quick fight? I'm on the clock.",
			"Package for you! It's a beating. Sign here.",
			"I'll be done before you finish blinking. Go on, blink."],
		"win": ["Signed, sealed, delivered. Thrashed.",
			"Rate your delivery? Five stars? Five stars."],
		"super": "EXPRESS DELIVERY!",
		"perfect": "Didn't even scuff the sandals.",
		"comeback": "A late delivery is still a delivery!",
	},
	"achilles": {
		"intro": ["The bards are already writing this. Try to look heroic.",
			"Aim high. Seriously. Aim HIGH.",
			"Glory or death. You've got the second one."],
		"win": ["Another verse for the epic.",
			"Immortal glory. You're welcome to watch."],
		"super": "FOR PATROCLUS!",
		"perfect": "Untouchable. Almost literally.",
		"comeback": "NEARLY invincible. Still counts!",
	},
	"odysseus": {
		"intro": ["My name? Nobody. Remember that.",
			"It took me ten years to get home. I can spare you ten seconds.",
			"I have a plan. Several. They all end with you on the floor."],
		"win": ["Penelope will love this story. I'll add a sea monster.",
			"You fought bravely. Against Nobody."],
		"super": "String THAT bow, suitors!",
		"perfect": "Clever beats strong. Every time.",
		"comeback": "I've been shipwrecked worse than this.",
	},
	"jason": {
		"intro": ["Right! Who's ready to be quested?",
			"I've got a ship, a crew and a fleece. What have you got?",
			"Let's make it quick. The Argonauts are on lunch."],
		"win": ["Another adventure for the logbook!",
			"Nailed it. Mostly by myself, this time."],
		"super": "ALL HANDS ON DECK!",
		"perfect": "The captain is still shipshape!",
		"comeback": "Every good quest has a scary middle bit.",
	},
	"atalanta": {
		"intro": ["Ready? Set? You're already too late.",
			"I'll give you a head start. It won't help.",
			"Throw me an apple and I might wait. Might."],
		"win": ["Finish line. You're still at the start.",
			"Rematch? I'll walk this time. Backwards."],
		"super": "Catch me if you can!",
		"perfect": "Never laid a finger on me. Never could.",
		"comeback": "Second wind? I've got about forty.",
	},
	"heracles": {
		"intro": ["Is this a labor? Feels like a labor.",
			"I'll try not to break you. No promises.",
			"I strangled snakes in my cradle. What did YOU do as a baby?"],
		"win": ["Labor fourteen: done. Who's counting? Me.",
			"Good workout. Got anything heavier?"],
		"super": "HERE COMES LABOR THIRTEEN!",
		"perfect": "Didn't even break a sweat. Or you. Much.",
		"comeback": "Still easier than cleaning the stables!",
	},
	"hippolyta": {
		"intro": ["The Amazons do not lose. We have checked.",
			"You may kneel now, or after. After hurts more.",
			"I wear the war-belt. You're welcome to try for it."],
		"win": ["The queen remains the queen.",
			"Tell your friends. Warn them, really."],
		"super": "AMAZONS, WITH ME!",
		"perfect": "Not a scratch on the crown.",
		"comeback": "A queen doesn't fall. She kneels to pick up her axe.",
	},
	"medusa": {
		"intro": ["Don't look at me. No, really. Don't.",
			"My hair has opinions about you. Hissy ones.",
			"Stay a while. Stay forever, actually."],
		"win": ["I'll put you by the fountain. You'll love it there.",
			"Stone cold. Literally."],
		"super": "LOOK AT ME!",
		"perfect": "Not a scale out of place.",
		"comeback": "The snakes were only warming up.",
	},
	"medea": {
		"intro": ["I brought tea. Don't drink the tea.",
			"I've tamed fire-breathing bulls. You're just loud.",
			"Hold still. This spell needs a volunteer."],
		"win": ["The potion worked. They always do.",
			"Next time, read the label."],
		"super": "Grandfather Helios, lend me a ride!",
		"perfect": "Not a hair out of place. That's magic.",
		"comeback": "Desperation is just magic running late.",
	},
	"persephone": {
		"intro": ["Six months up here, six down there. You picked the wrong half.",
			"Have a pomegranate. Everyone loves my pomegranates. Once.",
			"Mother says I should be nicer. Mother isn't here."],
		"win": ["Flowers on your grave. I'll pick them myself.",
			"Spring is here. You are not."],
		"super": "Bloom where you're buried!",
		"perfect": "Not a petal out of place.",
		"comeback": "Things grow back. I always do.",
	},
	"kronos": {
		"intro": ["I swallowed five gods once. You're barely an appetizer.",
			"Tick. Tock. Your time is nearly up.",
			"The Titans ruled before your gods could crawl. Kneel."],
		"win": ["Time devours all things. You were a quick snack.",
			"The Golden Age returns. You're not invited."],
		"super": "THE AGE OF TITANS IS NOW!",
		"perfect": "Untouched. As it was in the beginning.",
		"comeback": "I have waited eons. A little pain is nothing.",
	},
	"perseus": {
		"intro": ["Shield from Athena, sandals from Hermes, confidence from me.",
			"Don't look in the bag. Seriously. Do NOT look in the bag.",
			"I once saved a princess from a sea monster. You're smaller."],
		"win": ["Another one for the statue collection.",
			"Never fight a hero with a full bag."],
		"super": "Eyes on THIS!",
		"perfect": "Not a smudge on the shield.",
		"comeback": "Always read the instructions on borrowed gear.",
	},
	"hera": {
		"intro": ["I am the Queen of Olympus. You may begin apologizing.",
			"Do sit down. On the floor. Face first.",
			"I have a list of people who annoyed me. Guess who's next."],
		"win": ["I'd say 'no hard feelings', but I have several.",
			"Clean this up. Not you, dear. You're the mess."],
		"super": "I SEE EVERYTHING!",
		"perfect": "Not a feather out of place.",
		"comeback": "You'll find I hold on. To everything. Forever.",
	},
}

const PAIRS := [
	["achilles", "odysseus", ["You tricked me into this war, Odysseus.",
		"You were hiding in a DRESS, Achilles. I was helping.",
		"We agreed never to mention the dress."]],
	["poseidon", "zeus", ["I'm OLDER than you, little brother.",
		"You spent your childhood inside Dad. It doesn't count."]],
	["zeus", "hades", ["Hades! Still living in the basement?",
		"It's an UNDERWORLD, Zeus. It has a river."]],
	["athena", "ares", ["Brother. Here to lose to me again?",
		"That was ONE time! Two. THREE, MAX!"]],
	["zeus", "athena", ["My favourite daughter! Go easy on your old dad.",
		"I was born out of your headache, Father. I owe you one."]],
	["poseidon", "athena", ["Athens should have been MINE.",
		"They chose an olive tree over a salt spring. Take the hint."]],
	["medusa", "athena", ["You. You did THIS to my hair.",
		"And it's still the most interesting thing about you."]],
	["poseidon", "odysseus", ["You blinded my son, Odysseus.",
		"He was EATING my crew! ...Lovely eye, though. Really."]],
	["jason", "medea", ["Medea, darling! About the fleece credit...",
		"Say 'darling' again. I dare you."]],
	["heracles", "hippolyta", ["I just need the belt. It's for a labor.",
		"Everyone 'just needs the belt'."]],
	["heracles", "hades", ["I borrowed your dog once. Remember?",
		"You gave him back with FLEAS."]],
	["jason", "heracles", ["You left the Argo halfway through the quest!",
		"I was looking for Hylas! He was RIGHT THERE!"]],
	["ares", "hippolyta", ["Daughter! Show me what you've got!",
		"Hello, Father. I won't hold back."]],
	["hippolyta", "achilles", ["My sister Penthesilea fought you at Troy.",
		"The bravest warrior I ever faced.",
		"Then meet her big sister."]],
	["atalanta", "hermes", ["Race you to the end of this fight.",
		"I'd win, but I'm on my lunch break.",
		"That's what the slow ones always say."]],
	["artemis", "atalanta", ["My best huntress. Show me what I taught you.",
		"You taught me never to miss. Sorry in advance."]],
	["odysseus", "athena", ["My lady. You won't be helping me this time, will you?",
		"Wisdom is knowing when to stop helping."]],
	["hermes", "odysseus", ["Remember that herb I gave you for Circe? You owe me.",
		"Put it on my tab, Hermes."]],
	["medea", "hades", ["I've sent you a lot of customers, you know.",
		"I know. The paperwork, Medea. THE PAPERWORK."]],
	["persephone", "hades", ["Dear. You left your helmet in the bath again.",
		"Can we NOT do this in front of the mortals?"]],
	["persephone", "zeus", ["Father. You let him kidnap me. Over a POMEGRANATE.",
		"In my defence, I was very busy that week."]],
	["kronos", "zeus", ["My son. My youngest. My mistake.",
		"You ate my brothers and sisters, Dad.",
		"And I'd do it again. Come here."]],
	["kronos", "poseidon", ["You were delicious, Poseidon. Salty.",
		"Thousands of years in your stomach. It was NOT roomy."]],
	["kronos", "hades", ["Hades. My firstborn. Still sulking in the dark?",
		"You locked me in your belly, Father. I LIKE the dark now."]],
	["kronos", "heracles", ["The mortal who held up the sky. Hold up THIS.",
		"Atlas sends his regards. He's still holding it, by the way."]],
	["persephone", "kronos", ["Grandfather. You're looking... ancient.",
		"Respect your elders, girl. I've eaten better than you."]],
	["medusa", "perseus", ["Is that supposed to be MY head in your bag?",
		"It's a replica. The gift shop had a sale.",
		"My nose is NOT that big."]],
	["hermes", "perseus", ["Those are my spare sandals. You said ONE weekend.",
		"Define 'weekend'."]],
	["hades", "perseus", ["My cap. Hand it over.",
		"What cap? I don't see a cap. Nobody does."]],
	["athena", "perseus", ["You've scratched my shield, Perseus.",
		"That's not a scratch, my lady. That's history."]],
	["zeus", "perseus", ["That's my boy! Which one are you again?",
		"Perseus, Father. The shower of gold?"]],
	["perseus", "heracles", ["Great-grandson! Look how big you got!",
		"Everyone says that. Mostly while running."]],
	["kronos", "perseus", ["That's MY blade, boy. A smaller one.",
		"It's not the size of the harpe, Grandfather."]],
	["hera", "zeus", ["Zeus. Where were you last night?",
		"Smiting. Alone. In a field.",
		"As a SWAN?"]],
	["hera", "heracles", ["You were supposed to lose to the snakes.",
		"I was EIGHT MONTHS OLD!"]],
	["hera", "perseus", ["Let me guess. Another son of Zeus.",
		"Is it the hair? Everyone says it's the hair."]],
	["hera", "jason", ["Jason, my favourite! I backed your whole voyage.",
		"And I never even sent a card. Sorry."]],
	["hera", "ares", ["Stand up straight, Ares.",
		"MOTHER. Not in front of the enemy."]],
	["hera", "athena", ["We both lost that beauty contest, Athena.",
		"I'm over it. You burned down Troy."]],
	["kronos", "hera", ["Hera. I ate you second. You were bitter.",
		"I've only got worse, Father."]],
]

const WIN_VS := {
	"zeus>poseidon": "Sky beats sea. It always has. Check the map.",
	"poseidon>zeus": "Who's the big brother now? Still me.",
	"zeus>hades": "Back to the basement with you.",
	"hades>zeus": "Lovely. I'll take the sky on Tuesdays.",
	"zeus>athena": "Go easy? I DID go easy.",
	"athena>zeus": "Headache, Father?",
	"athena>ares": "Brawn, meet brain. Again.",
	"ares>athena": "HA! Put THAT in your notes!",
	"athena>poseidon": "Olive tree: two. Salt water: nil.",
	"poseidon>athena": "Now rename the city. Poseidonopolis. It's catchy.",
	"medusa>athena": "How do YOU like being stared at?",
	"athena>medusa": "Don't take it personally. You will, but don't.",
	"achilles>odysseus": "No trick for that one, was there?",
	"odysseus>achilles": "Ten years of war taught me one thing: aim for the ankles.",
	"odysseus>poseidon": "Ten years you kept me from home. Worth it.",
	"poseidon>odysseus": "That one was for my son.",
	"medea>jason": "There's your credit, darling.",
	"jason>medea": "I'll... log that one as a team effort.",
	"heracles>hippolyta": "I'll just take the belt, then. Thanks.",
	"hippolyta>heracles": "The belt stays. You can have a pamphlet.",
	"heracles>hades": "Can I borrow the dog again?",
	"hades>heracles": "And THAT is for the fleas.",
	"jason>heracles": "Next time, stay on the boat.",
	"ares>hippolyta": "That's my girl! Again! AGAIN!",
	"hippolyta>ares": "Sorry, Father. You did say not to hold back.",
	"atalanta>hermes": "Fastest god alive? Not today.",
	"hermes>atalanta": "Photo finish! I won by a mile.",
	"artemis>atalanta": "The teacher is still the teacher.",
	"atalanta>artemis": "The student wins. Sorry, my lady.",
	"hippolyta>achilles": "That one was for my sister.",
	"achilles>hippolyta": "Your sister fought harder. Tell her I said hello.",
	"persephone>hades": "Love you, dear. You're sleeping on the couch.",
	"hades>persephone": "I'll make dinner tonight. Anything but pomegranate.",
	"zeus>kronos": "Back to Tartarus, Father. I'll write. I won't.",
	"kronos>zeus": "Finally. Time to finish my meal.",
	"kronos>persephone": "Plant all the flowers you like. Winter comes for everything.",
	"perseus>medusa": "I never even looked. Rude of me, really.",
	"medusa>perseus": "You looked. They always look.",
	"hera>zeus": "You're sleeping on the small cloud.",
	"zeus>hera": "I won! ...I'm still in trouble, aren't I?",
	"hera>heracles": "That's for surviving.",
	"heracles>hera": "Twelve labors, two snakes and one stepmother. Done.",
	"hades>perseus": "I'll take that cap now. And the late fee.",
	"hermes>perseus": "Sandals. Now. And they'd better not smell.",
}

# The challengers who storm in after a win (Progress.challenger): what they say
# as they arrive, the face-off that follows, and the note once it's over.
const CHALLENGE := {
	"hera": {
		"arrive": "Nobody beats up my husband. That's MY job.",
		"talk": [[1, "So you're the one who flattened Zeus."], [0, "He started it."],
			[1, "He always does. I always finish it."]],
		"beaten": "HERA IS IMPRESSED. SHE JOINS THE FIGHT!",
		"waiting": "HERA IS STILL WAITING.",
	},
	"perseus": {
		"arrive": "A happy ending? For the MONSTER? Not on my watch!",
		"talk": [[1, "You beat Athena? But she lent me this shield!"], [0, "Then come out and give it back."],
			[1, "I would, but I'm hiding behind it."]],
		"beaten": "PERSEUS PUTS HIS SWORD AWAY. HE JOINS THE FIGHT!",
		"waiting": "PERSEUS IS STILL LOOKING FOR MEDUSA.",
	},
}

const MIRROR := [
	["Nice outfit.", "I was about to say the same thing."],
	["There can only be one {name}.", "Agreed. Goodbye."],
	["Is that what I look like from behind?", "Rude. Accurate, but rude."],
	["Which of us is the real {name}?", "The one still standing in a minute."],
]


# The face-off before a fight: [[side, line], ...], side 0 or 1 speaking.
static func faceoff(id0: String, id1: String, rng: RandomNumberGenerator) -> Array:
	var out := []
	if id0 == id1:
		var name: String = Roster.get_def(id0)["name"]
		var m: Array = MIRROR[rng.randi() % MIRROR.size()]
		for k in m.size():
			out.append([k % 2, m[k].replace("{name}", name)])
		return out
	var pairs := []
	for p in PAIRS:
		if (p[0] == id0 and p[1] == id1) or (p[0] == id1 and p[1] == id0):
			pairs.append(p)
	if not pairs.is_empty() and rng.randf() < 0.8:
		var p: Array = pairs[rng.randi() % pairs.size()]
		var first := 0 if p[0] == id0 else 1
		for k in p[2].size():
			out.append([first if k % 2 == 0 else 1 - first, p[2][k]])
		return out
	# No history between them: each says one of their own lines, P1 first.
	for side in 2:
		var lines: Array = _lines([id0, id1][side])["intro"]
		out.append([side, lines[rng.randi() % lines.size()]])
	return out


# The winner's quote at the end of a match.
static func win_quote(winner: Dictionary, loser_id: String, rng: RandomNumberGenerator) -> String:
	var key: String = winner["id"] + ">" + loser_id
	if WIN_VS.has(key):
		return WIN_VS[key]
	var pool: Array = winner["quotes"].duplicate()
	pool.append_array(_lines(winner["id"]).get("win", []))
	return pool[rng.randi() % pool.size()]


# One of a fighter's in-fight lines ("super", "perfect" or "comeback").
static func line(id: String, kind: String) -> String:
	return _lines(id).get(kind, "")


# A fighter's lines, or a beast's (Beasts.LINES).
static func _lines(id: String) -> Dictionary:
	return LINES.get(id, Beasts.LINES.get(id, Guests.LINES.get(id, {})))
