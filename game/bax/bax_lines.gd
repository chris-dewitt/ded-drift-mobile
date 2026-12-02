extends RefCounted
## Bax (BAX-7, Mk.II Navigation/Morale Unit, bolted to your dash) and the
## other voices on the comm. Tone reference: docs/BAX_VOICE.md in the
## original Dead-Drift repo: Cockney first, droid second; sardonic affection;
## registers standard / dark-vulnerable / manic glee. Never mean to the pilot.
## Lines are original to Ded Drift. pick() never repeats a line it used in
## the last three picks from the same pool.

# --- Bax: flight ---------------------------------------------------------------------

const FIRST_SECTOR := [
	"Right, mate. Left thumb points us, right thumb pushes. Try not to hit anythin' expensive.",
	"Morning, courier. Bax-7, your navigation and morale unit. Mostly morale. Left thumb aims, right thumb goes.",
	"Seventeenth pilot I've been bolted to. You've got the best thumbs so far. Left one steers, right one burns.",
]
const SECTOR_START := [
	"Sector %d. Smells like debt in here.",
	"Sector %d. Same rusty bucket, fresh new ways to die.",
	"Sector %d. Keep the pointy end forward, yeah?",
	"Sector %d. Scanners show rocks, repo men and regret. Standard.",
	"Welcome to sector %d. Population: us, and everyone who wants our cargo.",
	"Sector %d. I've got a good feeling about this one. I always say that. Ignore me.",
	"Sector %d, mate. If anyone asks, we're a hospital ship.",
	"Into sector %d. Nova Soma's put up more billboards. Lovely. Very calming.",
	"Sector %d. Hull's holding, cargo's quiet, I'm chatty. Perfect conditions.",
	"Sector %d. Last pilot called this stretch 'the tax'. He was not wrong.",
	"Right then, sector %d. Gate's somewhere out there. So's everything that wants to hit us.",
	"Sector %d. Deep breath. I don't breathe. Do it for both of us.",
]
const IDLE := [
	"Quiet out here. Too quiet. I've said that to four pilots. Two were right.",
	"Did you know a Mk.II morale unit can run for ninety years? I'm at thirty-one. Halfway to retirement. Ha.",
	"I used to be bolted to a luxury yacht. Had a cup holder. You don't have a cup holder.",
	"Gary from Local 404 once repo'd a ship mid-wedding. Took the cake and all. Lovely man, really.",
	"If we pay off the debt, I want a window. Just a little one. To look out of.",
	"Nova Soma says clone memories 'mostly transfer'. Mostly. Have a think about that.",
	"Fun fact: this ship's paint is load-bearing. Don't scratch it.",
	"I'm not saying the coffee machine's haunted. I'm saying it makes coffee when we're both asleep.",
	"Somewhere out there, a courier with no debt is having a lovely day. Rude.",
	"Humming a little tune. Don't mind me. It's called 'Interest Compounds Monthly'.",
	"You're doing well, by the way. I don't say it enough. I'm saying it now. Moving on.",
	"Space is mostly nothing, mate. Shame the nothing's so expensive.",
	"Three things I miss: depot gossip, warm solder, and pilots who used the indicators.",
	"Nova Soma's quarterly profit just went up two percent. Because of us. Feel proud. Or sick. Either.",
	"I counted the rivets on the dash. Four hundred and twelve. One's loose. It's fine. It's probably fine.",
	"Every courier thinks they'll be the one who pays it off. ...You might be, though. Honestly.",
]
const SLINGSHOT := [
	"Ooh, lovely slingshot! Engines are singin', mate.",
	"Whipped round that like a pro. Overdrive's yours.",
	"Gravity, mate. Free speed. Nobody bills you for it. Yet.",
	"OI! Look at that arc! Somebody frame that trajectory!",
	"Physics just did us a favour. First time all week.",
	"THAT'S how you use a gravity well! Not as a parking spot!",
	"Slingshot! I felt that in me capacitors. Lovely.",
	"Round the well and out the other side, smooth as a union lunch break.",
	"Perfect pass. If I had a hat, I'd throw it.",
	"YES! Overdrive! Let's go somewhere we can't afford!",
	"That's a textbook slingshot. Which textbook? The one I'm writin' about you.",
	"Cheers, gravity. Same time next sector?",
]
const FAST := [
	"Bit quick, mate. I like it. The hull doesn't.",
	"We are going SO fast. Is this legal? Don't answer that.",
	"Speedometer's in the red, which on this ship is also where the paint is.",
	"Oi, Mr. Overdrive! Look at you go!",
	"Faster than a Nova Soma refund. Which, granted, is a low bar.",
	"If anyone's chasing us, they're chasing us sadly now.",
	"Lovely velocity. Now stop before the stars complain.",
	"WHEEE. Sorry. Professional unit. Professional wheee.",
]
const CLOSE_CALL := [
	"WHOA that was close. I felt the paint wince.",
	"Mate! That rock had our name on it! And our debt number!",
	"Missed by a whisker. I don't have whiskers. I've got anxiety.",
	"...right. Breathe. I'll breathe. You fly.",
	"Close one. My whole life flashed. It's mostly dashboards.",
	"That's a near miss, courier. Let's not make it a near hit.",
	"Ooh, threaded that needle. Do it again but further away.",
	"I'm adding that to the list of things I never want to see again.",
]
const SUSTAINED_FIRE := [
	"YES MATE. Give 'em the lot!",
	"OI OI OI, empty that magazine! Empty it!",
	"The guns are SINGIN' up there! Don't stop!",
	"Somebody tell accounting we're spending ammo like it's free! IT IS!",
	"Every bullet's a sternly worded letter to the universe!",
	"I'd fire too if I had hands! I'd be FIRING!",
	"That's the spirit they decommissioned me for! KEEP GOING!",
	"Trigger discipline is for cowards! Fire, mate, FIRE!",
	"Look at us! Two units expressin' ourselves through ordnance!",
	"Sustained fire detected. Internal review: I LOVE IT.",
]
const FIRST_KILL := [
	"First one down. Sector knows we're here now.",
	"Target scrapped. I'm keeping score. It's one. We're winning.",
	"There we go. That's one for the logbook. I don't keep a logbook. It's in me 'ead.",
	"Beautiful shot. Or lucky. Not gonna ask.",
	"First scrap of the sector. The other rocks are takin' notes.",
	"Kill confirmed. Threat assessment updated: we're the threat now.",
	"Got one! Knew you had it in you, mate.",
	"Bang. That's a vibe shift, courier.",
	"First blood. Well, first rock dust. Same thing out here.",
	"One down. Plenty more where that came from. Unfortunately.",
]
const BARGE_SPOTTED := [
	"Repo barge! Local 404. Gary's lot. Leg it!",
	"Union barge inbound. They've got paperwork AND harpoons.",
	"Barge on the scope, mate. Big, slow, and absolutely furious about our debt.",
	"That's a Local 404 hull. Don't let it hug us. It's not a hugger. It's a clamper.",
	"Repo men. I can smell the clipboards from here.",
	"Here comes the Union. Keep moving. They hate moving targets. Bad for the forms.",
	"Barge! Ooh, it's got new paint. Our money, that is. Our money's paint.",
	"Local 404 incoming. If they clamp us, thrust like your pension depends on it.",
	"Big lad off the starboard bow. Repo barge. Faster than it looks. Not as fast as us.",
	"It's Gary's barge. I'd recognise that dented bumper anywhere.",
	"Repo barge spotted. Shoot it, outrun it, or sweet-talk it. Pick two.",
	"Barge alert! I'm activating my 'panic calmly' subroutine.",
]
const CLAMPED := [
	"They've harpooned us! Thrust away hard or shoot the barge!",
	"Tether's on! Pull, mate, PULL! Or shoot it, that works too.",
	"We're clamped! Hull's drainin'! Five good shots and that harpoon lets go!",
	"Harpoon in the hull! I'm not panicking! I'm reacting enthusiastically!",
	"They've got us on a leash! Burn away from 'em, full thrust!",
	"Clamp's on and the meter's running! Snap it or shoot it, courier!",
	"OI! Hands off the merchandise! That's US, we're the merchandise!",
	"We're being towed, mate! Like a shopping trolley! Fight it!",
	"Tether locked! Remember: they're slower than us. Drag 'em till it snaps!",
	"Union grip detected! I've seen this before. It ends badly if you sit still.",
]
const SNAPPED := [
	"Tether snapped! Ha! Tell Gary to file a grievance.",
	"Free! That harpoon's comin' out of his overtime.",
	"SNAP! Did you hear that? That was the sound of freedom. And a cable.",
	"Off the leash! Proper strong pull, that. You been working out?",
	"Cable's gone! Barge is stunned! Let's be elsewhere!",
	"There goes the harpoon. Bill us, Gary. Oh wait, you already did.",
	"We broke the tether! I'm logging that as 'assertive driving'.",
	"Unclamped and fabulous! Go, go, go!",
]
const STUNNED := [
	"Barge is seein' stars. Go, go, go!",
	"That's a stunned barge. Bit of salvage for us, ta.",
	"Union's out cold! Grab some distance!",
	"Barge disabled! Bet they're on the radio to HQ cryin' right now.",
	"Put 'em to sleep! Lovely! Don't wake 'em!",
	"Repo barge: temporarily decommissioned. Like me, but brief.",
	"Stunned the big lad! Union's gonna feel that in their quarterly.",
	"That'll leave a mark on someone's performance review!",
	"OI! Local 404 just learned what 'moving target' means!",
	"Barge is dead in the water! Well. Dead in the void. You know what I mean.",
]
const HULL_LOW := [
	"Hull's under thirty. I can see space through the floor, mate.",
	"We're leaking. Not badly. Just... everywhere.",
	"Hull warning. Find a patch kit before the patch kit finds our corpse.",
	"Thirty percent hull. I'm not worried. I'm 'professionally concerned'.",
	"The hull's making a noise I've only heard twice. Both times, new pilot.",
	"Low hull, courier. Fly like we're made of glass. We nearly are.",
	"Bit of a breeze in the cockpit. That's new. That's bad.",
	"Hull's critical-adjacent. Ease off the rocks, eh?",
	"I'm rerouting power to 'please don't die'. It's a real setting.",
	"We're held together by rivets and optimism. Mostly optimism.",
]
const PANIC := [
	"...hull's nearly gone, mate. Please.",
	"Single digits. I don't usually beg. I'm begging.",
	"Get us out. Wherever you can. Just get us out.",
	"Last pilot I had this low didn't make it. You're going to make it.",
	"I'm not panicking. ...I'm panicking a bit.",
	"Whatever you've got left, use it. Please.",
	"Mate. Look at the hull. Tell me you're seeing what I'm seeing.",
	"I'm going to be quiet so you can think.",
	"We've come too far. Don't let them bolt me onto another clone.",
	"...if this is it, you weren't the worst pilot I've had. Not even close.",
]
const CORE := [
	"That's a gravity well, not a car wash!",
	"Mind the singularity, it doesn't do refunds.",
	"We just licked a black hole, mate. Don't do that.",
	"OI! The middle bit is the bad bit! Go round!",
	"Core contact! That's how you get spaghettified, that is!",
	"The well's trying to eat us. Let's not be lunch.",
	"Gravity says hello. Gravity says it LOUDLY.",
	"Hull just aged ten years. Stay out of the middle!",
]
const JUMP_READY := [
	"Gate's hot! Hit JUMP when you're clear.",
	"Jump gate open! Let's not be here anymore!",
	"Gate's lit up like a Nova Soma billboard. JUMP when ready!",
	"There's our exit, mate. Smash that JUMP button.",
	"Gate charged! I've packed. I've always been packed.",
	"Jump's ready! Leave the rocks, take the cargo.",
	"Gate's open, courier. Last one to jump pays the debt. Oh. It's us either way.",
	"JUMP's lit! Let's go be poor somewhere new!",
	"Gate online! I'll miss this sector. I won't. Go.",
	"Exit's open! Hit it before something else hits us!",
]
const JUMP_CLAMPED := [
	"Can't jump with a harpoon in us! Snap it first.",
	"We'd drag the barge through the gate with us! Shake 'em off!",
	"Gate won't take us with a Union cable attached. Health and safety.",
	"Tether first, jump second! Physics is very strict about the order.",
	"No jumping while clamped. Rules. Gary's rules, but still.",
	"Jump denied! We're not taking Gary on holiday!",
]
const WARP := [
	"Wheeeee!",
	"Hold onto your clone insurance!",
	"Gate's taking us! Mind the lurch!",
	"Off we pop!",
	"Jumping! Don't look at the colours too long.",
	"Bye, sector! Never call!",
]
const PATCH := [
	"Patch kit. Duct tape of the gods.",
	"Hull patch acquired! I feel ten percent less ventilated.",
	"Ooh, a patch kit. That's the good stuff. Smells like glue and hope.",
	"Patched up! The hull says thank you. In creaks.",
	"Repair kit! Like a plaster for a ship. A very big plaster.",
	"That'll hold. Probably. Patch kits are mostly confidence.",
	"Hull mended! Fewer holes, fewer problems.",
	"Lovely bit of patching. Somebody put that on the ship's fridge.",
]
const SCRAP := [
	"Scrap! That's... four percent of one payment. Lovely.",
	"More scrap. We're practically landed gentry.",
	"Salvage! Somebody's loss is our very small gain.",
	"Ooh, shiny! Credits! Debt's down by a rounding error!",
	"Grabbed some scrap. Nova Soma just felt a breeze in its wallet.",
	"Salvage acquired. I'm calling it 'the retirement fund'. It's a joke. Laugh.",
	"Scrap! Every little helps. Especially when the 'little' is all we've got.",
	"Cha-ching. Very small cha-ching. Cha.",
	"That's going straight to the debt. Well. Near the debt. Waving at the debt.",
	"Collected! I'm adding it to our tiny, sad treasure pile.",
]
const RAIDERS := [
	"Krellborn raiders! Pirates with dental plans. Shoot 'em!",
	"Pirate fighters, mate. Fast, but made of tinfoil.",
	"Krellborn! They want the cargo, the ship, and probably your boots.",
	"Raiders inbound! They circle, they shoot, they shout. Mostly they shout.",
	"Pirates! Proper ones! Not like the Union. Well. Similar.",
	"Krellborn fighters on the scope! Keep turning, they hate that.",
	"Raiders! Aim where they're GOING, not where they are!",
	"Here come the Krellborn. Fun fact: they're also in debt. To Nova Soma. Small universe.",
	"Pirate ships! Shoot first, negotiate never!",
	"Raiders! Lovely little ships. Shame we have to explode 'em.",
]
const RAIDER_KILL := [
	"Raider down! Pop goes the pirate!",
	"Got one! The Krellborn are short a fighter and a bad attitude!",
	"Pirate scrapped! Bounty's ours, mate!",
	"BOOM! Tell your friends, raider! Oh. You can't.",
	"That's one less pirate in the universe. Universe says ta.",
	"Krellborn fighter eliminated! I'm doin' a little dance in me circuits.",
	"Down he goes! Tinfoil, I told you!",
	"Raider splashed! Lovely shooting, courier!",
	"OI! That's a kill! Somebody ring the bell!",
	"Another pirate learns about gravity! And bullets!",
]
const DRONES := [
	"Compliance drones. Little flying fines. Don't let 'em touch us!",
	"Nova Soma drones inbound. They explode. Like their interest rates.",
	"Drones! Each one's a walking lawsuit with a bomb strapped on.",
	"Compliance drones, mate. Shoot 'em before they hug us.",
	"Here come the drones. They're slow. They're stubborn. They're very explodey.",
	"Corporate drones! Like middle management, but airborne.",
	"Drone swarm! Don't let 'em close, they don't do personal space.",
	"Nova Soma's sent its little friends. Let's be rude to 'em.",
]
const DRONE_KILL := [
	"Drone popped! Fine cancelled!",
	"Compliance drone: non-compliant now!",
	"Got the drone! One less tiny tax collector!",
	"Pop! That's a refund, that is!",
	"Drone down! Nova Soma's sending us a bill for that. Ignore it.",
	"Drone scrapped! Lovely. Do the rest.",
	"Bang! Drone's filed itself under 'debris'.",
	"That drone just got audited. By bullets.",
]
const ALERTED := [
	"Every barge in the sector's got our plates thanks to that alarm. Fly like you mean it!",
	"Alarm's still ringin' in my ears. Barges are coming. All of 'em.",
	"That hack went loud, mate. Expect company. Immediate company.",
	"The Union knows where we are. Lovely. Let's be somewhere else, quickly.",
	"Security alert's out. I'd say 'stay calm' but I'd be lying.",
	"We tripped the alarm. Barges inbound from second one. Floor it!",
]

# --- other voices on the comm ----------------------------------------------------------

const GARY_SPOTTED := [
	"Courier, this is Repo Unit 7. Please hold still. It makes the paperwork easier.",
	"Local 404 here. You're three payments behind and one barge ahead. Not for long.",
	"This is Gary. I'm on my lunch break, so let's make this quick, yeah?",
	"Attention courier: you are being repossessed. Please remain calm and slow.",
	"Gary here. Don't make me do the long form. The long form has carbon copies.",
	"Repo Unit 7 to courier: nothing personal. It's in the contract. Page four hundred.",
	"You fly fast for a man with no credit, courier.",
	"Local 404. We have your ship's name, your clone number and your mother's maiden name.",
]
const GARY_CLAMPED := [
	"Got you. Now sit tight while I fill in form R-12.",
	"Harpoon secure. Please do not struggle, it voids the warranty.",
	"Clamped! Ha! Thirty-one years and it never gets old.",
	"Lovely. Now hold still, the torch cutter needs a steady hull.",
	"That's a firm grip, courier. Union-trained.",
	"Don't thrust against the tether. ...Oh, you're doing it anyway.",
]
const GARY_SNAPPED := [
	"My harpoon! That was Union property!",
	"Unbelievable. Do you know what a new cable costs?",
	"Cable's gone. I'm writing this up. In TRIPLICATE.",
	"You snapped it! Who taught you to fly like that?!",
	"Right. Right. That's a grievance. That's a formal grievance.",
	"That's coming out of MY bonus, courier!",
]
const GARY_STUNNED := [
	"Ow. My barge. My lovely barge.",
	"Systems down! Deb! DEB! Get the manual!",
	"You shot the barge?! That's... that's assault on a union vehicle!",
	"Stunned. Fine. I needed a sit-down anyway.",
	"Everything's flashing red. Is that bad? Deb says that's bad.",
	"I'll be back online in a minute. Don't go anywhere. ...Please?",
]
const KRELLBORN := [
	"Krellborn Free Company! Drop the cargo, keep your teeth!",
	"Nice ship, courier! It'll look better in pieces in OUR hangar!",
	"Yarr! Or whatever. Hand over the goods!",
	"We're pirates, courier. It's like being a courier, but with honesty.",
	"The Krellborn don't negotiate! We do arts and crafts with your hull!",
	"Your debt's someone else's problem today! Your cargo's ours!",
	"Hold still! Our targeting computer is very old and very sad!",
	"Krellborn salute you! With guns! Mainly the guns!",
	"Cargo or carnage, courier! We accept both!",
	"Ha! You call that evasive? My nan flies better and she's a toaster!",
]
const NOVA_SOMA := [
	"NOVA SOMA ANNOUNCEMENT: Debt is a journey. Enjoy the ride.",
	"NOVA SOMA: Your clone has been backed up. Please die responsibly.",
	"PUBLIC NOTICE: Unlicensed hope detected in this sector. Please report it.",
	"NOVA SOMA FINANCIAL: Interest rates are now even more interesting!",
	"SOMACOLA: Now with 30% more compliance! Taste the obedience!",
	"REMINDER: Smiling is mandatory in Nova Soma space. Please smile.",
	"NOVA SOMA: Have you considered selling a memory? Ask about our rates.",
	"PUBLIC SERVICE: Repo barges are your friends. Please let them hug you.",
	"DECANT-U: Second body 50% off! Terms and conditions apply. Forever.",
	"NOVA SOMA: This sector is monitored for your safety and our profit.",
	"ANNOUNCEMENT: Today's lucky courier number is yours! You owe 12% more!",
	"NOVA SOMA: Thank you for flying in debt. We appreciate your contribution.",
]
const DRONE_PA := [
	"COMPLIANCE DRONE: Please remain stationary for your fine.",
	"COMPLIANCE DRONE: Resistance will be added to your balance.",
	"COMPLIANCE DRONE: This hug is mandatory.",
	"COMPLIANCE DRONE: Approaching courier for friendly detonation.",
	"COMPLIANCE DRONE: Thank you for your compliance in advance.",
	"COMPLIANCE DRONE: Smile! You are being exploded.",
]

# --- delivery tunnel (Bax on the wrist comm) ------------------------------------------------
const CORRIDOR_START := [
	"On foot now, mate. I'm on your wrist. Run right, grab chips, don't touch anything that hums.",
	"Delivery wing! Chips are credits, data caches are secrets, drones are rude. Go!",
	"Right, legs time. You've got legs, yeah? Brilliant. Use 'em. Jump with the big button.",
	"Tunnel run! Hold JUMP for height, tap it for a hop. Sprint once you've got going.",
	"Last leg, courier. Literally. Six rooms to the delivery desk. Make it stylish.",
	"Welcome to the Nova Soma delivery wing. Please enjoy the lasers responsibly.",
]
const CORRIDOR_ROOM := [
	"Next room! Same corporation, new ways to trip.",
	"Ooh, this one's got character. Mostly hazards.",
	"Keep the chain going, mate. Chips in a row stack the bonus.",
	"Eyes peeled for cracked walls. Nova Soma hides things. It's their whole brand.",
	"Through the door! Mind the floor. And the ceiling. And the drones.",
	"Another room, another chance to look cool. No pressure.",
	"Lovely interior design. Very 'evil, but on a budget'.",
	"Room's clear of guards. It is NOT clear of lasers. Note the difference.",
]
const CORRIDOR_CHECKPOINT := [
	"Checkpoint! If you fall in a hole, you'll pop back here. Probably.",
	"Flag's green! Progress saved. In my heart, and the building's computer.",
	"Checkpoint reached. Good, because I wasn't looking forward to doing that bit again.",
	"Lit the checkpoint! Proper safety-conscious, you are.",
	"Respawn point locked in. Nova Soma charges for respawns. Don't tell 'em.",
	"Checkpoint! Take a breath. Not too long. Clock's running.",
]
const CORRIDOR_HARDHAT := [
	"Union Hardhat! Takes one hit for you. Very union. Very solidarity.",
	"A HARDHAT! Your head is now officially Union-protected.",
	"Hardhat on! One free whack. Don't waste it on something stupid.",
	"Ooh, hard hat. Very fetching. Very load-bearing.",
	"Safety first, mate! Well. Safety second. Chips first.",
	"Hardhat acquired. Gary would be proud. Don't tell Gary.",
]
const CORRIDOR_HARDHAT_SAVE := [
	"BONK! Hardhat took that one! Worth every credit we didn't pay.",
	"The hat's gone but your head's fine! Fair trade!",
	"Hardhat saved you! Pour one out for the hat.",
	"CLANG! Hat down, courier up! Keep going!",
	"That would've hurt. The hat said 'no'. RIP hat.",
	"Union protection, baby! Hat absorbed it!",
]
const CORRIDOR_MAGBOOTS := [
	"Mag-Boots! Chips come to YOU now. Like money should.",
	"Magnet boots on! You're a chip vacuum, mate!",
	"Ooh, Mag-Boots! Every chip in reach is ours. Wave at 'em.",
	"Magnetic! Chips can't resist you. Neither can I, honestly.",
	"Mag-Boots! Fifteen seconds of pure greed. Use it.",
	"Chip magnet engaged! Run near anything shiny!",
]
const CORRIDOR_STIMS := [
	"STIM SOLES! Faster! Higher! Slightly illegal!",
	"Stim Soles on! You're bouncing like a debt reminder!",
	"Ooh, spring in your step! Literally! Chemically!",
	"Stims! Run fast, jump high, worry later!",
	"Stim Soles active! Don't look at the ingredients.",
	"WHEEE! Speed boost! Mind the walls, they don't move!",
]
const CORRIDOR_SECRET := [
	"SECRET CACHE! Nova Soma hid that. Now it's ours.",
	"Data cache! Ooh, that's a fat bonus. Proper explorer, you are.",
	"Found a secret! I didn't even know that was there. Lying. I did. Proud of you.",
	"Hidden stash! Somebody in accounting's crying right now.",
	"Secret! THAT'S the stuff they don't put in the brochure!",
	"Cache cracked! Stars for style, mate!",
]
const CORRIDOR_CHAIN := [
	"CHAIN x5! Look at you, hoovering up chips like a pro!",
	"Max chain! The chips are basically queuing for you!",
	"FIVE TIMES MULTIPLIER! Don't stop now!",
	"Chain's maxed! Every chip's worth five now! GO GO GO!",
	"OI! That's a beautiful chain. I'm welling up. Droid-wise.",
	"x5! You're making money! Actual money! Briefly!",
]
const CORRIDOR_STOMP := [
	"STOMP! Drone flattened!",
	"Boots to the face! The drone's filing a complaint!",
	"Squashed it! Proper platforming, that!",
	"Bounced off a drone! Style points!",
	"That drone's been decommissioned. By your feet.",
	"Down it goes! Like a Nova Soma share price. Eventually.",
]
const CORRIDOR_HIT := [
	"Ow! Shake it off, mate!",
	"That stung. Keep moving!",
	"Hit! We've got helmets left. Use 'em wisely.",
	"Oof. I felt that through the wrist strap.",
	"You're fine! Mostly! Go!",
	"Careful! Every hit's a helmet off the tally.",
	"Ouch. Nova Soma's billing you for the bruise.",
	"Up you get! Delivery's still on!",
]
const CORRIDOR_FAIL := [
	"...that's the last helmet, mate. Security's here. Let's walk out with dignity.",
	"Out of hits. They're escorting us out. Half pay. Still pay.",
	"Security grabbed us. Not how I wanted this to end. We'll do better next time.",
	"That's it, courier. Out we go. Head high. Well. Head bruised.",
	"Escorted out. I've been escorted out of nicer places. Not many.",
	"Game over for this delivery. The debt is patient. So am I.",
]

const HINT := [
	"Psst, mate. Try somethin' about '%s'. Trust me.",
	"Whisper whisper: '%s'. Say it. Go on.",
	"You're floundering. Try the word '%s'. I've read the dossier, unlike some.",
	"Bax tip of the day: '%s'. Use it.",
	"Mate. MATE. '%s'. Type it before I do.",
	"Little birdie says they'd respond to '%s'.",
]

# --- terminal ------------------------------------------------------------------------------
const TERMINAL := {
	"open": ["Right, let me do the talkin'. Kidding. You type. I'll judge.",
		"Line's open, mate. Read the dossier, pick a path, don't insult anyone. Much."],
	"progress": ["Ooh, that landed. Keep pullin' that thread.", "They're warmin' up. Don't get clever now.",
		"That's working! Keep going, keep going!", "I saw their face twitch. That's a good twitch."],
	"reject": ["Nope. Read the dossier, mate, it's right there.", "That went down like a lead balloon.",
		"Oof. Patience is dropping. Try another angle.", "Not that. Anything but that."],
	"systems_fail": ["Careful! Three strikes and the alarm goes.", "They saw that comin' a mile off.",
		"Easy, hacker. One more like that and we're famous for the wrong reasons."],
	"shell": ["A shell! Have a nose around. ls, cd, cat. Mind the sudo.",
		"We're in! Look for anything with 'article' or 'secret' in the name."],
	"repl": ["Python, is it? Go on then, hacker. Try an import.",
		"A REPL! Real hackers type 'import os'. Allegedly."],
	"bribe_ask": ["Name a number. Not a big one. We're poor."],
	"broke": ["We can't afford that, mate. We can't afford anythin'."],
	"override_fail": ["That trick only works on robots, mate."],
	"outcome_exploit": ["EXPLOIT! Ha! Five grand and they thanked us for it!",
		"We HACKED 'em! I'm telling every dashboard I meet!"],
	"outcome_release": ["Released! Polite AND paid. Who are you?", "Talked our way out! Smooth, courier. Smooth."],
	"outcome_bribed": ["Paid off. Cheaper than a funeral. Slightly."],
	"outcome_deal": ["New plating! Smells like the previous owner's regrets."],
	"outcome_impound": ["Impounded! Lovely. Half our credits, gone. Brilliant."],
	"outcome_alarm": ["ALARM! Every barge in the sector's comin' for us now!"],
	"outcome_walkaway": ["...Well. That's one way to end a call."],
}

static var _recent := {}  # pool key -> Array of recently used indices


## Random line that avoids the last three picks from the same pool.
static func pick(bank: Array) -> String:
	if bank.is_empty():
		return ""
	var key: String = str(bank[0])
	var recent: Array = _recent.get(key, [])
	var avoid := mini(3, bank.size() - 1)
	var choices := []
	for i in bank.size():
		if not i in recent.slice(maxi(0, recent.size() - avoid)):
			choices.append(i)
	var idx: int = choices[randi() % choices.size()] if not choices.is_empty() else randi() % bank.size()
	recent.append(idx)
	if recent.size() > 6:
		recent.remove_at(0)
	_recent[key] = recent
	return bank[idx]


static func terminal(beat: String) -> String:
	var bank: Array = TERMINAL.get(beat, [])
	return pick(bank) if not bank.is_empty() else ""


static func sector_start(sector: int) -> String:
	if sector <= 1:
		return pick(FIRST_SECTOR)
	return pick(SECTOR_START) % sector
