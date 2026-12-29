# Giantwake: notes for Claude
A free, installable PC game by TheFlash180. Read `docs/DESIGN.md`, then `docs/STATE.md`.

- **Everything must cost nothing**, and everything in it must be free to give away (`docs/ASSETS.md`).
- **The bar:** a finished, polished game that runs smoothly, with full controller support. Don't copy another game's names, shapes or art.
- **Every screen** works with a controller alone, and with keys and mouse. `tools/test.sh pad` holds that.
- **Saves:** `user://journey.json`. Never rename or reorder what is in it (`scripts/game.gd`).
- **Credit** the maker as TheFlash180, never by real name.
- **Check each change:** `tools/check.sh`, the tests in `docs/STATE.md` that touch it, and look at pictures (`tools/film.sh`). There is no graphics card or speaker on the build machine: speed, sound and feel can't be judged there. Say so.
- **Release:** raise `config/version` in `game/project.godot`, write `packaging/release-notes.md`, run the "Build" action with release = yes.
