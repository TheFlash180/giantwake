class_name Story
## Every word of the story, in one place.

const TITLES := {"marrow": "who carries the rain", "thresher": "who shakes the seeds awake", "heron": "who keeps the wind", "wether": "who rings the sun up", "widow": "who brings the night"}
const GIFT := {
	"marrow": ["The tether", "Hold {tether} at a blue hook. It pulls you in, and you keep the speed."],
	"thresher": ["The heavy spring", "{kick} now hits harder and throws you further. A clamp needs fewer kicks."],
	"heron": ["The sail", "Hold {jump} in the air to glide."],
	"wether": ["The second spring", "Two kicks, one after the other: {kick} {kick}"],
	"widow": ["The last road", "All five are awake. They are coming to the lake. Go and meet them."],
}
## where a new gift can be tried, said once
const TRY := {
	"marrow": ["The old lamp posts", "Their hooks lead away over the lake"], "thresher": ["The old springboards", "A harder kick looses the pin. One is on the map"],
	"heron": ["Warm air", "The vents under Heron's cliffs lift a sail. They are on the map"], "wether": ["Two pins, two kicks", "The great springboard up the dry river throws to the snow"],
}
## what an option does, said at the foot of the page
const TIPS := {
	"hearts": "Burr has three, and a mite takes one. With none left it goes back to the last lamp. Off: it is only thrown about.",
	"updates": "Asks the download page if there is a newer version. Nothing about you is sent. By itself: it goes in when you close the game.",
	"quality": "Automatic measures this computer and keeps the game smooth.", "scale": "How finely the world is drawn. Lower is faster and softer. Words stay sharp.", "window": "Borderless makes it easy to change to another window. Exclusive can be a little faster.", "vsync": "Stops the picture tearing. Turn it off for the quickest answer to your hands.", "fps": "A limit keeps a laptop or handheld cool and quiet.", "fov": "How much you see to the sides. More can feel better close to the screen.", "bright": "Turn it up if the shaded sides of the giants are hard to make out.", "timer": "A small line in the corner.",
	"voices": "How loudly the giants call.", "steer": "How quickly the wheel turns to where you point. Lower is calmer, higher is sharper.", "road_speed": "How fast the wheel can go on the roads up the giants, with the trigger all the way in.", "keep": "How strongly the wheel finds the middle of those roads while you leave the stick alone. 0% leaves it all to you.", "assist": "How strongly the camera swings in behind a rolling wheel. 0% leaves it all to you.", "taps": "Hold the button, or press once to begin and once more to stop.", "roll_toggle": "Hold the button to stay a wheel, or press once to fold and once to stand.", "hints": "The words that teach a move, and the marks that show the way.",
	"lang": "The words of the game. The names of the giants are the same everywhere.", "text": "The size of every word in the game, hints and story too.", "tilt": "Level keeps the horizon flat on walls and ceilings. This helps against motion sickness.", "mark": "The colour of the marks that show the way.",
	"contrast": "Makes hints and story easier to read on a bright sky.", "shake": "Footsteps, landings and kicks.", "rush": "0% keeps the view still at any speed. This helps against motion sickness.", "flashes": "How bright the sky goes in a storm.", "rumble": "Controller only.",
}
## the same, for who would rather press than hold
const TAPS := {
	"pull": "{tether} hook a ring, then pull away until the pin comes out", "draught": "Warm air rises beside Heron. {jump} jump into it, and once more to open the sail", "bellrope": "{tether} take the bell rope: it pulls you up", "vent": "{jump} jump, and once more: the warm air lifts the sail",
}
const HINTS := {
	"hurt": "That cost a heart. A lamp fills them all, and a beaten mite gives one back",
	"gap": "The road is broken ahead. {jump} jump at the edge", "swing": "A wide gap ahead. {jump} jump, and hold {tether} to swing from the hook",
	"move": "{move} walk    {look} look", "jump": "{jump} jump, and once more in the air", "sprint": "{sprint} while walking: run faster", "roll": "Hold {roll} to fold into a wheel", "speed": "The further you press {roll}, the faster it rolls. {brake} brake", "speed_keys": "{brake} brake",
	"climb": "Hold {roll} and drive straight up the road on its leg. The wheel sticks.", "mag": "Keep {roll} held: on these roads the wheel holds to walls and ceilings too", "clamps": "Three rusted clamps keep it asleep. The marks show where.", "kick": "{kick} kick the clamp until its lamps go out", "pull": "Hold {tether} at a ring, then pull away until the pin comes out", "drive": "Hold {roll} and push into the roller. It winds the clamp open.", "toll": "The jaws open when the bell rings. {kick} kick it then.", "force": "{kick} kick it loose. It is slow without the right tool.",
	"mite": "Rust mites throw you off. {kick} kick them, or hit them at full speed.", "heart": "Go in through the open gate, to the heart",
	"lost": "The mark with the metres shows the way. {map} map of the whole valley",
	"recall": "A lamp remembers you. {recall} comes back to it after a fall.", "use": "{use} read", "spark": "A lost spark. Gather enough and Burr learns something new.", "hook": "{tether} swing to the blue hook", "map": "{map} map", "water": "A fast wheel runs over water",
	"tail": "A line hangs behind Marrow: {tether} hook after hook takes you up", "sled": "{kick} kick the pin: the spring throws you up onto Thresher", "draught": "Warm air rises beside Heron. {jump} jump into it, then hold to sail up", "bellrope": "{tether} take the bell rope and hold on: it pulls you up", "lift": "Step onto the lamps. They go up to Widow by themselves.",
	"vent": "{jump} jump, then hold it: the warm air lifts the sail", "pins": "Both pins, one straight after the other: {kick} {kick}",
}
## x, z, words
const STONES := [
	[-244, 806, "If you can read this, the wheels turned.\nGood. I was never sure of the wheels.", "Signed O.M., keeper"],
	[96, 640, "There were five of them, and they walked.\nThat is all the weather ever was."],
	[-400, 470, "Marrow carried the rain the way a mother carries a full bucket:\nslowly, and spilling on purpose."],
	[430, 150, "The towns asked for quiet. The footsteps cracked the plaster.\nSo we made clamps, and I held the lantern."],
	[150, -300, "First it was only for the harvest.\nThen it was only for the winter."],
	[-120, 110, "When the last one stopped, nobody heard it.\nThat is the trouble with getting what you ask for."],
	[-640, -60, "Thresher does not cut the grass.\nIt shakes the ground until the seeds remember."],
	[-930, 180, "The magnet roads were for us, the oilers.\nWe went up on one wheel, singing. I was the best of them."],
	[820, 330, "Heron never slept well. Even clamped, it walks.\nIt is looking for the wind it was keeping."],
	[1000, -240, "If you fall, fall well. I put springs in you for that.\nFalling was always my favourite part."],
	[300, 1130, "Every bell on Wether has a name. I knew them all once.\nThe small one by the left ear is Tom."],
	[-60, 1190, "I tried to climb Marrow myself, the year my legs stopped.\nI got as far as the ankle."],
	[40, -1120, "We called it Widow because it came last and stood alone.\nPeople forget that night is a kind of weather, and that you can run out of it."],
	[500, -1240, "I have one good lens, a clock spring and a temper.\nIt should be enough to make somebody."],
	[250, 560, "I made you from the two wheels of my chair.\nI did not need them any more. I needed someone to go.", "Odile Marsh, last keeper"],
]
const INTRO_BURR := "You were made to wake them."
const INTRO := ["Five giants used to walk this valley, and the weather walked with them.", "Then somebody asked them to be quiet."]
const ENDING := ["The plaster cracked in every house in the valley.", "Nobody minded.", "", "Odile Marsh, last keeper, 1st oiler, fastest wheel on the long road", "", "GIANTWAKE", "", "Made by TheFlash180, with Claude", "", "Trees, stones and textures: Poly Haven, given to everyone (CC0)", "Instruments in the music: FluidR3 by Frank Wen (MIT)", "Iron, stones and steps: recordings by ldezem, Adam_N and others\non Freesound (CC0), by way of FSD50K (CC BY 4.0)", "Letters: Marcellus and Barlow Condensed (SIL Open Font License)", "Engine: Godot (MIT)", "", "Thank you for waking them."]
const RUNS := [
	["Shore road", [[-40, 700], [60, 660], [210, 640], [360, 560], [440, 430], [480, 260]]],
	["Dry river", [[150, -895], [98, -820], [62, -740], [48, -650], [62, -560], [92, -460], [112, -370], [100, -290]]],
	["The long lake", [[-330, 560], [-480, 440], [-550, 240], [-560, 90], [-500, -70], [-420, -190], [-280, -290], [-120, -330]]],
	["Fir run", [[-700, -90], [-740, 60], [-760, 240], [-720, 390], [-690, 520], [-820, 610]]],
	["Seed drill", [[-1150, -280], [-1240, -140], [-1280, 20], [-1270, 200], [-1240, 380], [-1130, 550], [-980, 640]]],
	["Mesa rim", [[600, -280], [630, -120], [640, 40], [600, 190], [560, 330], [620, 470], [700, 560]]],
	["High wind", [[1010, -330], [1070, -160], [1080, 20], [1040, 210], [960, 380]]],
	["Bell round", [[-160, 900], [0, 850], [140, 820], [310, 840], [480, 900], [590, 1000], [640, 1130], [540, 1260], [400, 1330]]],
	["Moor cut", [[-150, 1130], [-60, 1220], [60, 1290], [230, 1320], [330, 1200], [300, 1050], [200, 930]]],
	["Snowline", [[-420, -1180], [-250, -1060], [-60, -980], [140, -1010], [330, -1080], [460, -1190], [520, -1330]]],
]
const PAINTS := [   # name, cream, orange, sparks needed or medal count
	["Keeper's cream", "d9d0b8", "d8752a", 0, 0], ["Lake", "6f9aa3", "e8dcc0", 5, 0], ["Moss", "6d7d4a", "e0b64a", 12, 0], ["Rust", "9a4a2a", "d9cfb8", 20, 0], ["Heather", "8a6a92", "e6d8c8", 30, 0], ["Night", "26304a", "8fc4e6", 44, 0], ["Ice", "cfdde2", "3f6f8c", 58, 0], ["Brass", "c79a3e", "3a3530", 0, 4], ["Racing red", "a32020", "f0e8d8", 0, 8], ["Gold", "e2b13c", "fff2c8", 80, 0],
	["Odile's shawl", "2f5d73", "f2c14e", 0, 0],     # waits at the keeper's chair
]
const CHAIR := ["The chair has no wheels. It has a good view.", "I asked for five giants.\nYou brought back everything. Sit with me a while."]
