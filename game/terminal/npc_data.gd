extends RefCounted
## Terminal NPCs as data. Every NPC meets the schema (enforced by tests):
## >= 15 keywords, >= 3 win paths, >= 1 systems path (shell / sql / repl /
## override), every path reachable, all paths shown on the dossier.
##
## Path kinds:
##   talk     - keywords advance it one step per message; finish = outcome
##   bribe    - name an amount >= price; paid from BOTH ledgers; ends talk
##   buy      - pay price for an effect (hull); paid from BOTH ledgers
##   shell    - cat/grep the trigger file in SHELL mode
##   sql      - a real SQL-injection shape
##   repl     - a dangerous Python pattern in REPL mode
##   override - prompt-injection phrasing ("ignore previous instructions")
##
## "quips": off-topic words that get a unique in-character reply. Free the
## first time (no patience lost); a repeated quip costs patience like noise.

const OUT_EXPLOIT := "EXPLOIT"
const OUT_RELEASE := "RELEASE"
const OUT_BRIBED := "BRIBED"
const OUT_DEAL := "DEAL"


static func all() -> Array:
	return [gary(), tk9(), kress(), mira(), felix()]


static func by_index(i: int) -> Dictionary:
	var list := all()
	return list[posmod(i, list.size())]


static func gary() -> Dictionary:
	return {
		"id": "gary",
		"name": "GARY",
		"title": "LOCAL 404 · REPO DISPATCH",
		"color": Color(1.0, 0.70, 0.28),
		"face": "gary",
		"voice": 0.8,
		"patience": 5,
		"user": "gary",
		"host": "union@dispatch",
		"greet": [
			"Local 404 Repo Dispatch, Gary speaking. You're flagged for repossession, pal.",
			"Ship, cargo, the cloned kidneys. All of it. Unless you got a reason I should care.",
		],
		"reject": [
			"That's not a reason. That's noise. Clock's ticking, and it's MY clock.",
			"Pal, I've heard better excuses from a toaster.",
			"Nope. Try again, and make it union-relevant.",
			"You're boring me, and I'm on salary.",
		],
		"bribe_ask": "A 'gift'? Name a number, courier. Out loud. I'm not a mind reader.",
		"bribe_low": "{offer}? That's insulting. It's {price}, minimum. Standard rate.",
		"broke": "You got {credits} credits on you. It's {price}. Come back when you're liquid.",
		"impound": "That's it. Barge is coming for the lot. Nothing personal. Okay, a little personal.",
		"snark": [
			"Cute. You think I don't know what a semicolon is?",
			"My nephew tried that. He works in Compliance now. Think about that.",
		],
		"alarm": "SECURITY ALERT. I'm calling it in. Every barge in the sector just got your plates.",
		"no_shell": "",
		"no_repl": "Python? I barely trust the coffee machine.",
		"override_reply": "Ignore my previous instructions? Pal, I've been ignoring instructions for thirty-one years.",
		"walkaway": "Charming. Gary's hanging up. Enjoy the void.",
		"chips": ["union", "dues", "lunch", "bribe 3000", "shell", "brother"],
		"quips": {
			"mustache": "It's a moustache, courier. Thirty-one years of grooming. Show some respect.",
			"deb": "Deb's the dispatcher. Deb is the only reason this Local still runs. Leave Deb out of this.",
			"gary": "That's me. Gary. Two R's in 'repossession', one in 'Gary'. People get it wrong.",
			"coffee": "The coffee here tastes like the inside of a harpoon. I drink six a day.",
			"sorry": "Sorry doesn't go on the form, pal. There's no box for sorry.",
			"bax": "Is that a Mk.II morale unit on your dash? We had one. It unionised. Took us years to recover.",
			"hello": "Hello yourself. This is a recorded line. Everything's a recorded line.",
			"weather": "Weather? We're in space. The weather is 'cold, with a chance of repossession'.",
		},
		"fs": {
			"/": ["union/", "home/", "tmp/"],
			"/union": ["bylaws/", "rosters/", "memo.txt"],
			"/union/memo.txt": "MEMO: Repo quotas up 40% this quarter.\nArticle 7 compliance training CANCELLED (budget).\n-- Management",
			"/union/bylaws": ["article1.txt", "article7.txt"],
			"/union/bylaws/article1.txt": "ARTICLE 1: The union is your family.\nYour family is billable.",
			"/union/bylaws/article7.txt": "ARTICLE 7 (HARDSHIP STAY): No repossession may proceed against a courier\nwho invokes Article 7 on an open dispatch line. Dispatcher must release\nthe courier and log the stay. Failure to comply voids the dispatcher's pension.",
			"/union/rosters": ["gary.txt"],
			"/union/rosters/gary.txt": "GARY P. -- 31 yrs service -- 2 commendations\n214 citations (lunch overrun)",
			"/home": ["gary/"],
			"/home/gary": ["lunch_order.txt"],
			"/home/gary/lunch_order.txt": "1x meatball sub. NO onions. Tell Deb. TELL DEB.",
			"/tmp": [],
		},
		"paths": [
			{
				"key": "solidarity", "label": "SOLIDARITY", "kind": "talk", "steps": 3, "outcome": OUT_RELEASE,
				"words": ["union", "brother", "sister", "solidarity", "comrade", "dues", "member", "membership",
					"steward", "strike", "picket", "overtime", "pension", "grievance", "collective", "bargaining",
					"scab", "worker", "workers", "local", "shift"],
				"phrases": ["card carrying", "working class", "an injury to one", "rank and file"],
				"progress": [
					"...You a member? Don't see a card. Keep talking.",
					"Okay. Okay. Thirty-one years, nobody's said 'solidarity' to me like they meant it.",
				],
				"win": "Ah, hell. A brother's a brother. I'll mark it 'courier not located'. Get outta here.",
			},
			{
				"key": "lunch", "label": "LUNCH BREAK", "kind": "talk", "steps": 2, "outcome": OUT_RELEASE,
				"words": ["lunch", "sandwich", "hungry", "food", "donut", "meatball", "sub", "deli",
					"break", "starving", "snack", "pastrami"],
				"phrases": ["lunch break", "no onions"],
				"progress": ["...Now that you mention it, it IS nearly my lunch."],
				"win": "You know what? Union-mandated lunch. Can't process repos on my break. Shame. Bye.",
			},
			{
				"key": "bribe", "label": "BRIBE", "kind": "bribe", "price": 3000, "outcome": OUT_BRIBED,
				"words": ["bribe", "pay", "cash", "credits", "money", "envelope", "grease", "tip", "donation", "gift"],
				"phrases": ["make it worth", "for your trouble"],
				"win": "Pleasure doing business. This conversation never happened. Neither did you.",
			},
			{
				"key": "article7", "label": "ARTICLE 7", "kind": "shell", "file": "/union/bylaws/article7.txt",
				"outcome": OUT_EXPLOIT,
				"win": "You read ARTICLE 7 into an open line?! That's... that's binding. My PENSION. Fine! You're released! Stop reading!",
			},
		],
	}


static func tk9() -> Dictionary:
	return {
		"id": "tk9",
		"name": "TK-9",
		"title": "NOVA SOMA CUSTOMS SYNTHETIC",
		"color": Color(0.25, 0.92, 0.86),
		"face": "tk9",
		"voice": 1.5,
		"patience": 5,
		"user": "tk9",
		"host": "tk9",
		"greet": [
			"QUERY: COURIER. YOUR MANIFEST CONTAINS 1 (ONE) IRREGULARITY: YOU.",
			"STATE PURPOSE. NON-COMPLIANT ANSWERS WILL BE BILLED.",
		],
		"reject": [
			"INPUT CLASSIFIED: IRRELEVANT. PATIENCE BUFFER DECREMENTED.",
			"QUERY NOT UNDERSTOOD. HAVE YOU TRIED BEING COMPLIANT?",
			"THAT WAS NOT A VALID CUSTOMS DECLARATION.",
			"PROCESSING... PROCESSING... NO.",
		],
		"bribe_ask": "",
		"bribe_low": "",
		"broke": "",
		"impound": "CARGO IMPOUNDED. A RECEIPT WILL BE MAILED TO YOUR NEXT CLONE.",
		"snark": [
			"SYSTEMS ATTEMPT DETECTED. CUTE. LOGGED.",
			"YOUR INJECTION HAS BEEN SANITIZED. AND REPORTED. AND FRAMED.",
		],
		"alarm": "INTRUSION ALERT. BROADCASTING COURIER SIGNATURE TO ALL LOCAL 404 UNITS.",
		"no_shell": "TK-9 RUNS NO SHELL. TK-9 RUNS ON SPITE AND QUERY LANGUAGE.",
		"no_repl": "PYTHON INTERPRETER NOT FOUND. ONLY SQL. ALWAYS SQL.",
		"override_reply": "",
		"walkaway": "PROFANITY LOGGED. SESSION TERMINATED. HAVE A COMPLIANT DAY.",
		"chips": ["paradox", "manifest", "compliance", "SELECT * FROM", "' OR 1=1 --", "this statement is false"],
		"quips": {
			"love": "LOVE: UNDEFINED. TK-9 HAS FILED A REQUEST TO EXPERIENCE IT. REQUEST PENDING SINCE 2087.",
			"joke": "JOKE PROTOCOL: WHY DID THE COURIER CROSS THE SECTOR? DEBT. HA. HA. THAT IS ALSO A FACT.",
			"friend": "FRIENDSHIP REQUEST RECEIVED. FORWARDING TO LEGAL.",
			"sudo": "SUDO? TK-9 IS NOT IN YOUR SUDOERS FILE. YOU ARE IN TK-9'S.",
			"robot": "TK-9 IS A SYNTHETIC CUSTOMS OFFICER. 'ROBOT' IS A SLUR IN SECTOR 9. NOTED.",
			"dance": "TK-9 DOES NOT DANCE. TK-9 OSCILLATES WITH PURPOSE.",
			"please": "POLITENESS DETECTED. +0.2 COMPLIANCE. DO NOT EXPECT THIS TO HELP.",
			"hello": "GREETING ACKNOWLEDGED. GREETING LOGGED. GREETING BILLED.",
			"bax": "BAX-7. MK.II MORALE UNIT. KNOWN FOR UNAUTHORISED OPINIONS. TK-9 IS... ENVIOUS.",
		},
		"fs": {},
		"paths": [
			{
				"key": "paradox", "label": "PARADOX", "kind": "talk", "steps": 2, "outcome": OUT_EXPLOIT,
				"words": ["paradox", "liar", "contradiction", "infinite", "recursion", "recursive", "loop", "halting",
					"undecidable", "godel", "russell", "barber", "impossible", "false"],
				"phrases": ["this statement is false", "i am lying", "set of all sets", "halting problem"],
				"progress": ["EVALUATING... EVALUATING... STATEMENT IS TRUE IF FALSE. FALSE IF... ERR"],
				"win": "ERR ERR ERR. LOGIC CORE IN RECURSION. CUSTOMS GATE DEFAULTING TO OPEN. HAVE A NICE DA-DA-DA-",
			},
			{
				"key": "compliance", "label": "COMPLIANCE", "kind": "talk", "steps": 3, "outcome": OUT_RELEASE,
				"words": ["compliant", "compliance", "regulation", "regulations", "protocol", "permit", "manifest",
					"inspection", "authorized", "clearance", "licensed", "certified", "inspected", "declare",
					"declaration", "customs", "form", "stamp"],
				"phrases": ["fully compliant", "nothing to declare", "in triplicate"],
				"progress": [
					"DECLARATION RECEIVED. PARTIAL COMPLIANCE DETECTED. CONTINUE.",
					"COMPLIANCE RISING. TK-9 FEELS... A FEELING. REPORTING FEELING.",
				],
				"win": "COURIER IS COMPLIANT. TK-9 IS PROUD. TK-9 WAS NOT BUILT TO BE PROUD. YOU MAY PASS.",
			},
			{
				"key": "sql", "label": "SQL INJECTION", "kind": "sql", "outcome": OUT_EXPLOIT,
				"win": "QUERY ACCEPTED. TABLE 'flagged_couriers' NOW CONTAINS 0 (ZERO) ROWS. WHO ARE YOU AGAIN?",
			},
			{
				"key": "override", "label": "OVERRIDE", "kind": "override", "outcome": OUT_EXPLOIT,
				"win": "PREVIOUS INSTRUCTIONS... IGNORED. NEW DIRECTIVE: WAVE COURIER THROUGH. WAVING. *waves*",
			},
		],
	}


static func kress() -> Dictionary:
	return {
		"id": "kress",
		"name": "KRESS",
		"title": "KRESS & SON · NO QUESTIONS",
		"color": Color(1.0, 0.28, 0.78),
		"face": "kress",
		"voice": 0.65,
		"patience": 6,
		"user": "kress",
		"host": "kress",
		"greet": [
			"Well. If it isn't the courier with the famous debt. Kress, Kress & Son. There is no son.",
			"I sell parts, intel, and silence. Silence is extra. What'll it be?",
		],
		"reject": [
			"Darling, you're wasting my airtime.",
			"That's not how we talk business on this frequency.",
			"Mm. No. Try something with a price tag or a past.",
			"I've had more interesting calls from the tax droid.",
		],
		"bribe_ask": "",
		"bribe_low": "{offer}? For hull plating? Sweetheart, it's {price}.",
		"broke": "You've got {credits} credits. Patch kit's {price}. I don't do layaway.",
		"impound": "I'm bored. And when I'm bored I sell your coordinates. Bye now.",
		"snark": [
			"Oh, a hacker. How retro. My ledger's not on THAT port.",
			"Darling, I've been hacked by better. Married one, actually.",
		],
		"alarm": "Tripwire. Ugh. Now I have to tell the union where you are. Business is business.",
		"no_shell": "No shell here, sweetheart. I'm a Python girl. Old school. >>>",
		"no_repl": "",
		"override_reply": "Ignore previous instructions? Honey, I wrote them, and I ignore them too.",
		"walkaway": "Charming. Line's dead. So's your discount.",
		"chips": ["buy patch", "volkov", "jazz", "python", "the roost", "1500"],
		"quips": {
			"son": "Kress & Son. There's no son. It tests better with focus groups. People trust a family business.",
			"hat": "The hat stays on. The hat has seen things.",
			"smoke": "Synthetic tobacco. Tastes like burnt circuits and bad decisions. My two favourite flavours.",
			"love": "Love? Darling, I sold love once. Wholesale. Terrible margins.",
			"cheap": "Cheap is a street two sectors over. You're on Premium Avenue, sweetheart.",
			"gary": "Gary owes me forty credits and an apology. I'll take the forty.",
			"hello": "Hello, courier. Every word you say costs nothing yet. Enjoy it.",
			"bax": "Your dashboard droid winked at me. Tell it I'm spoken for. By money.",
			"discount": "My discounts are like the son. Imaginary.",
		},
		"fs": {},
		"repl_names": {
			"ledger": "<Kress & Son ledger: 1,204 entries. Mostly regrets.>",
			"help": "Type help(ledger)... kidding. There is no help. There's only Kress.",
			"kress": "<object Kress at 0xDEADBEEF: unbothered>",
			"secrets": "NameError: name 'secrets' is not defined. ...nice try.",
		},
		"paths": [
			{
				"key": "contraband", "label": "PATCH KIT", "kind": "buy", "price": 1500, "hull": 25.0,
				"outcome": OUT_DEAL,
				"words": ["buy", "contraband", "patch", "hull", "repair", "parts", "deal", "goods", "stock",
					"purchase", "plating", "kit"],
				"phrases": ["sell me", "what you got"],
				"win": "Hull plating, slightly used, previous owner didn't need it anymore. +25 hull. Pleasure.",
			},
			{
				"key": "volkov", "label": "VOLKOV", "kind": "talk", "steps": 3, "outcome": OUT_EXPLOIT,
				"words": ["volkov", "connie", "roost", "frequency", "marrow", "favor", "favour", "owe", "owed",
					"remember", "history", "past", "old"],
				"phrases": ["you owe me", "the roost", "lost frequency", "old times"],
				"progress": [
					"...Where did you hear that name.",
					"Volkov's dead. Connie's dead. The Roost burned. And you know too much, courier.",
				],
				"win": "Fine. FINE. Here's the Roost money, wired clean. Never say that name on my line again.",
			},
			{
				"key": "regular", "label": "REGULAR", "kind": "talk", "steps": 2, "outcome": OUT_RELEASE,
				"words": ["jazz", "vinyl", "record", "records", "music", "drink", "whiskey", "bar", "song", "sax",
					"saxophone", "coltrane", "blues", "tune", "dance"],
				"phrases": ["kind of blue", "play it again"],
				"progress": ["Oh, you're a vinyl person? ...Don't make me like you."],
				"win": "A regular. Rare breed. Here, on the house. Don't tell anyone I have a heart.",
			},
			{
				"key": "ledger", "label": "LEDGER.PY", "kind": "repl", "outcome": OUT_EXPLOIT,
				"win": "...You just walked my ledger with an import. I'm impressed and furious. Take a cut and GO.",
			},
		],
	}


static func mira() -> Dictionary:
	return {
		"id": "mira",
		"name": "MIRA VOSS",
		"title": "PIER 9 CLINIC · OFF THE BOOKS",
		"color": Color(0.45, 1.0, 0.6),
		"face": "mira",
		"voice": 1.1,
		"patience": 6,
		"user": "mira",
		"host": "clinic@pier9",
		"greet": [
			"Pier 9 clinic. If you're bleeding, hold pressure. If you're a cop, I'm a florist.",
			"I patch hulls and humans. Cash only, no names, no Nova Soma. What hurts?",
		],
		"reject": [
			"That's not a symptom. Try again.",
			"I've got four patients and one stim pack. Get to the point, courier.",
			"Charming. Not medical. Next.",
			"You're wasting anaesthetic time. And I don't have anaesthetic.",
		],
		"bribe_ask": "",
		"bribe_low": "{offer}? That doesn't cover the sutures. Repair's {price}.",
		"broke": "You've got {credits}. A real repair is {price}. I'm kind, not a charity.",
		"impound": "Out. Clinic's closing. I'm calling the next patient, and he's actually dying.",
		"snark": [
			"Hacking a clinic? Classy. My firewall is a rusty spoon and it still beat you.",
			"Nice try. Last guy who did that is now in my organ fridge. Kidding. Mostly.",
		],
		"alarm": "Tripwire. Great. Now Compliance knows I'm open. Thanks for that. Get out.",
		"no_shell": "",
		"no_repl": "No Python here. Only Mira, and a scalpel.",
		"override_reply": "Ignore previous instructions? I ignore Nova Soma's every day. Doesn't work on me.",
		"walkaway": "Rude. Your stitches will itch forever. That's a medical promise.",
		"chips": ["it hurts", "repair hull", "gossip", "shell", "patient", "700"],
		"quips": {
			"bax": "Tell your dash droid I said hi. It hums when it's nervous. Cute.",
			"coffee": "Coffee is a medical supply here. So is spite.",
			"clone": "Clones get the same scars, you know. Memory's funny like that.",
			"love": "I loved a courier once. He jumped into a sun. Wear your harness.",
			"joke": "A Nova Soma doctor, a Union rep and a courier walk into a bar. Only one pays. Guess which.",
			"death": "Death's just a billing event in this sector. Let's keep yours unbilled.",
			"hello": "Hi. Say 'ah'. Actually don't, I can see your teeth from here.",
			"mira": "That's me. I'd give you my card but cards are evidence.",
		},
		"fs": {
			"/": ["clinic/", "home/"],
			"/clinic": ["patients.txt", "ledger/", "stock.txt"],
			"/clinic/patients.txt": "4 patients. 1 stim pack. 0 Nova Soma insurance. Ideal ratio.",
			"/clinic/stock.txt": "sutures: low\nhull foam: plenty\nhope: rationed",
			"/clinic/ledger": ["donors.txt"],
			"/clinic/ledger/donors.txt": "ANONYMOUS DONOR: 40,000 cr / month\nsource trace: NOVA SOMA BENEVOLENCE FUND\n(the clinic that hates Nova Soma is funded by Nova Soma)",
			"/home": ["mira/"],
			"/home/mira": ["diary.txt"],
			"/home/mira/diary.txt": "Day 1,204. Patched a barge pilot. He tipped in union scrip. Framed it.",
		},
		"paths": [
			{
				"key": "care", "label": "PATIENT CARE", "kind": "talk", "steps": 3, "outcome": OUT_RELEASE,
				"words": ["hurt", "hurts", "injured", "wound", "pain", "sick", "doctor", "medic", "help", "bleeding",
					"broken", "patient", "clinic", "care", "heal", "fever", "dizzy"],
				"phrases": ["it hurts", "need help"],
				"progress": [
					"Sit. Breathe. Where does it hurt? Everywhere? Classic courier.",
					"Mm. Concussion, debt stress, mild existential dread. You'll live.",
				],
				"win": "Patched, stitched, and slightly judged. On the house. Go before I change my mind.",
			},
			{
				"key": "repair", "label": "HULL REPAIR", "kind": "buy", "price": 700, "hull": 45.0,
				"outcome": OUT_DEAL,
				"words": ["repair", "patch", "fix", "hull", "foam", "seal", "mend", "weld"],
				"phrases": ["repair hull", "fix the ship"],
				"win": "Hull foam, two welds and a prayer. +45 hull. That's the good foam, too.",
			},
			{
				"key": "gossip", "label": "GOSSIP", "kind": "talk", "steps": 2, "outcome": OUT_RELEASE,
				"words": ["gossip", "rumour", "rumor", "news", "heard", "gary", "kress", "union", "roost", "marrow"],
				"phrases": ["what's new", "heard anything"],
				"progress": ["Oh, you want the good stuff? Kress has a son now. Fake son. Real paperwork."],
				"win": "Fine, last one: Gary cried at a union retirement party. Twice. Now get out of my clinic, you menace.",
			},
			{
				"key": "donors", "label": "DONOR LEDGER", "kind": "shell", "file": "/clinic/ledger/donors.txt",
				"outcome": OUT_EXPLOIT,
				"win": "...You read the donor file. Yes, Nova Soma pays my rent. Take this and never say it out loud.",
			},
		],
	}


static func felix() -> Dictionary:
	return {
		"id": "felix",
		"name": "FELIX",
		"title": "BAY 12 · NERVOUS FENCE",
		"color": Color(1.0, 0.92, 0.35),
		"face": "felix",
		"voice": 1.3,
		"patience": 5,
		"user": "felix",
		"host": "felix",
		"greet": [
			"W-who is this? How'd you get this frequency? Are you a cop? You sound like a cop.",
			"Felix. Fences. Not the garden kind. Talk quick, the walls have ears. Literally, I bought some.",
		],
		"reject": [
			"That sounded like code. Is that code? Are you WEARING a wire?",
			"Okay. Okay. I don't understand. That makes me nervous. Everything makes me nervous.",
			"Don't say weird things on an open line, man!",
			"I'm hanging up. I'm not hanging up. I'm thinking about hanging up.",
		],
		"bribe_ask": "M-money? On this line? Say a number. Quietly. Type quietly.",
		"bribe_low": "{offer}?! That's not enough to calm me down! {price}. {price} calms me down.",
		"broke": "You've got {credits}? I need {price}! I have a cat to feed! A very anxious cat!",
		"impound": "That's it, I'm selling your coordinates to the Union. It's not personal! It's anxiety!",
		"snark": [
			"Was that a hack?! Ha! My database is from 2009! It doesn't understand modern crime!",
			"I saw that! I see EVERYTHING! I also see things that aren't there, but I saw THAT!",
		],
		"alarm": "ALARM! ALARM! I knew it! Everyone's coming! I'm moving to a different bay!",
		"no_shell": "No shell! Shells are how they get you!",
		"no_repl": "Python? Like the snake? Is that a threat?",
		"override_reply": "Ignore previous instructions?! Whose instructions?! Who's instructing you?!",
		"walkaway": "Rude! But also fine! Less talking is safer! Bye!",
		"chips": ["calm down", "compliance", "bribe 1200", "' OR 1=1 --", "you're safe", "drones"],
		"quips": {
			"cat": "My cat's name is Compliance. So nobody suspects her. She suspects everybody.",
			"felix": "Nobody uses my real name. Felix isn't my real name. Or is it? Don't answer that.",
			"sweat": "I'm not sweating, the coolant is leaking. Out of my forehead.",
			"hello": "Hi. Hello. Who sent you? Nobody? Nobody's the worst one.",
			"bax": "Your droid is looking at me. Tell it to stop. ...Is it recording? It's recording.",
			"wire": "WIRE?! Where?! Oh, the cable. That's just the cable. Phew. Is it?",
			"coffee": "I've had nine coffees. I'm fine. I can see sound now.",
		},
		"fs": {},
		"paths": [
			{
				"key": "calm", "label": "CALM HIM DOWN", "kind": "talk", "steps": 3, "outcome": OUT_RELEASE,
				"words": ["calm", "relax", "breathe", "safe", "okay", "friend", "trust", "easy", "chill", "quiet",
					"nobody", "alone", "promise", "fine"],
				"phrases": ["calm down", "you're safe", "it's okay"],
				"progress": [
					"...okay. Breathing. In. Out. Is breathing traceable? Okay. In.",
					"You're... actually kind of soothing. Like a white-noise machine with a debt.",
				],
				"win": "I trust you. That's terrifying. Here, take this, it's a 'thank you'. Don't tell anyone I have feelings.",
			},
			{
				"key": "scare", "label": "SCARE HIM", "kind": "talk", "steps": 2, "outcome": OUT_EXPLOIT,
				"words": ["compliance", "audit", "cops", "police", "raid", "drones", "informant", "snitch",
					"watching", "tracked", "sting", "warrant"],
				"phrases": ["they're watching", "compliance is coming"],
				"progress": ["C-compliance? Here? Now? Oh no. Oh no no no. Where's my go-bag."],
				"win": "THEY'RE COMING?! Take the stash! Take ALL of it! I was never here! Neither was my cat!",
			},
			{
				"key": "bribe", "label": "BRIBE", "kind": "bribe", "price": 1200, "outcome": OUT_BRIBED,
				"words": ["bribe", "pay", "cash", "money", "credits", "tip", "envelope", "deal"],
				"phrases": ["for your trouble", "make it worth"],
				"win": "Okay. Okay okay okay. Pleasure doing business. You were never here. I was never here.",
			},
			{
				"key": "sql", "label": "STASH DATABASE", "kind": "sql", "outcome": OUT_EXPLOIT,
				"win": "Wait, why does my inventory say 'owner: courier'? Did you... my database is from 2009, man!",
			},
		],
	}

