# Where everything came from
Everything in the game may be given away and sold freely. Nothing was paid for.

| What | From | Licence |
|---|---|---|
| Boulders, cliffs, mossy stones, fallen trunk, fern, shrub, fir branches, ground and metal textures (names in `tools/fetch_assets.py`) | Poly Haven, polyhaven.com | CC0 |
| Instruments in the music | FluidR3 GM soundfont, Frank Wen | MIT |
| Recordings in the sounds of Burr, knocks and machinery (listed below) | 25 people on Freesound, by way of FSD50K | CC0 |
| Marcellus (titles) | Astigmatic, through Google Fonts | SIL Open Font License |
| Barlow Condensed (all other text) | Jeremy Tribby, through Google Fonts | SIL Open Font License |
| Engine | Godot 4.8 | MIT |

Made for this game: the valley (`tools/gen_world.py`), Burr, the five giants and all props (`tools/make_*.py`), every other sound (`tools/make_sounds.py`), all music (`tools/make_music.py`), all words, the icon.

The licences that must go with the game are written into `LICENCES.txt` beside it by `tools/licences.gd`. The credits in the game name the same sources.

## The recordings
84 short recordings by 25 people, all put on Freesound under Creative Commons Zero 1.0, which asks nothing, not even a name; they are named anyway. They came through FSD50K (Fonseca, Favory, Pons, Font and Serra, Music Technology Group, Universitat Pompeu Fabra, https://zenodo.org/records/4060432), which lists the licence of every clip. The collection as a whole is CC BY 4.0, so it is credited too. `tools/fetch_sounds.py` takes only clips marked CC0 there and stops at any other. The pieces used are kept in `tools/recordings/`, with `sources.csv`; `tools/real_sounds.py` builds the game's sounds out of them.

| Recording | By | Used in |
|---|---|---|
| [22.wav](https://freesound.org/s/13874/) | adcbicycle | on_metal |
| [27.wav](https://freesound.org/s/14222/) | adcbicycle | mag_on |
| [Footsteps Metallic Muffled Louder.wav](https://freesound.org/s/50724/) | RutgerMuller | step_metal, on_metal, roll_metal, roll_mag |
| [Truck Brakes](https://freesound.org/s/131171/) | bretbernhoft | brake |
| [Thud_metallic_2.wav](https://freesound.org/s/164219/) | Adam_N | most of Burr’s knocks |
| [Thud_metallic_1.wav](https://freesound.org/s/164220/) | Adam_N | most of Burr’s knocks |
| [Clang metallic 2.wav](https://freesound.org/s/164561/) | Adam_N | most of Burr’s knocks |
| [Clang metallic 1.wav](https://freesound.org/s/164562/) | Adam_N | most of Burr’s knocks |
| [Thump 4.wav](https://freesound.org/s/164582/) | Adam_N | most of Burr’s knocks |
| [Thump 3.wav](https://freesound.org/s/164583/) | Adam_N | most of Burr’s knocks |
| [Thump 2.wav](https://freesound.org/s/164584/) | Adam_N | most of Burr’s knocks |
| [Thump 1.wav](https://freesound.org/s/164585/) | Adam_N | most of Burr’s knocks |
| [Water splash 4.wav](https://freesound.org/s/164591/) | Adam_N | splash |
| [Water splash 3.wav](https://freesound.org/s/164592/) | Adam_N | splash |
| [Water splash 2.wav](https://freesound.org/s/164593/) | Adam_N | splash |
| [Water splash 1.wav](https://freesound.org/s/164594/) | Adam_N | splash |
| [Water splash 5.wav](https://freesound.org/s/164596/) | Adam_N | splash |
| [MrM_Gas_Steam_Escape.wav](https://freesound.org/s/182359/) | mrmccormack | thrust, glide, steam |
| [AMBIANCE_NYC_Subway train, in transit, screeching.aif](https://freesound.org/s/187304/) | carroll27 | roll_dirt, roll_metal, roll_mag, engine |
| [NYC_Subway train, screeching to a halt.aif](https://freesound.org/s/187313/) | carroll27 | brake |
| [bike_brake2.wav](https://freesound.org/s/267904/) | ChemiCatz | brake |
| [Running in place Dirt Tennis Shoes.wav](https://freesound.org/s/319224/) | worthahep88 | step_dirt, roll_dirt |
| [Metallic_Chain_Dropping_Onto_Wood.wav](https://freesound.org/s/340534/) | mickyman5000 | tether_hit, mite_die |
| [Steel_Disk_Scrape_3.wav](https://freesound.org/s/340606/) | mickyman5000 | brake |
| [Steel_Disk_Scraping_Concrete_2.wav](https://freesound.org/s/340608/) | mickyman5000 | brake |
| [Body fall_04.wav](https://freesound.org/s/346692/) | Adam_N | most of Burr’s knocks |
| [Body fall_03.wav](https://freesound.org/s/346693/) | Adam_N | most of Burr’s knocks |
| [Body fall_02.wav](https://freesound.org/s/346694/) | Adam_N | most of Burr’s knocks |
| [Body fall_01.wav](https://freesound.org/s/346695/) | Adam_N | most of Burr’s knocks |
| [Footsteps_6_Dirt_shoe.wav](https://freesound.org/s/353799/) | monte32 | on_dirt |
| [Skateboard 1.wav](https://freesound.org/s/353955/) | Moo_Wonders | roll_metal, roll_mag |
| [Anvil - Lokomo A 100 kg - Hammer on back 1 time and bright](https://freesound.org/s/386105/) | ldezem | clang |
| [Anvil - Lokomo 125 kg - Hammer on 3mm steel 1 time](https://freesound.org/s/386111/) | ldezem | tether_hit |
| [Anvil - Lokomo 125 kg - Hammer on 3mm steel 1 time short v2](https://freesound.org/s/386114/) | ldezem | tether_hit |
| [Anvil - Lokomo A 100 kg - Forging hot steel 1 time short](https://freesound.org/s/386117/) | ldezem | ratchet, clang, clamp_break |
| [Anvil - Lokomo A 100 kg - Forging very hot steel 1 time](https://freesound.org/s/386119/) | ldezem | ratchet, clang, clamp_break |
| [Anvil - Lokomo A 100 kg - Forging extremely hot steel 1 time](https://freesound.org/s/386122/) | ldezem | ratchet, clang, clamp_break |
| [Gas furnace - Relaxed ignition](https://freesound.org/s/386162/) | ldezem | thrust |
| [Gas furnace - Ignition tight](https://freesound.org/s/386163/) | ldezem | thrust |
| [Gas furnace - Ignition sad](https://freesound.org/s/386165/) | ldezem | thrust |
| [Chain pulley 750kg - Pulled up 1 short](https://freesound.org/s/386172/) | ldezem | fold, clamp_break, tether_out, tether_reel |
| [Chain pulley 750kg - Pulled down 1 short](https://freesound.org/s/386173/) | ldezem | clamp_break, tether_out, tether_off, tether_reel |
| [Hose - Coupler remove](https://freesound.org/s/386182/) | ldezem | jump, hop, kick, tether_out |
| [Leg vise - Slide](https://freesound.org/s/386195/) | ldezem | clamp_break |
| [Leg vise - Clang](https://freesound.org/s/386196/) | ldezem | step_dirt, step_metal, step_wood, ready |
| [Ratchet - Vlc - Tighten 1](https://freesound.org/s/386203/) | ldezem | unfold, kick, ready, tether_hit |
| [Ratchet - Stahlwille - Tighten 1](https://freesound.org/s/386206/) | ldezem | ready |
| [Ratchet drill - Unbranded - Tighten](https://freesound.org/s/386208/) | ldezem | kick, ready, ratchet, tether_off, mite_die, tether_reel |
| [Ratchet drill - Unbranded - Tighten fast and short](https://freesound.org/s/386209/) | ldezem | fold, tether_out |
| [Steel - Chain drop](https://freesound.org/s/386213/) | ldezem | land_crash, clamp_break, mite_die |
| [Steel - Angle iron drop small](https://freesound.org/s/386214/) | ldezem | land_hard, land_crash, clang, mite_hit, mite_die, hurt |
| [Steel - Angle iron drop big](https://freesound.org/s/386215/) | ldezem | land_hard, land_crash, clang, clamp_break, hurt |
| [Steel - Combination drop short](https://freesound.org/s/386218/) | ldezem | land_hard, land_crash, clang, clamp_break, mite_die, hurt |
| [Pneumatic hammer - Atlas Copco r4n - Start 1](https://freesound.org/s/386306/) | ldezem | kick |
| [Pneumatic hammer - Deprag zn231 - Start 4](https://freesound.org/s/386307/) | ldezem | kick |
| [Pneumatic hammer - Deprag zn231 - Start 1a](https://freesound.org/s/386308/) | ldezem | kick |
| [Pneumatic hammer - Deprag zn231 - Start 1b](https://freesound.org/s/386309/) | ldezem | kick |
| [Power hammer - Billeter Klunz 50kg - Flat belt drive cycle loop short](https://freesound.org/s/386377/) | ldezem | engine |
| [Torch - Ignite flame on](https://freesound.org/s/386379/) | ldezem | thrust |
| [Torch - Gas flow](https://freesound.org/s/386384/) | ldezem | glide |
| [Torch - Ignite flame on soft](https://freesound.org/s/386385/) | ldezem | thrust |
| [Tool-case - Close](https://freesound.org/s/386402/) | ldezem | land, mag_off, mite_hit, mite_die |
| [Tool-case - Big Tool-case close](https://freesound.org/s/386404/) | ldezem | fold, on_metal, mag_on, mite_die, hurt |
| [Tool-case - Drawer open fast](https://freesound.org/s/386406/) | ldezem | unfold |
| [Fire -massive no cracking.wav](https://freesound.org/s/387924/) | Aegersum | glide, steam |
| [bmb1.wav](https://freesound.org/s/388552/) | suzenako | land_crash, engine |
| [bmb0.wav](https://freesound.org/s/388553/) | suzenako | land_crash, clamp_break, footfall, engine |
| [Train Air Brake 01.wav](https://freesound.org/s/388568/) | totalcult | jump, hop, kick, tether_out, mite_die, thrust, steam |
| [Turn crank_Old_Metal_Machine_Loop.wav](https://freesound.org/s/395042/) | AslakHostaker | tether_reel, engine |
| [footsteps - gravel 01.wav](https://freesound.org/s/398778/) | Anthousai | on_dirt, footfall, roll_dirt |
| [cemeterygate3.aif](https://freesound.org/s/399453/) | celadon_noise | clamp_break |
| [machine rattling.aif](https://freesound.org/s/400784/) | brunchik | most of Burr’s knocks |
| [metallic thumps.wav](https://freesound.org/s/400866/) | eardeer | land, land_hard, on_metal, kick, clang, footfall |
| [Deep Thumps.wav](https://freesound.org/s/400997/) | eardeer | land_hard, land_crash, clamp_break, hurt, footfall |
| [GettingCloserThumps.wav](https://freesound.org/s/401198/) | eardeer | land_hard, land_crash, clamp_break, hurt, footfall, engine |
| [SFX_Steps_Gravel_Run.wav](https://freesound.org/s/401346/) | GiocoSound | step_dirt, on_dirt, footfall, roll_dirt |
| [WoodType_1_Footstep_LeatherBoot.wav](https://freesound.org/s/405112/) | monte32 | step_wood |
| [6AM Pile Driver](https://freesound.org/s/412401/) | Locopomo | footfall |
| [Spring loaded release](https://freesound.org/s/418229/) | KieranKeegan | jump, unfold, land_soft, mag_off |
| [Footstep_Metal_1.wav](https://freesound.org/s/421134/) | GiocoSound | step_metal, roll_metal |
| [Jump_Metal_1.wav](https://freesound.org/s/421141/) | GiocoSound | step_metal, on_metal |
| [Footstep_Metal_Crouch_1.wav](https://freesound.org/s/421147/) | GiocoSound | step_metal, roll_metal |
| [footsteps on metal floor.wav](https://freesound.org/s/422687/) | niamhd00145229 | step_metal |
| [Spring Loaded Metal Door Creak Open Close 02](https://freesound.org/s/429130/) | leonelmail | kick, hurt |
