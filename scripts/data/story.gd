class_name Story
extends RefCounted

# Story mode: pick a fighter and beat ten opponents across the arenas.
# Fights 1-8 are drawn at random from the rest of the roster, fight 9 is the
# fighter's rival and fight 10 is their final battle. The CPU gets tougher as
# the journey goes on, and a little easier each time you use a continue.
#
# Per fighter:
#   home         the arenas they are fought in (first choice, second choice)
#   taunts       what they say before a fight when they are the opponent
#   tip          advice shown to the player who is about to face them
#   intro        the opening of their own journey
#   rival, boss  who they meet in fights 9 and 10
#   rival_talk, boss_talk
#                what is said before those two fights: lines that take turns,
#                the opponent first
#   boss_after   what the final opponent says after losing
#   ending       how their journey ends

const FIGHTS := 10
# CPU level at the first and the last fight, for EASY / NORMAL / HARD.
const RAMP := [[-0.25, 0.35], [0.1, 0.8], [0.45, 1.0]]
const CONTINUE_EASE := 0.1

const DATA := {
	"zeus": {
		"home": ["olympus", "acropolis"],
		"taunts": ["You dare climb MY mountain? Bold. Wrong, but bold.",
			"I have a thunderbolt with your name on it. I carved it myself."],
		"tip": "Zeus throws thunder from across the arena. Jump the bolts and stay close.",
		"intro": ["A rumor has reached Olympus: the mortals think the king of the gods has gone soft.",
			"Zeus has cancelled his afternoon, polished his best thunderbolt and gone down the mountain.",
			"Ten challengers. One point to prove. Loudly."],
		"rival": "poseidon",
		"rival_talk": [
			"The sky was MY first choice, little brother. We drew lots. I want a recount.",
			"That was three thousand years ago. Let it go.",
			"The sea never lets anything go. Ask any shipwreck."],
		"boss": "hades",
		"boss_talk": [
			"You got the sky. Poseidon got the sea. I got a basement. Let's talk about that.",
			"It's a very big basement. It has a lovely river.",
			"It's a river of the DEAD, Zeus.",
			"...Fine. Whoever wins today picks first next time."],
		"boss_after": "Best of five? ...Fine. Keep the sky. I'm keeping the dog.",
		"ending_title": "King of Everything (Terms Apply)",
		"ending": ["Ten challengers, ten thunderbolts. Nobody calls Zeus soft any more.",
			"He returned to Olympus in triumph, already rehearsing the story for the feast.",
			"Hera was waiting on the throne. She had heard about ALL of it.",
			"The king of the gods slept on a cloud that night. It was still a very nice cloud."],
	},
	"poseidon": {
		"home": ["argo", "cyclops"],
		"taunts": ["Hope you can swim. Actually, I hope you can't.",
			"The tide comes in. You go out."],
		"tip": "His trident reaches a long way. Block the rush, then hit back.",
		"intro": ["Athens once chose an olive tree over a perfectly good saltwater spring. Poseidon has not let it go.",
			"Now he is leaving the sea to remind the world who shakes the earth.",
			"Ten opponents stand between him and the top of Olympus."],
		"rival": "athena",
		"rival_talk": [
			"Still sulking about Athens, uncle? It was a salt spring. Nobody could drink it.",
			"It was a GIFT. You can't drink an olive either.",
			"You can press one. It's called planning ahead."],
		"boss": "zeus",
		"boss_talk": [
			"You want my throne? You'd only get it wet. Go home, brother.",
			"Most of the world is already mine. I'm here for the dry bit.",
			"That's not how sharing works.",
			"Then let the tide decide."],
		"boss_after": "One afternoon. Then I want it back. And dry it off first.",
		"ending_title": "Lord of the Seas and, Briefly, the Sky",
		"ending": ["Poseidon sat on the throne of Olympus for one whole afternoon.",
			"It was dry. It was quiet. There was not a single dolphin.",
			"He gave the sky back, went home, and flooded Athens just a little on the way.",
			"The Athenians named a very small fountain after him. He counts it as a win."],
	},
	"hades": {
		"home": ["styx", "labyrinth"],
		"taunts": ["Welcome! Mind the dog. All three of him.",
			"Everyone ends up at my place eventually. You're just early."],
		"tip": "Hades vanishes and reappears behind you. Be ready to turn and block.",
		"intro": ["For the first time in three thousand years, Hades has taken a day off.",
			"He has a short list of people to visit and a very long memory.",
			"Ten fights, then home before anyone notices the paperwork piling up."],
		"rival": "heracles",
		"rival_talk": [
			"Is this about the dog? I brought him back! Mostly in one piece!",
			"He came home sunburned on all three noses.",
			"He LIKED it up here! He chased a chariot!",
			"He has howled at the sky every night since."],
		"boss": "zeus",
		"boss_talk": [
			"Brother! You never visit. ...Oh. It's THAT kind of visit.",
			"Three thousand years of paperwork, Zeus. Not one thank-you card.",
			"I sent a card! ...Did Hermes not deliver it?",
			"Hermes is VERY scared of my dog."],
		"boss_after": "All right, all right! Thank you! The card's in the post!",
		"ending_title": "A Well-Earned Holiday",
		"ending": ["Hades stood on top of Olympus, victorious. It was bright, loud and smelled of ambrosia.",
			"He hated it.",
			"So he went home, where Persephone had run the underworld better than he ever had.",
			"He now takes one day off every year. Cerberus gets three treats."],
	},
	"athena": {
		"home": ["acropolis", "troy"],
		"taunts": ["I've already read how this ends. Spoiler: I win.",
			"Come along. I'll try to make this educational."],
		"tip": "Athena waits for you to make a mistake. Don't jump in carelessly. Throws beat her guard.",
		"intro": ["Athena has written a 400-page plan for a peaceful, well-organized Greece.",
			"Nobody has read it. So she is going to explain it in person.",
			"Ten opponents. Ten lessons. There will be a quiz."],
		"rival": "poseidon",
		"rival_talk": [
			"Niece. Your city still smells of olives. I'm here about the recount.",
			"The people voted, uncle. It's called democracy. My idea, actually.",
			"Then I vote we settle it with a tidal wave."],
		"boss": "ares",
		"boss_talk": [
			"You think. I smash. Let's find out which one works, sister.",
			"We found out at Troy. And again at Troy. And a third time, at Troy.",
			"Troy doesn't count. You cheated. You had a PLAN.",
			"Yes. That's rather the point."],
		"boss_after": "...Can I see the diagram? Just the bit where I lose.",
		"ending_title": "Class Dismissed",
		"ending": ["Ares was last seen face-down in the sand, finally quiet.",
			"With every god and hero out of arguments, Athena's plan passed without a single vote against.",
			"She opened a school on the Acropolis. Fighting is on the timetable, right after philosophy.",
			"Her owl grades the homework. The owl is a harsh marker."],
	},
	"ares": {
		"home": ["forge", "troy"],
		"taunts": ["FINALLY. Someone to hit!",
			"Don't block. Blocking is for cowards and Athena."],
		"tip": "Ares never stops attacking. Block patiently, then punish his big swings.",
		"intro": ["Greece is at peace. Ares is BORED.",
			"Somewhere out there are ten people who haven't been punched yet.",
			"He intends to fix that before lunch."],
		"rival": "athena",
		"rival_talk": [
			"Brother. I've drawn a diagram of how this fight goes. You're the one lying down.",
			"I can't read diagrams.",
			"I know. That's why I drew it in crayon."],
		"boss": "zeus",
		"boss_talk": [
			"Son, we've talked about this. Use your words. ...No? Fine. Thunder it is.",
			"Words are boring. Thunder is LOUD.",
			"When I win, you're mucking out the horses of the sun.",
			"And when I win, I get to fight YOU again tomorrow!"],
		"boss_after": "Same time tomorrow? ...Please say no.",
		"ending_title": "The Last Fight",
		"ending": ["Ares won. Then he looked around for the next fight, and there wasn't one.",
			"He had beaten everybody. It was the worst day of his life.",
			"So he challenged his own reflection in a bronze shield. It was a draw.",
			"They have a rematch every Tuesday."],
	},
	"artemis": {
		"home": ["delphi", "olympus"],
		"taunts": ["You're standing in my forest. You have until the arrow lands to leave.",
			"I've tracked wild boars that were quieter than you."],
		"tip": "Arrows come from every angle. Get in close, where a bow is no use.",
		"intro": ["Someone has been tramping through Artemis's sacred forest. Loudly. With a club.",
			"The trail leads right across Greece.",
			"Ten trespassers are about to learn what the 'keep out' sign was for."],
		"rival": "atalanta",
		"rival_talk": [
			"You taught me everything, my lady. Let me show you I was listening.",
			"I taught you to hunt boars, not goddesses.",
			"You said always aim for the biggest beast in the forest."],
		"boss": "heracles",
		"boss_talk": [
			"The golden deer? I only borrowed it! It was a labor! I had a note from the king!",
			"A note. From a mortal king. About MY deer.",
			"It was a very official note! It had a seal on it!",
			"Then I suggest you hide behind it."],
		"boss_after": "I'll bring the deer back. With a carrot. Two carrots!",
		"ending_title": "Peace and Quiet",
		"ending": ["Heracles gave back the golden hind, with a written apology. The spelling was terrible.",
			"Artemis asked the gods for one prize: a forest where nobody is allowed to bother her.",
			"Zeus agreed at once. He had seen what happened to the others.",
			"The moon rose, the hounds ran, and the woods were silent at last."],
	},
	"hermes": {
		"home": ["olympia", "olympus"],
		"taunts": ["Try to keep up. No, really, try. It's funnier.",
			"I've got six more deliveries after this, so let's be quick."],
		"tip": "The fastest fighter of all, but fragile. One solid combo hurts him badly.",
		"intro": ["Hermes has ten urgent deliveries for ten very grumpy people.",
			"Every one of the packages is a punch.",
			"He plans to be done by noon. He has a reputation to keep."],
		"rival": "atalanta",
		"rival_talk": [
			"They call you the fastest alive. I've never lost a race. One of us is about to be wrong.",
			"Technically I'm not alive. I'm immortal. Loophole.",
			"Then you'll have forever to get over it."],
		"boss": "zeus",
		"boss_talk": [
			"Hermes! About time. Where's my... what do you mean, 'this message is from you'?",
			"'Dear Zeus. I would like one day off. Love, your favorite messenger.'",
			"Request denied. Now fetch my sandals.",
			"Then I'll deliver my reply by hand. Both hands."],
		"boss_after": "Fine! One day! ...Wait. Who delivers MY mail?",
		"ending_title": "Signed, Sealed, Delivered",
		"ending": ["The last message was for Zeus himself. It read: 'I would like one day off. Please.'",
			"Zeus, flat on his back, was in no position to say no.",
			"Hermes spent his very first holiday doing the thing he loves most.",
			"He ran around the whole world. Twice. Just for fun."],
	},
	"achilles": {
		"home": ["troy", "forge"],
		"taunts": ["They'll sing songs about this fight. Short ones.",
			"Take your best shot. Anywhere but the heel."],
		"tip": "Strong everywhere, with one weak spot: low attacks hurt Achilles more.",
		"intro": ["Achilles was promised a choice: a long quiet life, or a short one full of glory.",
			"He has spotted a loophole. Win so much that the poets can't keep up.",
			"Ten fights should about do it."],
		"rival": "hippolyta",
		"rival_talk": [
			"The great Achilles. My Amazons have a bet on how long you'll last. I took 'not very'.",
			"I'll last forever. The poets will see to that.",
			"The poets aren't here. My axe is."],
		"boss": "ares",
		"boss_talk": [
			"A mortal who loves war as much as I do? I'm almost proud. Now show me that heel.",
			"Come and find it. Nobody has yet.",
			"Everybody knows where it is! It's in the NAME!",
			"Then why do you keep aiming at my head?"],
		"boss_after": "Ha! Tell the poets the god of war said 'well fought'.",
		"ending_title": "A Long Life and the Glory Too",
		"ending": ["Achilles had beaten the god of war. The Fates tore up his prophecy and started again.",
			"Homer needed twenty-four extra books to fit it all in.",
			"And the heel? Hephaestus forged him one small bronze sandal-guard.",
			"It is the most famous piece of armor in Greece. He never takes it off."],
	},
	"odysseus": {
		"home": ["cyclops", "argo"],
		"taunts": ["I've outsmarted a cyclops, a witch and two sea monsters. What are you, exactly?",
			"I got you a present. It's a horse. Don't look inside."],
		"tip": "Watch for the wooden horse and his vanishing trick. Stay unpredictable.",
		"intro": ["Odysseus set sail for home ten years ago. He is, in fairness, quite close now.",
			"Just ten small detours stand between him and Ithaca.",
			"He has a plan. He always has a plan."],
		"rival": "achilles",
		"rival_talk": [
			"The horse was YOUR idea? Nine years I fought at those walls. We could have done the horse on day one!",
			"On day one we didn't have enough wood.",
			"There's a FOREST right next to Troy!",
			"...I didn't say it was a good reason."],
		"boss": "poseidon",
		"boss_talk": [
			"You blinded my son, bragged about it, and told him your ADDRESS. The sea remembers, 'Nobody'.",
			"In my defense, he was eating my crew.",
			"He's a growing boy!",
			"He's forty feet tall. He's done growing."],
		"boss_after": "Go home, Nobody. And never, EVER write to my son.",
		"ending_title": "Home at Last",
		"ending": ["The sea went calm. For the first time in twenty years, nothing was trying to eat him.",
			"Odysseus sailed into Ithaca at sunset. Penelope was waiting on the dock.",
			"'You're late,' she said. 'Where have you been?'",
			"'It's a long story,' said Odysseus. It was. It is twenty-four books long."],
	},
	"jason": {
		"home": ["argo", "delphi"],
		"taunts": ["Normally the crew would handle this. Today you get the captain.",
			"Mind the fleece. It's dry-clean only."],
		"tip": "A solid swordsman whose warriors spring up under your feet. Keep moving.",
		"intro": ["Jason has the Golden Fleece. What he doesn't have is anyone who believes he got it himself.",
			"So the captain of the Argo is setting out again, this time without the crew.",
			"Ten fights, all on his own. Probably."],
		"rival": "heracles",
		"rival_talk": [
			"Little captain! You sailed off without me at Mysia. I had to WALK home!",
			"We searched for you all day!",
			"I was RIGHT THERE. Behind a tree. A big tree."],
		"boss": "medea",
		"boss_talk": [
			"Hello, Jason. I tamed the bulls. I sang the dragon to sleep. Tell them again who won the Fleece.",
			"WE won it. As a team. I was the team captain.",
			"You held the bag, Jason.",
			"It was a very heavy bag!"],
		"boss_after": "Keep your Fleece. I'm keeping the dragons.",
		"ending_title": "Captain, My Captain",
		"ending": ["Jason won all ten fights himself, and he will be telling people about it for years.",
			"The Argonauts threw him a feast on the deck of the Argo.",
			"In his speech he thanked the crew, the ship, and one very brave sheep.",
			"The Golden Fleece is now a rug in his cabin. It really ties the boat together."],
	},
	"atalanta": {
		"home": ["hesperides", "olympia"],
		"taunts": ["Catch me and you can hit me. Nobody ever has.",
			"I'll race you to your own defeat."],
		"tip": "She rushes in fast and dives from the air. Block standing up, then answer.",
		"intro": ["Atalanta has outrun every suitor, hunter and hero in Greece.",
			"She has run out of mortals. So now she is racing gods.",
			"Ten opponents, and not one of them is getting a head start."],
		"rival": "hermes",
		"rival_talk": [
			"Fastest mortal, meet fastest god. I'd give you a head start, but I'm not that nice.",
			"Keep your head start. I'll see you at the finish.",
			"Cute. I've already been to the finish. Twice."],
		"boss": "artemis",
		"boss_talk": [
			"You were raised by my bears and taught by my hunters. One last lesson, little one. Catch me.",
			"I've been chasing you since I could walk.",
			"And you've never caught me once.",
			"I've never been this close."],
		"boss_after": "Well run, little one. The bears will be so proud.",
		"ending_title": "Still Undefeated",
		"ending": ["Artemis smiled, bowed, and handed over her own silver bow. The lesson was over.",
			"Hermes asked for a rematch. Then another. He is still asking.",
			"Atalanta started the first great footrace in Greece, open to anyone brave enough.",
			"First prize is a golden apple. Nobody else has ever won one."],
	},
	"heracles": {
		"home": ["hesperides", "labyrinth"],
		"taunts": ["I wrestled a lion before breakfast. You're more of a snack.",
			"Don't worry, I'll be gentle. That's a lie. I don't know how."],
		"tip": "Don't stand next to Heracles. His grabs go straight through a block. Jump or back away.",
		"intro": ["Twelve labors finished, and Heracles still isn't allowed on Mount Olympus.",
			"Apparently there is a thirteenth: prove he belongs among the gods.",
			"Ten opponents. He has brought the big club."],
		"rival": "hippolyta",
		"rival_talk": [
			"You. The belt thief. I've been hoping you would come back for the matching sandals.",
			"I ASKED for the belt! You said yes!",
			"And then your friends attacked my city.",
			"...That part was Hera's idea."],
		"boss": "zeus",
		"boss_talk": [
			"My boy! Twelve labors! I'm so proud. But a seat on Olympus isn't given, son. Come and take it.",
			"Twelve labors, Dad. You could have just sent an invitation.",
			"Your stepmother signs the invitations.",
			"...Right. Let's fight."],
		"boss_after": "Pull up a chair, son. Not THAT one. That's Hera's.",
		"ending_title": "A Seat on Olympus",
		"ending": ["His travels over and his opponents conquered, Heracles climbed Olympus one last time.",
			"Zeus picked himself up, laughed like thunder, and pulled up a chair beside his own.",
			"The strongest man alive had earned his place among the gods.",
			"His first act as a god? He asked what was for dinner. Then he ate all of it."],
	},
	"hippolyta": {
		"home": ["troy", "acropolis"],
		"taunts": ["Kneel now and save us both the time.",
			"An Amazon trains from the day she can walk. What did YOU do today?"],
		"tip": "Her axe controls the middle of the arena. Get right in close, or stay far out.",
		"intro": ["The war-belt of the Amazons has been stolen once. Hippolyta got it back.",
			"Now she is making sure that nobody in Greece ever tries again.",
			"Ten warriors are about to receive a royal visit."],
		"rival": "heracles",
		"rival_talk": [
			"Your majesty! About the belt. It was a labor! Nothing personal! ...You look upset.",
			"You tore my war-belt, Heracles.",
			"I sewed it back! I'm very good with a needle!",
			"You sewed it to my horse."],
		"boss": "ares",
		"boss_talk": [
			"I gave you that belt, daughter. Show me you still deserve to wear it.",
			"You gave it to me, then let every hero in Greece try to steal it.",
			"Character building!"],
		"boss_after": "Ha! THAT'S my daughter!",
		"ending_title": "Long Live the Queen",
		"ending": ["Ares sat in the dust and laughed. 'Keep it,' he said. 'It was always yours.'",
			"Hippolyta rode home to a feast that lasted nine days.",
			"Heracles sent an apology and a replacement belt. He had made it himself. It was awful.",
			"The Amazons use it to tie up the horses."],
	},
	"medusa": {
		"home": ["cyclops", "labyrinth"],
		"taunts": ["Look into my eyes. Go on. Everyone does, once.",
			"Ooh, a visitor! I have just the spot for you in the garden."],
		"tip": "Her gaze turns you to stone if it lands. Block it or jump over it, then rush in.",
		"intro": ["Medusa only ever wanted a quiet cave and no visitors.",
			"Instead, heroes keep turning up with swords and very shiny shields.",
			"It is time she had a word with the gods who started all this."],
		"rival": "poseidon",
		"rival_talk": [
			"Ah. Medusa. This is awkward. Lovely snakes, though. Are they new?",
			"They're three thousand years old. Thanks to YOU.",
			"Water under the bridge? ...I do a lot of water."],
		"boss": "athena",
		"boss_talk": [
			"You've come to ask me to lift the curse. Earn it. And yes, I brought a mirror.",
			"You cursed me for something your uncle did.",
			"I... may have acted in haste. I was very cross.",
			"So am I. Look me in the eye and say sorry."],
		"boss_after": "Sorry. Truly. ...Can I keep my eyes shut while I say it?",
		"ending_title": "Rock Solid",
		"ending": ["Athena, impressed, offered to take the curse away. Medusa thought about it.",
			"Then she said no. She likes the snakes. They all have names now.",
			"She opened a sculpture garden by the sea instead. The statues are incredibly lifelike.",
			"Visitors are welcome. Sunglasses are provided at the door."],
	},
	"medea": {
		"home": ["argo", "styx"],
		"taunts": ["Drink up. It's an old family recipe.",
			"I put a dragon to sleep once. You won't take nearly as long."],
		"tip": "Medea's brews arc over your head and her fire bursts up under your feet. Keep moving and get in close.",
		"intro": ["Medea, princess of Colchis, tamed fire-breathing bulls and sang a dragon to sleep so Jason could take the Golden Fleece.",
			"Jason took the credit. Then he took a new bride.",
			"Medea has packed her cauldron. Ten fights, and all of Greece is going to learn her name."],
		"rival": "hades",
		"rival_talk": [
			"Hecate's favorite pupil. She told me you'd come for the secrets of the dead. She didn't mention the pot.",
			"I only need one recipe. The one for getting even.",
			"That's not in any of my books. And I have ALL the books.",
			"Then I'll write it myself."],
		"boss": "jason",
		"boss_talk": [
			"Medea! You look... well. Very well. Why have you brought the cauldron?",
			"You told every king in Greece that you won the Fleece alone.",
			"I said 'mostly' alone! Did nobody hear 'mostly'?",
			"They heard. Now they'll hear the rest."],
		"boss_after": "All right! YOU won the Fleece! ...Can I at least keep the rug?",
		"ending_title": "The Sorceress of Colchis",
		"ending": ["Jason knelt in the dust and said it at last, in front of all Greece: 'It was Medea. It was always Medea.'",
			"Medea climbed into her grandfather's golden chariot, harnessed two dragons, and flew home to Colchis.",
			"The bards still sing the song of the Golden Fleece. In the new version, it is Medea's song.",
			"Jason still sings the old one. Nobody books him any more."],
	},
	"persephone": {
		"home": ["styx", "hesperides"],
		"taunts": ["Careful where you step. Things grow fast around me. Then they grab.",
			"I married the lord of the dead. You do not frighten me."],
		"tip": "Her thorns burst up under your feet and her seeds arc over your guard. Close the gap and stay there.",
		"intro": ["Every spring Persephone climbs out of the underworld, and every spring somebody picks a fight with her.",
			"This year she has decided to get it over with all at once.",
			"Ten opponents. One very long walk home to Mother."],
		"rival": "hades",
		"rival_talk": [
			"You said you'd be back by the equinox. It's the equinox, dear. I made soup.",
			"I'm not coming home until I've won ten fights.",
			"Then I'll keep the soup warm. And fight you for it."],
		"boss": "kronos",
		"boss_talk": [
			"The goddess of spring. I devour seasons, child. I will devour you.",
			"You devoured your own children, Grandfather. Mother told me ALL about it.",
			"They were delicious. Your mother was the best of them.",
			"Then I'll take it from here."],
		"boss_after": "Back in the jar... and somebody water the plants.",
		"ending_title": "The Return of Spring",
		"ending": ["Kronos was sealed away again, wrapped in flowering vines.",
			"Persephone came home to the meadows, and the whole world burst into bloom a month early.",
			"Demeter cried. Hades sent roses. Zeus pretended he had planned the whole thing.",
			"In autumn she went back down, as always. This time she took snacks."],
	},
	"kronos": {
		"home": ["styx", "olympus"],
		"taunts": ["Your time is up. I can tell. I am Time.",
			"I have been locked away for an age. I am VERY hungry."],
		"tip": "A slow giant with huge reach and a grab that eats your health. Keep out of reach, then punish his big swings.",
		"intro": ["Kronos, King of the Titans, has escaped from Tartarus. Nobody remembered to check the lock.",
			"He wants his throne back, and he wants his dinner. Both are on Olympus.",
			"Ten fights between him and a very surprised family reunion."],
		"rival": "hades",
		"rival_talk": [
			"Father. I'm the one who keeps Tartarus. You've made me look very bad.",
			"You were always my least favourite. Too gloomy.",
			"I spent my childhood in your STOMACH.",
			"Exactly. Gloomy."],
		"boss": "zeus",
		"boss_talk": [
			"Dad. You look terrible. Tartarus didn't agree with you.",
			"Neither did you. You were the only one I never managed to eat.",
			"Mum wrapped a ROCK in a blanket and you swallowed it.",
			"...It was a very convincing blanket."],
		"boss_after": "Fine! Keep the throne! ...Is there any cake?",
		"ending_title": "A New Golden Age",
		"ending": ["Kronos sat on the throne of Olympus. The gods were scattered. The sky was his.",
			"He declared a new Golden Age: no work, no war, and dinner at all hours.",
			"The mortals loved it. The gods hid in the kitchen.",
			"Rhea still sends him a rock in a blanket every birthday. He still falls for it."],

	},
	"perseus": {
		"home": ["argo", "acropolis"],
		"taunts": ["Four gods lent me their best gear. What did you bring?",
			"Stand still and look surprised. It makes for a better statue."],
		"tip": "His mirror sends your projectiles straight back. Get close and throw him while he hides behind it.",
		"intro": ["Perseus set out to slay a monster with nothing but a sword and a great deal of nerve.",
			"The gods felt sorry for him. They lent him a shield, some sandals and a cap that turns you invisible.",
			"That was years ago. The gods would like their things back."],
		"rival": "medusa",
		"rival_talk": [
			"You. The boy with the mirror. I've had to move house because of you.",
			"I only came to say sorry. Backwards. With my eyes shut.",
			"Then why have you brought the sword?",
			"...Habit."],
		"boss": "hades",
		"boss_talk": [
			"One cap. Black. Makes the wearer invisible. It is VERY overdue.",
			"I looked for it everywhere, but it's invisible.",
			"It is on your BELT, Perseus.",
			"Then come and get it."],
		"boss_after": "Keep the cap. I'll put it on your bill. You'll be down here one day.",
		"ending_title": "Finders Keepers",
		"ending": ["Hades went home without his cap. Mostly because he couldn't find it.",
			"Perseus gave the shield back to Athena, polished. He gave Hermes one sandal.",
			"He sailed home to Andromeda, who asked if the monsters were gone. He said they were very nice, actually.",
			"The gods put him up in the stars, where they can keep an eye on him. He has not returned the other sandal."],
	},
	"hera": {
		"home": ["hesperides", "olympus"],
		"taunts": ["I am having a very bad century. You are about to join me.",
			"You bowed. Barely. I noticed."],
		"tip": "Her gadfly follows you, so block it or swat it with a projectile. Crouch to block her snakes, or their poison eats your health.",
		"intro": ["Hera is the queen of the gods, and the goddess of marriage. Her own is a work in progress.",
			"This morning Zeus came home at dawn with feathers in his beard. He said it was the wind.",
			"She has cancelled lunch. She has woken the snakes. She is going to get some answers."],
		"rival": "heracles",
		"rival_talk": [
			"Stepmother! You look... rested. Is this about the snakes again?",
			"I sent two snakes to your cradle. You used them as RATTLES.",
			"They were great! Do you have any more?"],
		"boss": "zeus",
		"boss_talk": [
			"Hera, my love! My sunrise! You're holding that fly very threateningly.",
			"Where did the feathers come from, Zeus?",
			"I can explain! It was a very friendly swan!",
			"You WERE the swan."],
		"boss_after": "Flowers? Would flowers help? ...A LOT of flowers?",
		"ending_title": "Queen of Everything",
		"ending": ["Zeus surrendered in front of all Olympus, and then apologized in alphabetical order. It took nine days.",
			"Hera took the big throne. He got the stool.",
			"The peacocks patrol the palace now. A hundred eyes on every tail, and all of them on Zeus.",
			"He has not been a swan since. He did ask about being a duck."],
	},
}


# Starts a journey for session["ids"][0].
static func begin(session: Dictionary, rng: RandomNumberGenerator) -> void:
	var me: String = session["ids"][0]
	var d: Dictionary = DATA[me]
	var pool: Array = []
	for id: String in Looks.ORDER:
		if id != me and id != d["rival"] and id != d["boss"] and Progress.fighter_unlocked(id):
			pool.append(id)
	# Fisher-Yates with our own rng, so a seed gives the same journey.
	for i in range(pool.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var tmp: String = pool[i]
		pool[i] = pool[k]
		pool[k] = tmp
	var opponents: Array = pool.slice(0, FIGHTS - 2)
	opponents.append(d["rival"])
	opponents.append(d["boss"])

	# Each opponent is met on home ground; when two of them share an arena the
	# later one moves to their second choice, so the journey tours the map.
	var used := {}
	var ladder: Array = []
	for i in opponents.size():
		var home: Array = DATA[opponents[i]]["home"]
		var stage: String = home[0]
		if i < FIGHTS - 1 and used.get(home[0], 0) > used.get(home[1], 0):
			stage = home[1]
		used[stage] = used.get(stage, 0) + 1
		# Opponents along the way may wear any of their costumes; the rival
		# and the final opponent come in their classic look.
		var costume := rng.randi_range(0, Looks.COSTUME_COUNT - 1) if i < FIGHTS - 2 else 0
		ladder.append({"opp": opponents[i], "stage": stage, "costume": costume,
			"kind": "boss" if i == FIGHTS - 1 else ("rival" if i == FIGHTS - 2 else "")})
	var mine: int = session.get("costumes", [0, 0])[0]
	session["story"] = {"me": me, "costume": mine, "ladder": ladder, "idx": 0, "continues": 0, "tries": 0}


static func fight(session: Dictionary) -> Dictionary:
	var st: Dictionary = session["story"]
	return st["ladder"][mini(st["idx"], FIGHTS - 1)]


# Points the session at the current fight: who, where and how hard.
static func setup_fight(session: Dictionary) -> void:
	var st: Dictionary = session["story"]
	var f := fight(session)
	session["ids"] = [st["me"], f["opp"]]
	session["costumes"] = [st["costume"], f["costume"]]
	session["stage"] = f["stage"]
	var ramp: Array = RAMP[session["level_idx"]]
	var level := lerpf(ramp[0], ramp[1], st["idx"] / float(FIGHTS - 1))
	session["level"] = maxf(-0.5, level - CONTINUE_EASE * st["tries"])


# What is said before the current fight: [speaker, line] pairs, where the
# speaker is 0 for the player and 1 for the opponent. Ordinary opponents get
# one taunt; the rival and the final opponent get a conversation.
static func talk(session: Dictionary) -> Array:
	var st: Dictionary = session["story"]
	var f := fight(session)
	var lines: Array = []
	if f["kind"] == "":
		var taunts: Array = DATA[f["opp"]]["taunts"]
		lines = [taunts[st["idx"] % taunts.size()]]
	else:
		lines = DATA[st["me"]][f["kind"] + "_talk"]
	var out: Array = []
	for i in lines.size():
		out.append([1 - i % 2, lines[i]])
	return out


# What the final opponent says once beaten, or "" before the final fight.
static func after(session: Dictionary) -> String:
	var st: Dictionary = session["story"]
	if fight(session)["kind"] != "boss":
		return ""
	return DATA[st["me"]]["boss_after"]


static func heading(session: Dictionary) -> String:
	var st: Dictionary = session["story"]
	match fight(session)["kind"]:
		"rival":
			return "FIGHT 9 OF 10  -  THE RIVAL"
		"boss":
			return "THE FINAL BATTLE"
	return "FIGHT %d OF %d" % [st["idx"] + 1, FIGHTS]


# The player won the current fight. Returns true when the journey is over.
static func advance(session: Dictionary) -> bool:
	var st: Dictionary = session["story"]
	st["idx"] += 1
	st["tries"] = 0
	return st["idx"] >= FIGHTS


static func use_continue(session: Dictionary) -> void:
	var st: Dictionary = session["story"]
	st["continues"] += 1
	st["tries"] += 1
