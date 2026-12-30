# Playing together online: a plan, nothing built
Starts only when the gates in `QUALITY.md` are passed.

## What it is
**Two to four friends in one valley.** One opens their valley and gets a short code; the others type it in. Everybody is a Burr with their own paint and name. No strangers, no accounts, no lists of open games.

- **Ride together:** wake the giants as a group, in the host's journey.
- **Race:** any of the ten runs, or a climb, side by side with a shared start. Burrs pass through each other in a race, so nobody is pushed off.
- **Together only:** each giant gets one extra thing that needs two (one winds while one kicks; a rope from Burr to Burr). Extras, never needed to finish.
- The Round as a convoy, all on one giant at once: the picture that sells it.

**Not in it:** fighting, open lobbies, voice or typed chat (friends have their own; it would need moderators), more than four. Talking is by gestures and a mark on the world.

**Whose progress?** The host's valley changes. A guest takes home sparks, medals and paints, and may keep a giant the group woke if it was the next one in their own journey.
Pausing does not stop the world while others are in it. A fall costs seconds, as always. If the host leaves, the others are told, keep what they won, and go back to their own valley.

## How it works
- **The host's game decides** about giants, clamps, runs and weather. **Each player's own game decides where their Burr is,** so driving feels exactly as it does alone, whatever the connection. It trusts friends; it would not do for ranked strangers.
- **Moving giants are the hard part, and the game is already built for it.** Burr's speed and place are kept against the piece it stands on (`Player.ride`). The same goes over the wire: "on Marrow's left thigh, here, this fast". A friend stays glued to the road even if both computers show the leg a hair apart.
- A giant's walk follows from how far along its path it is, so the host sends a few numbers a second for each giant, not every leg. **To prove first:** that two computers get the same legs from the same numbers; footfalls depend on what happened before, so they may have to be sent too.
- About 20 small messages a second from each player, drawn 0.1 s late so they glide.
- Both must have the same version. The game's own updater sees to that.

## What carries it, for nothing
| Way | Cost | For | Against |
|---|---|---|---|
| **Straight between the players (WebRTC), with a small Cloudflare Worker to swap codes and to pass messages on when two routers will not talk** | Free plan: it stops at its limit instead of sending a bill | No accounts; the kind of server the owner already runs for Sumo Snails; Godot has a ready add-on (MIT) | We build the code screen and the fallback. The fallback has a daily limit |
| Epic Online Services | Free | Connects nearly everyone; lobbies ready made | Needs an Epic developer account and their terms; a large third-party library; its Godot add-on is unproven for us |
| Steam | 100 dollars once for each game | The easiest for players: invite a friend | Not free. The best choice if the game ever goes on Steam |
| Own server | Monthly | Full control | Not free |

**Choice: the first.** The limit only counts for groups that need the fallback: 4 players x 20 messages a second = 80 a second. Twenty incoming messages count as one request, and 100,000 requests a day are free, so **about 7 hours of four-player fallback play a day**, twice that at 10 messages. Players who connect straight use almost none. The free allowance is shared with everything else on that Cloudflare account, so Sumo Snails and this game can run each other dry: use a separate free account, or cap this one.
Cloudflare also sells a relay (TURN) with 1,000 GB a month free and a price after it. Left out, because it could send a bill.

**Private and safe:** straight connections show players each other's internet address, so the screen says "only play with people you know" and offers "always go through the server". Codes last for one session, are long enough not to be guessed, and tries are limited. Everything that arrives is checked for size and sense. Names are short, filtered and shown only to the group.

## The steps, each playable
| | Step | Done when |
|---|---|---|
| 0 | **Proof, two computers in one house:** two Burrs on a walking Marrow | Neither slides or shakes on the leg, with 150 ms delay and 5% loss added |
| 1 | Codes and connection over the internet, with the fallback | Two homes on different providers connect in under 10 seconds; the forced fallback works too |
| 2 | The valley shared: giants, clamps, weather, joining halfway, leaving, coming back after a break | Robots play the whole journey as a pair, and a guest who drops comes back in the same place |
| 3 | Races, gestures, marks, names over heads | Four friends race all ten runs |
| 4 | The things that need two; the convoy | Testers choose to do them again |
| 5 | Polish and speed with four Burrs | The speed gates of `QUALITY.md` still hold with four |

Step 0 decides everything: if it fails, we rethink before spending more. Robots can test two to four copies of the game on the build machine with delay and loss added. How it *feels* needs real people on real connections.

## The biggest dangers
1. **Giants out of step** on two computers. Step 0 is there for it.
2. **The game was written for one Burr.** `Game.player` is used all over; camera, sound, hints, mites and clamps must each learn "mine", "any" or "nearest". The largest piece of plain work.
3. **Saves.** A guest's journey must never be harmed: guests write only through one door, with a copy first.
4. **Alone must stay as good.** All of today's tests must pass with and without company.

## For the owner to decide, when we get there
1. Four players at most, friends only by code: right?
2. May a guest keep a giant the group woke?
3. Extras that need two: worth it in the first version, or races first?
