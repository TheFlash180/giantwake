# Giantwake

![Marrow and Wether walking round the lake](docs/pictures/giants.jpg)

You are Burr, a small courier machine that runs on two legs and folds into a wheel. Five giants used to walk this valley and carry its weather. Somebody asked them to be quiet. Drive up them, wake them, and bring the weather back.

- For Windows 10 or 11 (64-bit). Free. There is a Linux copy too.
- Full controller support (Xbox, PlayStation, Switch and most others), or keyboard and mouse. Every button can be changed.
- One player, no account, nothing collected. It plays offline. When it starts it asks its download page if there is a newer version, and can update itself; Options, Play, *New versions* turns that off.

**To play:** [download Giantwake for Windows](https://github.com/TheFlash180/giantwake/releases/latest/download/Giantwake-Setup.exe) and run it. It needs no administrator. **[How to install it, step by step](docs/INSTALL.md)**, with the Windows warning explained, controls, updates, removing it, and Linux.

**A computer that should do:** 4 processor cores, 8 GB of memory, 1 GB of disk, a graphics card with 2 GB (GTX 1050 or better) that speaks Vulkan or DirectX 12. The game picks its own picture quality and lowers it by itself if things get slow.

## For makers
Godot 4.8. `tools/setup.sh` sets up a Linux machine, `tools/build.sh` makes the installer, and the "Build" action on GitHub does the same and then installs and plays the game on a real Windows machine.

`docs/DESIGN.md` what the game is, `docs/STATE.md` where the work stands, `docs/GIANTS.md` how giants are built, `docs/AUDIO.md` sound, `docs/ASSETS.md` where everything came from.
