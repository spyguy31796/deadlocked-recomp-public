# Ratchet: Deadlocked on the Steam Machine: proposal (Phase 1)

To: Chief of Staff · From: Lead, shared recomp team · Dec 6, 2026 (PST) · Details and sources: `research.md`

## Disc: verified
The disc image is an exact match for Redump disc 15053, *Ratchet - Deadlocked (USA) (En,Fr,Es)*: NTSC-U
SCUS-97465 v1.00 (the Original and Greatest Hits pressings carry the same data). Size, MD5 and SHA-1 all match
(http://redump.org/disc/15053/). It is also the exact disc the community decomp and port target. **We target
this disc.** We don't need a new dump. The ISO stays where it is and private.

## Where things stand
- **A native port already exists, but it doesn't play Deadlocked yet.** OpenRAC rebuilds the PS2 R&C games as
  native PC programs (Linux included) from matching decompilations.
  - R&C1 and Going Commando play start to finish.
  - Deadlocked's decomp is about 22% matched and its port "draws the main menu" with no 3D, no sound and no
    gameplay (https://github.com/OpenRAC/OpenRAC).
- **General PS2 recompilers can boot some games, but none has been shown working on an R&C title.**
  - Upstream PS2Recomp still stubs graphics and VU1; forks add the missing runtime pieces.
  - ps2-web-recomp, which we used for Lifeline, runs GT4 and God of War II.
  - Deadlocked's executable is a packed loader. The real code is decompressed at boot, and each of 47 levels loads
    its own ~3 MB code overlay. ps2-web-recomp has a mechanism for code like this, but nobody has proven it on
    this game.
- **The VU1 is the big risk.** On Lifeline, interpreted VU1 microcode was already the Steam Machine's bottleneck
  in 3D. Deadlocked is a 60 fps shooter with crowds and is far heavier on VU1, so a straight Lifeline-style
  recomp would likely fall short of 60 fps until the VU1 programs are translated ahead of time or rewritten for
  the GPU.
- **The baseline is good and free.**
  - PCSX2 rates the game "Perfect", applies its fixes automatically, and ships an official 16:9 widescreen patch.
  - It runs on Steam Deck at 2x with crowd dips, which also happen on a real PS2.
  - The Steam Machine is stronger than the Deck.
  - There is also a 60 fps patch for split-screen, texture packs, and Horizon's online servers and custom maps.

## Recommended path
1. **Track A, quick win (days): a PCSX2-based "Deadlocked for Steam Machine" package.**
   - A user-level PCSX2 setup with per-game settings: Vulkan at 3–4x, widescreen, an EE-cycle tweak, and Steam
     Input layouts.
   - A Steam shortcut, with saves on host files.
   - Optional texture pack and Horizon online.
   - We ship only scripts and configs.
   - This gives the user a better-than-PS2 Deadlocked on the TV almost immediately.
2. **Track B, the real native build (time-boxed spike, ~1–2 weeks), with two candidates run side by side:**
   - **B1: build OpenRAC's Deadlocked port** privately on SteamOS (in distrobox, as with Lifeline) against
     the user's own disc. Measure how far it gets and how fast their decomp is moving. This path has the best long-term
     ceiling (native renderer, unlocked framerate, mods), but its timeline is set by their progress.
   - **B2: run our Lifeline toolchain (ps2-web-recomp) on Deadlocked.** Unpack the image, capture the level
     overlays, and try to reach the title screen and then a level. Profile VU1 on the Steam Machine.
3. **At the end of the spike:** keep the candidate that reaches gameplay with a credible path to 60 fps. If
   neither can get there, Track A stays the deliverable, and we watch OpenRAC and revisit monthly.

## QoL candidates
| Feature | PCSX2 package (A) | Native build (B) |
|---|---|---|
| Widescreen 16:9 | yes (official patch; HUD stays as-is) | yes, with HUD/FOV fixes possible |
| Resolution | yes (3–4x internal) | yes, any resolution with modern AA |
| 60 fps / fewer dips | partial (EE cycle ~130%; split-screen 60 fps patch) | yes, framerate can be decoupled (OpenRAC does this for R&C1: 120/144 Hz) |
| Controls / Steam Input | yes (layouts, gyro) | yes, plus remapping, mouse aim and native prompts |
| Load times | partial (fast CDVD) | yes (instant, no disc seek) |
| Saves | yes (memory card on host, save states) | yes (host saves, quicksave) |
| Texture packs | yes (existing community packs, kept local) | yes (OpenRAC pack support) |
| Quality toggles (bloom fix, AF, FOV) | partial | yes |
| Online (Horizon) | yes | not at first |
| Skip intro and movies, fast-forward | partial | yes (we did this for Lifeline) |

## Phases, gates and risks
- **Phase 2a: PCSX2 package.** Gate: 60 fps in normal play at 3x on the Steam Machine, with widescreen and
  saves working. Risk: low.
- **Phase 2b: native spike.** Gate: at least one candidate reaches in-level gameplay on the Steam Machine, with
  a measured frame-time profile.
  - Risks: VU1 performance (high), the overlay and packed-image handling (medium), OpenRAC's pace (outside our
    control), and license hygiene if we ever publish (rac4-decomp shows conflicting GPL and MIT notices).
- **Phase 3: native playable.** Full campaign, audio, movies and saves. Months, not weeks.
- **Phase 4: native QoL.** Widescreen with HUD fixes, high framerate, controls, quality toggles.

## Guardrails
- The user's own disc only.
- A private repo with our scripts, patches and docs only.
- Never commit the ISO, extracted files, generated code, binaries, BIOS or texture packs.
- User-level installs only. Never touch a running game.

## What we need from the user
1. **Disc:** done, verified (SCUS-97465 v1.00). OK to copy the ISO privately to the Steam Machine and the
   Gaming-Desktop build folder (never uploaded)?
2. **A PS2 BIOS dumped from his own console** for Track A. The native builds don't need one. Does he have a PS2?
3. **Steam Machine access** (it needs to be online). OK to install PCSX2 (Flatpak, user-level) and a distrobox there?
4. **Decisions:**
   - Is online play wanted?
   - May we build OpenRAC privately? May we ever contribute upstream (we've avoided contacting authors so far)?
   - Private use only?
5. **Preferences:**
   - Rank the QoL list.
   - Steam Input style (stock PS2 layout vs. modern twin-stick shooter).
   - A texture pack or the original look?

## Recommendation
**GO for Phase 2,** scoped as Track A (PCSX2 package) plus a time-boxed Track B spike (OpenRAC build and
ps2-web-recomp boot test). We'd report the measured results before committing to a full native port. **HOLD**
on any full recompilation effort until the spike shows a path to 60 fps.
