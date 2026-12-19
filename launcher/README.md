# Deadlocked Recomp settings launcher

Controller-first settings menu for Ratchet: Deadlocked, modelled on the Lifeline Recomp launcher
(`lifeline-recomp/ourcode/steam-machine/launcher`): Python 3 + pygame-ce (SDL2 GameController), same
1280x800 layout, colours, fonts and controls. Contains only our code; never bundles game data.

## Install (Steam Machine, `~/deadlocked-test`)

Copy `launcher.sh` and `deadlocked_launcher.py` to `~/deadlocked-test/launcher/`, then replace
`~/deadlocked-test/deadlocked.sh` with `deadlocked.sh` from this folder (keep the old one as
`deadlocked.sh.prev-launcher`). The existing Steam shortcut keeps working unchanged.

- Started from Steam: the menu opens first. PLAY (A on PLAY, or START anywhere) starts the game with the
  saved settings; when the game exits you are back in the menu. B / Quit closes the menu.
- Started any other way (terminal, test/replay scripts): the game starts directly, as before, but still
  applies `config.ini`.
- `DEADLOCKED_DIRECT=1` skips the menu, `DEADLOCKED_LAUNCHER=1` forces it, `DEADLOCKED_LAUNCHER=0` never shows it.
- If pygame can't be found or installed, the game starts directly with the saved settings.

pygame-ce is taken from `~/deadlocked-test/launcher-venv`, else `~/lifeline-recomp/launcher-venv` (already on the
Steam Machine), else system python3; otherwise it is installed into `launcher-venv` on first run (needs network).

## Settings (`~/deadlocked-test/config.ini`)

Precedence: a variable already in the environment (e.g. Steam launch options) > config.ini > defaults.
A setting overridden by the environment is marked `*` in the menu.

| Menu item | config.ini | Effect |
|---|---|---|
| 16:9 widescreen | `[video] widescreen = 1/0` | `PS2_WIDESCREEN`; 0 = 4:3 (deadlocked.sh drops `--widescreen`). Default 1 |
| HUD fix (16:9) | `[video] hud_fix = 1/0` | 0 = `PS2_WS_HUD=0` (pass-1 stretched HUD). Default 1 |
| Internal resolution | `[video] resolution_scale = 1/2/3` | `PS2_SCALE` (clamped 1..3 by ps2run). Default 1 |
| Display | `[video] display = fullscreen/windowed` | windowed = `PS2_WINDOWED=1` (`--window`). Default fullscreen |
| VSync | `[video] vsync = default/fifo/off` | fifo = `PS2_VSYNC=fifo`, off = `PS2_VSYNC=0`. Default: mailbox when available |
| Controller layout | `[controls] pad = ds2/modern` | modern = `PS2_PAD=modern`. Default ds2 |
| Hold Select+Start to quit | `[controls] quit_combo = 1/0` | 0 = `PS2_QUIT_COMBO=0`. Default 1 |
| FPS log | `[debug] fps_log = 0/1` | 1 = `PS2_FPS_LOG=1`. Default 0 |

ps2run has no button-remapping, stick invert or deadzone option in this build, so the menu has none.

## Controls

D-pad / left stick: move. A: select / toggle. Left/Right: change. START: play. B: quit.
Keyboard: arrows, Enter/Space, P, Esc/Backspace. Mouse: click a row, click the value to change it, wheel.

## Headless helpers

```sh
launcher/launcher.sh --print-config
launcher/launcher.sh --set video.resolution_scale=2 --set controls.pad=modern
launcher/launcher.sh --dry-run        # env + ps2run command PLAY would run (DEADLOCKED_PRINT_ENV=1)
launcher/launcher.sh --reset
DEADLOCKED_PRINT_ENV=1 ./deadlocked.sh
```
