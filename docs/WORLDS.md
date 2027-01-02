# Beyond the valley: the second world, space, hearts, and friends
The owner's wish of 2 January 2027, worked out. **A plan; built so far: step 1, the hearts.** What the owner asked for is marked (owner); the rest is a proposal and can change.

## The whole story in five lines
1. Burr wakes five giants in the valley. (built)
2. The last road, over all five, now ends in **a portal**. (owner)
3. It leads to **the Works**: the silent place where the giants were made. A world of puzzles and platforms, with no giants to wake. (owner: puzzles, platforms, objects to use)
4. In its middle stands a rocket the makers never finished. Burr finishes it. (owner: a rocket)
5. It flies to **the Moon**, where the makers went. (owner: space, a planet or the Moon)

## The portal
- The ride ends as now, with the calls of the giants and the closing words. Then, instead of back to the title, the last ring of the road stays open and Burr rolls through.
- Who has already finished the game does not have to ride again: the ring stands at the lake, and the map shows it.
- It works both ways. The map gets a page for each world, and nobody is ever shut out of the valley.
- While it loads, Burr rolls through a tunnel of coloured road that can be steered. No loading picture.

## The second world: the Works
**The one idea: Burr is the missing cog.** In the valley the wheel is for riding. Here the machines have empty hubs in the shape of a wheel. Burr rolls in, locks, and the right trigger turns the machine: a bridge swings, a room tips over, water rises, a crane lifts. How far the trigger goes is how fast it turns, both ways. Nothing new to learn, and no other game's trick.

**What it looks like:** halls cut in white cliffs, open to the sky, warm copper, green water, hanging gardens that have grown over the machines. Bright and lush, so it is not a second valley and not a grey factory.

**What there is to do things with.** Each thing does the same everywhere:
| Thing | What Burr does with it |
|---|---|
| Hub | rolls in and turns it |
| Crate, ball, barrel | pushes, kicks, or pulls it with the tether; it weighs down plates, floats, bridges gaps |
| Battery | carries it on the tether to a socket; it runs down in water |
| Magnet road with a switch | a kick turns it from pulling to pushing |
| Mirror | turned by a hub, sends sunlight to a seed that opens, or ice that melts |
| Water | raised and lowered by sluices; the wheel runs over it, legs sink |

**How it is laid out:** the rocket hall in the middle, always in sight, and four wings round it in any order. Every wing teaches one thing alone, then with a danger, then mixed with what Burr already knows, and ends in one large machine that is the whole wing at once.
| Wing | About | Ends with | Rocket part |
|---|---|---|---|
| The Sluices | water level, floating things | a hall that fills to its roof with Burr on a raft | tank |
| The Winding Rooms | hubs, rooms that turn over | a house-sized clockwork run from inside, while it turns | engine |
| The Glass Garden | mirrors, light, plants that grow into paths | one beam led through the whole garden | nose and window |
| The Magnet Hall | pulling and pushing roads, thrown crates | a climb on roads that change under the wheel | fins |

Then **the launch**: all four wings power the tower at once, a last climb up the rocket as it wakes, and in through the hatch.

**Who is in the way:** mites, and two new ones. A *latcher* clings to a hub and must be kicked off before it turns. A *roller* chases along floors and can be tricked into a plate or the water, so an enemy can be part of an answer. One guardian for each wing, beaten with the wing's own idea and not by hitting it often.

**Rules for a good puzzle**
- Everything needed can be seen from where the puzzle begins.
- It can't be broken: every room has a bell that puts its things back. Nothing is ever lost.
- Every answer works alone, and by more than one way if the physics allows. We don't forbid a clever one.
- Stuck for two minutes: Burr looks at the thing that matters. Four: the hint says it. Skipping is allowed.
- Something to ride between two puzzles. It must still feel like Giantwake.

**Size:** four wings of six to eight rooms, about three hours for a first visit. Better two excellent wings than four fair ones.

## The third world: the Moon
- **The one idea: round ground and little weight.** Small moons to drive right round, jumps that last, magnet roads to hold on to, and a push of air to steer in the black.
- **The mission:** the makers' beacon is dark. Three small moons each hold a piece of it; lit again, it calls them home. The five giants answer from the valley, and the sky over it changes for good.
- It uses both worlds: roads and speed from the first, hubs and things from the second.
- Shortest of the three, and the end of the story. Drawn up in full only when the Works can be played.

## Hearts
- **Three hearts.** A mite or another enemy takes one (owner). Then Burr blinks and can't be hurt for a second and a half.
- The three lights on Burr's back *are* the hearts, so it can be read without looking away. The hearts also stand on the screen, but only while one is missing or just lost.
- **A fall costs no heart.** In the valley a fall is punishment enough, and "never lose progress" stays the first rule.
- At none: back to the last lamp with all three, and nothing else lost. Lamps and waystones fill them up, and every beaten enemy gives one back.
- Two more can be found, one in each new world. Never needed.
- In the options: hearts on, or off (knocked about as now). Runs against the clock in the valley stay comparable: a hit there costs time, not hearts.
- In the valley it comes as an update for everybody, with old journeys untouched.

## The main story with friends
The owner wants the **whole story** to be playable together. `ONLINE.md` already plans that for the valley, and still holds: nothing is built before the gates in `QUALITY.md`. What changes is that from today **everything new is made ready for it**, because that is cheap now and dear later:
- New code never asks for "the player"; it asks who is near, or who did it. Hearts, hubs, plates and enemies each know which Burr.
- The state of a room is one small list in one place (which hub stands how, which door is open, where each crate is). That list is what would be sent, saved, and put back by the bell.
- Every room can be solved alone. With two it may be quicker or funnier. Hubs for two are extras.
- At no hearts with friends, a friend can wake Burr up where it lies.
- The Works is *easier* to share than the valley: its rooms stand still.

## The order of work
| | Step | Done when |
|---|---|---|
| 1 | **Hearts**, in the valley (built, for 1.10: `scripts/hearts.gd`) | A robot and a person lose and win them back; off means exactly today's game; all tests pass |
| 2 | **Room for more worlds** (begun: height, water, falling out, light, leaving and remembering are done; map and music wait for step 4): what the game asks of the valley (ground height, water, start, light, map, music) becomes something any world can answer | The valley plays as before; an empty second world can be entered and left, saved and loaded |
| 3 | **Three rooms in plain grey** (built, a robot solves them; waiting for people to say whether they are fun): a hub, a crate with water, both together | They are fun without any looks. **If not, the idea changes here, before any art is made** | 
| 4 | **The Sluices**, finished, with the portal and the rocket hall | One whole wing at the quality of the valley; released for people to play |
| 5 | The other three wings, one release each | The same bar, each with something the others don't have |
| 6 | The launch, then the Moon the same way: grey first, then finished | The story has its end |
| 7 | Together online | The gates in `QUALITY.md`, then `ONLINE.md` |

**What the owner said of the first three rooms (2 January 2027):** "Not too bad, did not get stuck", "almost too easy", "a bit bored", and liked that it got harder. The last one was cheated: off the plate and through the door before it was down. So:
- The idea stays. The teaching gets shorter: one easy room for each new thing, never two.
- A room is hard because of **one thought to have**, not because of more things to do. Walking back and forth is not difficulty.
- No timing where a thought was meant: doors on plates drop at once. Where speed *is* the answer (the falling gate), it says so.
- Help for whoever is stuck is built: after two minutes in a room Burr looks at what matters, which shines; after four one line says it, and it stays in the pause menu (`_help` in `works.gd`, off with the hints).
- The rooms remember how they stand (`state`, `restore` in `works.gd`, kept in `user://works.json`): one small list, the same that the bell, saving and later a friend's game need. Raise `ROOMS_V` whenever a room changes. It belongs to no journey yet; step 4 moves it into one.
- Two rooms of that kind were added (`_harder` in `works.gd`): one hub for two gates that are never both open, and a balance that Burr and two crates share. **Waiting for what the owner says of them.**
- None of the five had anything to ride, and riding is what this game does best. So a sixth was added (`_ride`): a ring of road in the open air that goes round and round until a kick in passing throws the points (`points.gd`), then a long climb to the top. Roads for this world are made with `Track.along` (`track.gd`) from a line and a lean; a road that arrives on a floor runs on over it for a few metres.

Step 3 decides the most. The loose ends of `QUALITY.md` go on beside all this: speed on ordinary computers and what players report come first when they come in.

## The dangers
1. **Puzzles that only their maker understands.** Robots can prove a room can be solved, not that it is fun or clear. Each wing needs people.
2. **The game was written for one world.** Much of it asks the valley directly. Step 2 is plain work, and everything after it leans on it.
3. **Size.** Three worlds in one download: the second loads only when it is entered, and the download should stay under twice today's.
4. **Loose things are restless.** Crates that shake or jam ruin a puzzle: few shapes, generous sizes, and they sleep when left alone.
5. **Too close to others.** Games like Zelda are the measure for how well a puzzle teaches, never a source of shapes, names, sounds or rooms. Hearts in our own form: the lights on Burr's back.
