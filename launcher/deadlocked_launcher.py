#!/usr/bin/env python3
"""Deadlocked Recomp settings launcher, modelled on the Lifeline Recomp launcher.

Controller-first (SDL GameController via pygame-ce): D-pad/left stick = move, A = select/toggle,
left/right = change, START = play, B = quit. Keyboard: arrows, Enter/Space, P, Esc/Backspace.
Works in SteamOS Game Mode as a non-Steam game (deadlocked.sh opens it when Steam starts it).

Settings live in config.ini next to deadlocked.sh (default ~/deadlocked-test/config.ini,
override DEADLOCKED_CONFIG). deadlocked.sh reads it on every launch; a variable already in the
environment (e.g. Steam launch options) wins over config.ini, as in Lifeline's run.sh.

Headless helpers (no window):
  deadlocked_launcher.py --print-config          show config.ini (and defaults in effect)
  deadlocked_launcher.py --set video.widescreen=0 [--set ...]   edit config.ini and exit
  deadlocked_launcher.py --dry-run               print the environment + command PLAY would run
  deadlocked_launcher.py --screenshot FILE       draw the menu once (offscreen) and save it
Contains only our code; never bundles game data.
"""
import argparse, configparser, os, shlex, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
# launcher/ sits inside the game folder on the Steam Machine (~/deadlocked-test/launcher).
GAME_DIR = os.environ.get("DEADLOCKED_DIR") or os.path.dirname(HERE)
CFG = os.environ.get("DEADLOCKED_CONFIG") or os.path.join(GAME_DIR, "config.ini")
GAME_SH = os.path.join(GAME_DIR, "deadlocked.sh")

# key (section:option), label, kind ('bool' | ('choice', [(value, shown), ...])), one-line help.
# Every option maps to a flag / env var that ps2run or deadlocked.sh really reads (see README.md).
ITEMS = [
    ("video:widescreen", "16:9 widescreen", "bool",
     "16:9 with a wider 3D view (default). Off = the original 4:3 picture (PS2_WIDESCREEN)"),
    ("video:hud_fix", "  HUD fix (16:9)", "bool",
     "In 16:9: HUD and in-level pause menu keep 4:3 proportions; menus shown 4:3 with side bars. Off = stretched (PS2_WS_HUD)"),
    ("video:resolution_scale", "Internal resolution", ("choice", [("1", "1x"), ("2", "2x"), ("3", "3x")]),
     "Render scale: 1x = native, 2x/3x = sharper (PS2_SCALE)"),
    ("video:display", "Display", ("choice", [("fullscreen", "Fullscreen"), ("windowed", "Windowed")]),
     "Fullscreen (--fullscreen, default) or a window (--window, PS2_WINDOWED=1)"),
    ("video:vsync", "VSync", ("choice", [("default", "Default"), ("fifo", "FIFO"), ("off", "Off")]),
     "Default = tear-free mailbox when available; FIFO = classic vsync; Off = lowest latency, may tear (PS2_VSYNC)"),
    ("controls:pad", "Controller layout", ("choice", [("ds2", "DualShock 2"), ("modern", "Modern")]),
     "DualShock 2 = original shoulders/triggers. Modern = RT fire, LT aim/zoom, RB quick switch, LB jump (PS2_PAD)"),
    ("controls:quit_combo", "Hold Select+Start to quit", "bool",
     "Hold Back+Start (View+Menu) for 2 s to quit cleanly (default on). Off = PS2_QUIT_COMBO=0"),
    ("debug:fps_log", "FPS log", "bool",
     "Write fps, CPU and GPU use to logs/play-*.log every 5 s (PS2_FPS_LOG=1)"),
]
ACTIONS = [("play", "PLAY"), ("reset", "Reset settings to defaults"), ("quit", "Quit")]

# Env var each setting controls (for the "set by environment" notice and --dry-run).
ENV_OF = {"video:widescreen": "PS2_WIDESCREEN", "video:hud_fix": "PS2_WS_HUD", "video:resolution_scale": "PS2_SCALE",
          "video:display": "PS2_WINDOWED", "video:vsync": "PS2_VSYNC", "controls:pad": "PS2_PAD",
          "controls:quit_combo": "PS2_QUIT_COMBO", "debug:fps_log": "PS2_FPS_LOG"}

DEFAULTS = {"video": {"widescreen": "1", "hud_fix": "1", "resolution_scale": "1", "display": "fullscreen", "vsync": "default"},
            "controls": {"pad": "ds2", "quit_combo": "1"},
            "debug": {"fps_log": "0"}}
HEADER = "# Deadlocked Recomp launcher settings; deadlocked.sh reads this on every launch.\n" \
         "# A variable already set in the environment (e.g. Steam launch options) wins over this file.\n"


def spec(key):
    return next(i for i in ITEMS if i[0] == key)


def get(c, key):
    sec, opt = key.split(":")
    v = c.get(sec, opt, fallback=DEFAULTS[sec][opt]).strip()
    s = spec(key)[2]
    if s == "bool":
        return v if v in ("0", "1") else DEFAULTS[sec][opt]
    vals = [x for x, _ in s[1]]
    return v if v in vals else DEFAULTS[sec][opt]


def load():
    c = configparser.ConfigParser(inline_comment_prefixes=("#", ";"))   # ' # note' after a value is a comment
    c.read_dict(DEFAULTS)
    try:
        c.read(CFG)
    except configparser.Error as ex:
        print("config.ini unreadable (%s); using defaults" % ex, file=sys.stderr)
    return c


def save(c):
    os.makedirs(os.path.dirname(CFG) or ".", exist_ok=True)
    tmp = CFG + ".tmp"
    with open(tmp, "w") as f:
        f.write(HEADER)
        c.write(f)
        f.flush(); os.fsync(f.fileno())
    os.replace(tmp, CFG)


def overridden(key):
    """The env var if it is already set in the environment (then it wins over config.ini), else None."""
    e = ENV_OF[key]
    return e if e in os.environ else None


def menu_items():
    return [("play", "PLAY", True)] + [(k, l, True) for k, l, _, _ in ITEMS] + \
           [("reset", "Reset settings to defaults", True), ("quit", "Quit", True)]


def value_of(c, key):
    if ":" not in key:
        return ""
    s = spec(key)[2]
    v = get(c, key)
    shown = ("ON" if v == "1" else "off") if s == "bool" else dict(s[1])[v]
    if overridden(key):
        shown += " *"
    return shown


def activate(c, key, delta=1):
    """Toggle/cycle a setting and save. Returns True if changed."""
    if ":" not in key:
        return False
    sec, opt = key.split(":")
    s = spec(key)[2]
    if s == "bool":
        c.set(sec, opt, "0" if get(c, key) == "1" else "1")
    else:
        vals = [x for x, _ in s[1]]
        c.set(sec, opt, vals[(vals.index(get(c, key)) + delta) % len(vals)])
    save(c)
    return True


def reset(c):
    for sec, kv in DEFAULTS.items():
        if not c.has_section(sec):
            c.add_section(sec)
        for k, v in kv.items():
            c.set(sec, k, v)
    save(c)


def effective_env(c):
    """What deadlocked.sh passes on, computed the same way (env wins, config fills the rest)."""
    e = dict(os.environ)
    def fill(name, val):
        e.setdefault(name, val)
    fill("PS2_WIDESCREEN", get(c, "video:widescreen"))
    if get(c, "video:hud_fix") == "0": fill("PS2_WS_HUD", "0")
    if get(c, "video:resolution_scale") != "1": fill("PS2_SCALE", get(c, "video:resolution_scale"))
    fill("PS2_WINDOWED", "1" if get(c, "video:display") == "windowed" else "0")
    if get(c, "video:vsync") == "fifo": fill("PS2_VSYNC", "fifo")
    elif get(c, "video:vsync") == "off": fill("PS2_VSYNC", "0")
    if get(c, "controls:pad") == "modern": fill("PS2_PAD", "modern")
    if get(c, "controls:quit_combo") == "0": fill("PS2_QUIT_COMBO", "0")
    if get(c, "debug:fps_log") == "1": fill("PS2_FPS_LOG", "1")
    return e


def dry_run(c, extra):
    env = dict(os.environ, DEADLOCKED_DIRECT="1", DEADLOCKED_PRINT_ENV="1")
    try:
        out = subprocess.run([GAME_SH] + list(extra), env=env, capture_output=True, text=True, timeout=30)
    except OSError as ex:
        return "cannot run %s: %s" % (GAME_SH, ex)
    return (out.stdout + out.stderr).rstrip("\n")


def draw(pg, scr, fonts, c, sel, msg=""):
    F, S, T = fonts
    W, H = scr.get_size()
    scr.fill((12, 14, 18))
    scr.blit(T.render("DEADLOCKED RECOMP", True, (220, 60, 50)), (60, 30))
    items = menu_items(); rowh = 38; top = 110
    vis = max(1, (H - 200) // rowh)
    first = max(0, min(sel - 6, len(items) - vis))
    for i, (key, lbl, en) in enumerate(items[first:first + vis], first):
        y = top + (i - first) * rowh
        if i == sel: pg.draw.rect(scr, (50, 60, 80), (40, y - 4, W - 80, rowh))
        scr.blit(F.render(lbl, True, (240, 240, 240)), (60, y))
        scr.blit(F.render(value_of(c, key), True, (120, 200, 255)), (W - 360, y))
    key = items[sel][0]
    hint = next((h for k, _, _, h in ITEMS if k == key), "")
    if ":" in key and overridden(key):
        hint = "* %s=%s is set in the environment (Steam launch options?) and wins over this setting" % (ENV_OF[key], os.environ[ENV_OF[key]])
    if key == "video:hud_fix" and get(c, "video:widescreen") == "0" and not overridden(key):
        hint = "Only applies in 16:9 (widescreen is off)"
    scr.blit(S.render(msg or hint, True, (230, 200, 90)), (60, H - 90))
    scr.blit(S.render("D-pad: move   A: select   </>: change   START: play   B: quit", True, (140, 140, 140)), (60, H - 50))


def screenshot(path, sel=0):
    os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
    import pygame
    pygame.init(); pygame.font.init()
    scr = pygame.display.set_mode((1280, 800))
    fonts = (pygame.font.Font(None, 40), pygame.font.Font(None, 28), pygame.font.Font(None, 64))
    draw(pygame, scr, fonts, load(), sel)
    pygame.image.save(scr, path)
    return 0


def run_ui(extra):
    import pygame
    os.environ.setdefault("SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD", "1")
    pygame.init(); pygame.joystick.init()
    # pygame.init() does not start SDL's GameController subsystem, so without this no CONTROLLERDEVICEADDED /
    # CONTROLLERBUTTONDOWN events are ever delivered: the pad is opened as a raw joystick, whose D-pad hat still
    # navigates, but A / B / START arrive only as JOYBUTTONDOWN and were ignored (PLAY never started the game).
    sdlctrl = None
    try:
        from pygame._sdl2 import controller as sdlctrl
        sdlctrl.init()
    except Exception:
        sdlctrl = None
    full = (os.environ.get("SteamDeck") == "1" or os.environ.get("XDG_CURRENT_DESKTOP") == "gamescope"
            or bool(os.environ.get("GAMESCOPE_WAYLAND_DISPLAY")) or "--fullscreen" in sys.argv)
    scr = pygame.display.set_mode((1280, 800), pygame.FULLSCREEN if full else pygame.RESIZABLE)
    pygame.display.set_caption("Deadlocked Recomp Launcher"); pygame.mouse.set_visible(False)
    pads = {}
    fonts = (pygame.font.Font(None, 40), pygame.font.Font(None, 28), pygame.font.Font(None, 64))
    c, sel, msg, clock, rep = load(), 0, "", pygame.time.Clock(), 0

    def reopen():
        nonlocal scr
        pygame.display.init(); pygame.joystick.quit(); pygame.joystick.init(); pads.clear()
        if sdlctrl is not None:
            try: sdlctrl.init()
            except Exception: pass
        scr = pygame.display.set_mode((1280, 800), pygame.FULLSCREEN if full else pygame.RESIZABLE)
        pygame.mouse.set_visible(False)
        open_pads()
        pygame.event.clear()

    def open_pads():
        """Open every connected pad as an SDL GameController when it is one, else as a raw joystick."""
        for i in range(pygame.joystick.get_count()):
            if i in pads: continue
            try:
                if sdlctrl is not None and sdlctrl.get_init() and sdlctrl.is_controller(i):
                    pads[i] = sdlctrl.Controller(i); continue
            except Exception:
                pass
            try: pads[i] = pygame.joystick.Joystick(i)
            except Exception: pass

    def raw_only():
        """True when no pad is opened as a GameController (then raw joystick button events are used)."""
        return not any(hasattr(p, "as_joystick") for p in pads.values())

    def act(name):
        nonlocal msg, c
        items = menu_items(); key = items[sel][0]
        if name == "b": return "quit"
        if name in ("left", "right") and ":" in key:
            activate(c, key, -1 if name == "left" else 1); return
        if name == "start": key = "play"
        if name not in ("a", "start"): return
        if key == "play":
            save(c)
            pygame.display.quit()
            env = dict(os.environ, DEADLOCKED_DIRECT="1")
            try:
                r = subprocess.call([GAME_SH] + list(extra), env=env)
            except OSError as ex:
                r = -1; msg = "Could not start %s: %s" % (GAME_SH, ex)
            if r != -1:
                msg = "" if r == 0 else "Game exited with code %d (see logs/play-*.log)" % r
            reopen()
            return
        if key == "reset":
            reset(c); msg = "Defaults restored"; return
        if key == "quit": return "quit"
        activate(c, key)

    open_pads()   # pads already connected at startup
    while True:
        for e in pygame.event.get():
            r = None
            if e.type == pygame.QUIT: return 0
            if e.type in (pygame.CONTROLLERDEVICEADDED, pygame.JOYDEVICEADDED):
                open_pads()
            name = None
            if e.type == pygame.CONTROLLERBUTTONDOWN:
                name = {pygame.CONTROLLER_BUTTON_A: "a", pygame.CONTROLLER_BUTTON_B: "b", pygame.CONTROLLER_BUTTON_START: "start",
                        pygame.CONTROLLER_BUTTON_DPAD_UP: "up", pygame.CONTROLLER_BUTTON_DPAD_DOWN: "down",
                        pygame.CONTROLLER_BUTTON_DPAD_LEFT: "left", pygame.CONTROLLER_BUTTON_DPAD_RIGHT: "right"}.get(e.button)
            elif e.type == pygame.CONTROLLERAXISMOTION and e.axis in (0, 1) and abs(e.value) > 20000 and time.time() > rep:
                rep = time.time() + 0.2
                name = ("right" if e.value > 0 else "left") if e.axis == 0 else ("down" if e.value > 0 else "up")
            elif e.type == pygame.JOYHATMOTION and raw_only():
                name = {(0, 1): "up", (0, -1): "down", (-1, 0): "left", (1, 0): "right"}.get(e.value)
            elif e.type == pygame.JOYBUTTONDOWN and raw_only():
                # Fallback for pads SDL has no GameController mapping for (Xbox-style numbering).
                name = {0: "a", 1: "b", 7: "start"}.get(e.button)
            elif e.type == pygame.JOYAXISMOTION and raw_only() and e.axis in (0, 1) and abs(e.value) > 20000 and time.time() > rep:
                rep = time.time() + 0.2
                name = ("right" if e.value > 0 else "left") if e.axis == 0 else ("down" if e.value > 0 else "up")
            elif e.type == pygame.MOUSEBUTTONDOWN and e.button == 1:
                W, H = scr.get_size(); items = menu_items(); rowh = 38
                vis = max(1, (H - 200) // rowh); first = max(0, min(sel - 6, len(items) - vis))
                row = first + (e.pos[1] - 106) // rowh
                if 0 <= e.pos[1] - 106 and first <= row < min(len(items), first + vis):
                    if row == sel: name = "right" if (e.pos[0] > W - 380 and ":" in items[row][0]) else "a"
                    else: sel = row
            elif e.type == pygame.MOUSEWHEEL:
                name = "up" if e.y > 0 else "down" if e.y < 0 else None
            elif e.type == pygame.KEYDOWN:
                name = {pygame.K_UP: "up", pygame.K_DOWN: "down", pygame.K_LEFT: "left", pygame.K_RIGHT: "right",
                        pygame.K_RETURN: "a", pygame.K_SPACE: "a", pygame.K_ESCAPE: "b", pygame.K_BACKSPACE: "b", pygame.K_p: "start"}.get(e.key)
            if not name: continue
            msg = ""
            n = len(menu_items())
            if name == "up": sel = (sel - 1) % n
            elif name == "down": sel = (sel + 1) % n
            else: r = act(name)
            if r == "quit": return 0
        draw(pygame, scr, fonts, c, sel, msg)
        pygame.display.flip(); clock.tick(30)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else list(argv)
    extra = []
    if "--" in argv:   # arguments after -- go to deadlocked.sh / ps2run on PLAY
        i = argv.index("--"); argv, extra = argv[:i], argv[i + 1:]
    ap = argparse.ArgumentParser(description="Deadlocked Recomp settings launcher")
    ap.add_argument("--set", action="append", default=[], metavar="SECTION.KEY=VALUE", help="edit config.ini and exit")
    ap.add_argument("--print-config", action="store_true")
    ap.add_argument("--dry-run", action="store_true", help="print the env + ps2run command PLAY would run")
    ap.add_argument("--reset", action="store_true", help="restore default settings and exit")
    ap.add_argument("--screenshot", metavar="FILE", help="draw the menu offscreen and save it")
    ap.add_argument("--select", type=int, default=0, help="with --screenshot: highlighted row")
    ap.add_argument("--fullscreen", action="store_true", help="force a fullscreen launcher window")
    a = ap.parse_args(argv)
    c = load()
    if a.set:
        keys = {k.replace(":", "."): k for k, _, _, _ in ITEMS}
        for x in a.set:
            k, sep, v = x.partition("=")
            if not sep or k not in keys: ap.error("bad --set %r (want section.key=value, one of %s)" % (x, ", ".join(sorted(keys))))
            key = keys[k]; sec, opt = key.split(":"); s = spec(key)[2]; v = v.strip()
            ok = v in ("0", "1") if s == "bool" else v in [y for y, _ in s[1]]
            if not ok: ap.error("bad value %r for %s" % (v, k))
            if not c.has_section(sec): c.add_section(sec)
            c.set(sec, opt, v)
        save(c); return 0
    if a.reset:
        reset(c); return 0
    if a.print_config:
        if not os.path.exists(CFG): save(c)
        print(open(CFG).read().rstrip("\n"))
        on_file = configparser.ConfigParser(inline_comment_prefixes=("#", ";")); on_file.read(CFG)
        for sec in DEFAULTS:
            missing = [k for k in DEFAULTS[sec] if not on_file.has_option(sec, k)]
            if missing: print("# defaults in effect (not in config.ini): " + ", ".join("%s.%s = %s" % (sec, k, DEFAULTS[sec][k]) for k in missing))
        return 0
    if a.dry_run:
        print(dry_run(c, extra)); return 0
    if a.screenshot:
        return screenshot(a.screenshot, a.select)
    if not os.path.exists(CFG): save(c)
    return run_ui(extra)


if __name__ == "__main__":
    sys.exit(main())
