# Playing Deadlocked (window build)

The playable build is the normal `ps2run` with a window: `--window`, or `--fullscreen`, which the launcher uses. It needs your own disc image.
Nothing from the game ships in this repo.

## Steam Machine (Game Mode)

1. Files in `~/deadlocked-test`: `ps2run` (window-capable, 0001–0035 or later), `lib/`, `core.elf`, your `disc.iso`, and `deadlocked.sh` from `scripts/steam-machine/`.
2. Desktop Mode → Steam → *Add a Game → Add a Non-Steam Game* → *Browse* → `~/deadlocked-test/deadlocked.sh`.
   Optionally rename it to "Ratchet: Deadlocked" and set launch options, e.g. `PS2_PAD=modern %command%`.
3. Back in Game Mode, start it from the library. It runs fullscreen under gamescope with vsync (FIFO) at 60.
   Close it with Steam → *Exit game*. Saves go to `~/deadlocked-test/saves/memcard0.ps2`, logs to `~/deadlocked-test/logs/`.

Options (environment variables, also as Steam launch options before `%command%`):

| Variable | Effect |
|---|---|
| `PS2_PAD=modern` | Modern trigger layout (below); not set = DualShock 2 layout |
| `PS2_VSYNC=0` | Turns vsync off (lowest latency, may tear) |
| `PS2_WINDOWED=1` | Window instead of fullscreen (desktop) |
| `PS2_WIDESCREEN=0` | 4:3 (the original picture, no widescreen). Not set = 16:9 (default since 0090): the 3D view is widened (Hor+, same vertical view, objects at the new edges are drawn). In single-player levels the HUD and the in-level pause menu keep their 4:3 proportions, centred (not stretched). Title, main menu, save/load and multiplayer are shown 4:3 with black side bars |
| `PS2_WS_HUD=0` | In 16:9 mode: debug switch back to pass 1 (HUD and menus stretched to 16:9, 3D widened everywhere) |
| `PS2_FPS_LOG=1` | Writes fps, CPU and GPU use to the log every 5 s |
| `PS2_QUIT_COMBO=0` | Turns the hold-to-quit pad combo off (below) |
| `PS2_VU0_COMPILED=0` | Turns compiled VU0 off (debugging only; about 18.8 ms/frame instead of 13.8 on the Steam Machine) |

## Quit with the pad

Hold **Select + Start** (Back + Start / View + Menu) on a game controller for **2 seconds** to quit: the game finishes a memory card write that is in flight, fsyncs the card, closes the input recording and exits with code 0, so `deadlocked.sh` ends and the desktop comes back.
It only counts when every other button and both triggers are released and the two buttons stay down the whole time; a short press of Start or Select, or a combo that includes any other button, does nothing. The keyboard never triggers it (close the window instead). While you hold, the game sees Select and Start as usual (it may open the pause menu). If the emulation has not stopped 10 s after the request, the host exits anyway (code 3). `PS2_QUIT_COMBO=0` turns it off.

## Controls

Deadlocked's own default control mode is **Lock-Strafe**: Ratchet always strafes, the left stick moves, and the right stick aims the reticle and turns the camera.
That is already twin-stick. The game's Options → Controls also offers First-Person, and Third-Person (classic R&C, where L2/R2 hold strafes).
Keep Lock-Strafe for the modern layout.

Default layout (DualShock 2 positions; SDL game controller, so Xbox, PlayStation and Steam controllers all work):

| Controller | PS2 | In game (Lock-Strafe) |
|---|---|---|
| Left stick / Right stick | L / R analog | Move / aim + camera |
| A (south) | Cross | Jump (double jump) |
| B (east) | Circle | Fire |
| X (west) | Square | Wrench |
| Y (north) | Triangle | Quick select (hold) |
| LB / RB | L1 / R1 | Jump / Fire (hold R1 near a target: Swingshot) |
| LT / RT | L2 / R2 | L2: hold = look/zoom, tap + Square = wrench throw, double tap = Charge Boots; R2 = quick switch / quick select |
| L3 / R3 | L3 / R3 | R3 = map |
| View/Back, Menu/Start | Select, Start | Map, pause |
| D-pad | D-pad | Menus |

`PS2_PAD=modern` changes only the shoulders and triggers:

| Controller | PS2 | In game |
|---|---|---|
| RT | R1 | **Fire** |
| LT (analog) | L2 | **Aim**: hold = look/zoom; double tap = Charge Boots |
| RB | R2 | Weapon quick switch / quick select |
| LB | L1 | Jump |

Keyboard (window focused): arrows = D-pad, Z/X/A/S = Cross/Circle/Square/Triangle, Q/W = L1/R1, 1/2 = L2/R2, Enter = Start,
Backspace = Select, I/J/K/L = left stick, F11 = fullscreen.

### Steam Input template suggestion

Use the "Gamepad" template with no remaps, and either leave the game's DualShock layout or set `PS2_PAD=modern` in the launch options. Optional extras:
- Gyro "As Joystick" (output: right stick) while LT is held, for fine aiming during look/zoom.
- Right trackpad as "Joystick Move" (right stick) for camera, if you prefer the pad.
- A back button to Select (map). R3 also opens the map.
Don't remap in two places: if Steam Input moves triggers around, leave `PS2_PAD` unset.

## Texture packs

Patch 0036 adds hash-keyed texture dumping and same-size replacement. Both are off unless one of these is set or the folder exists:

| Setting | Effect |
|---|---|
| `PS2_TEX_DUMP=DIR` | Writes every texture the first time it is drawn, as `DIR/<key>-<psm>-<w>x<h>.png` (RGBA, PS2 alpha 0x80 saved as 255). |
| `PS2_TEX_DIR=DIR` | Replacement folder, searched recursively. The default is `$HOME/deadlocked-test/textures`; Windows has no default, so set it there. |

To make a pack:
1. Run once with `PS2_TEX_DUMP=~/deadlocked-test/dump` and play through the scenes you care about.
2. Copy the PNGs you want to change into `~/deadlocked-test/textures/`, keeping the file name. Only the first 16 hex digits (the key) are matched.
3. Edit them at the **same size**. 8-bit RGBA, RGB or grey PNGs work; alpha 255 means opaque. `[tex] loaded …` in the log confirms each one.

How the key works:
- A texture's key is a hash of the host uploads that last filled its VRAM pages, its format and size, and its palette's key.
- Textures drawn from render targets (pages the GS drew into) are never replaced.
- The game re-uploads the same art into different VRAM pages in different places. Then one picture has several keys (for example, the title-screen font and the in-level HUD font are separate files). Dump each scene you want to change.

Not compatible with PCSX2 packs:
- PCSX2 names files `<TEX0 hash>[-<CLUT hash>]-<TEX0 bits>.png`, with XXH3 hashes over GS memory blocks read in its own unswizzle order.
- Reproducing those hashes would need its exact hash and memory-read code, which this project won't vendor. PCSX2 dumps can't be dropped in as they are.
- The pixels are the same, so an artist can convert one by matching the image to a file from this dump.

Higher-resolution replacements aren't supported yet (see docs/STATUS.md). No textures or dumps will ever be in this repo.
