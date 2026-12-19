# Ratchet: Deadlocked (PS2) — Phase 1 research

Status: research only. Nothing was built and no game files were downloaded, copied or extracted for this document.
Written Dec 6, 2026 (PST) by Lead for the shared recomp team. Every claim has a source URL; things I could not
verify are marked **unverified**. Repos were read at their default branch on Dec 6, 2026.

## 0. The disc image: verified against Redump

| Field | The disc image (read in place on Gaming-Desktop by the parent agent) | Redump disc 15053 |
|---|---|---|
| File | The user's own disc image (local, not in this repo) | `Ratchet - Deadlocked (USA) (En,Fr,Es).iso` |
| Size | 4,356,898,816 | 4,356,898,816 |
| MD5 | c1e1992076becc7de5aa70ef1de8bcd0 | c1e1992076becc7de5aa70ef1de8bcd0 |
| SHA-1 | a85482348f741d848dd2ff4e4c3ba7c2c40f431d | a85482348f741d848dd2ff4e4c3ba7c2c40f431d |
| CRC-32 | not computed | 66eb35f4 |
| SYSTEM.CNF | BOOT2 = cdrom0:\SCUS_974.65;1, VER = 1.00, VMODE = NTSC | Serial SCUS 97465, version 1.00, EXE date 2005-09-23 |

**Result: exact match.** Size, MD5 and SHA-1 all match the Redump entry *Ratchet - Deadlocked (USA) (En,Fr,Es)*,
disc 15053: serial SCUS-97465, version 1.00, DVD-5, volume label RATCHETDEADLOCKED, status Verified. Redump lists
this one entry for both the Original and Greatest Hits editions, so the two pressings carry the same data
(http://redump.org/disc/15053/, https://redump.info/disc/15053). It also matches the NTSC-U v1.00 row of
OpenRAC's disc table, which is the version their decomp and port target (same size, MD5 and SHA-1;
https://github.com/OpenRAC/OpenRAC/blob/master/baserom/README.md). The boot ELF on this disc should be SHA-1
`aa91b1c3b9b1a244320c47580b77342ef9856e95` (rac4-decomp README, https://github.com/OpenRAC/rac4-decomp). We
have not checked that yet, because doing so needs an extraction step.

**Target: NTSC-U SCUS-97465 v1.00.** This is the right disc to target, for these reasons:
- it is the primary version of the decomp (https://github.com/OpenRAC/rac4-decomp);
- it is the only disc the OpenRAC port builds (https://github.com/OpenRAC/OpenRAC/blob/master/games/rac4/README.md);
- it is the disc PCSX2's widescreen patch is keyed to, `SCUS-97465_9BFBCD42.pnach` (https://github.com/PCSX2/pcsx2_patches/blob/main/patches/SCUS-97465_9BFBCD42.pnach);
- Horizon custom maps and DZO need NTSC-U/C (https://github.com/Horizon-Private-Server/horizon-wiki/blob/main/getting-online/README.md).

Other releases, for the record:
- **PAL:** *Ratchet: Gladiator*, SCES-53285, ELF `SCES_532.85`, v1.00 (OpenRAC baserom table above; PCSX2 GameIndex, https://github.com/PCSX2/pcsx2/blob/master/bin/resources/GameIndex.yaml).
- **US Public Beta and Demo:** SCUS-97487 is the Public Beta and SCUS-97485 the Demo (https://wiki.pcsx2.net/Ratchet:_Deadlocked). OpenRAC's tools don't read the beta format (games/rac4/README.md above).
- **Japan:** no JP release was found in the sources above (**unverified**; it doesn't matter for us).

## 1. Decomp and recomp efforts

### 1a. The Insomniac R&C decomps (OpenRAC)
- **OpenRAC** is a hub for matching decompilations plus a native PC port: "decompiled back into C and rebuilt for
  Windows, macOS, Linux and Android", with a Tauri launcher that only needs your disc (https://github.com/OpenRAC/OpenRAC).
  - **R&C1 (PAL/NTSC):** playable start to finish.
  - **Going Commando:** playable.
  - **Up Your Arsenal, Deadlocked, Size Matters, Secret Agent Clank:** in progress.
  - Progress table: https://openrac.dev/. R&C1 PAL code is at 100% (OpenRAC/rac1-decomp); R&C1 NTSC is at 100% (lombyte-project/Lombyte).
- **rac4-decomp (Deadlocked)**, https://github.com/OpenRAC/rac4-decomp, started 2026-10-04 and is AI-assisted
  (https://www.decmp.dev/OpenRAC/rac4-decomp).
  - **Progress:** 21.67% of code matched (1.25 of 5.78 MB) per openrac.dev on Dec 6. The ByteMatch snapshot of
    Nov 21 shows 18.78% of code and 52.34% of functions (9,511 of 18,172) (https://www.decmp.dev/OpenRAC/rac4-decomp).
  - **Matching is per-function with relocations masked.** No linked image exists yet, so a function with a wrong
    symbol or offset can still count as matched. Read the percentage as an upper bound
    (https://github.com/OpenRAC/OpenRAC/blob/master/games/rac4/README.md).
  - **Shared code:** 567 KB is identical to UYA's code, and 282 functions are already matched in other projects (same page).
  - **Toolchain:** SN GCC 2.95.3 v1.36, `-O2 -G8`. Builds run in Docker on Linux.
- **How the executable is built (this matters for any recomp).** Source: https://github.com/OpenRAC/rac4-decomp/blob/main/docs/build/packed-executable.md
  and https://github.com/OpenRAC/rac4-decomp/blob/main/docs/build/overlays.md.
  - `SCUS_974.65` is 1,692,216 bytes: a 20 KB loader (entry 0x800008) plus one LZO-style compressed `WAD` image.
  - The image unpacks to 5,157,636 bytes in 17 sections, entry 0x1574E8. `.vutext` sits at 0x100080 (size 0x1A0E0).
  - The ELF has no symbol table.
  - **47 level overlays** (24 campaign, 23 multiplayer) are read by sector outside ISO9660. Each overlay's `.text`
    is 2.6–3.1 MB and starts at a different address (0x3A1580–0x4EEF00), over the same region.
  - A static recompiler that only reads the boot ELF therefore sees only the loader.
- **The OpenRAC port of Deadlocked (`openrac-rac4-ntsc`):**
  - "The main menu draws and answers the pad; its 3D background and sound are not done, there are menu drawing
    faults, and gameplay is not reached" (https://github.com/OpenRAC/OpenRAC/blob/master/port/game/rac4-ntsc/README.md).
  - The game list marks its entry point as "not known yet" (https://github.com/OpenRAC/OpenRAC/blob/master/port/game/README.md).
- **How OpenRAC renders (a VU1 lesson).** The renderer "does not model the console". The plan is OpenGOAL-style:
  each VU1 program is "a renderer the port rewrites for the GPU, one program at a time".
  - The cores (tfrag, tie, shrub, moby, particles) are hand-written VU0-macro asm with VU1 microprograms. They
    "would have to be re-implemented, not ported".
  - Sources: https://github.com/OpenRAC/OpenRAC/blob/master/docs/port/RENDERER.md, https://github.com/OpenRAC/OpenRAC/blob/master/docs/port/VU_PROGRAMS.md,
    https://github.com/OpenRAC/OpenRAC/blob/master/docs/port/RAC1_PAL_SURVEY.md.
  - R&C1 has 9 VU1 programs and 3 VU0 images, partly byte-identical across sequels (same sources).
  - Deadlocked's VU program inventory is not documented yet (**unverified**).
- **Port features already in the R&C1 PC port** (https://github.com/OpenRAC/OpenRAC/blob/master/docs/port/SETTINGS.md):
  - frame rate decoupled from the tick (display, 60, 120, 144 … unlimited, with camera interpolation);
  - a FOV slider;
  - HDR, keyboard and mouse, texture packs, and a mod SDK with a level editor (OpenRAC-Editor);
  - an "enhanced" renderer folder (`port/enhanced`: FSR3, lighting, water).
  - The Linux launcher is built in CI, unsigned (https://github.com/OpenRAC/OpenRAC/blob/master/launcher/README.md).
    We did not see a tagged Linux launcher release for Deadlocked; it isn't playable there anyway.
- **Licenses (an inconsistency to resolve before reuse):**
  - The standalone rac4-decomp repo ships a GPL-3.0 LICENSE.
  - OpenRAC's LICENSE.md lists `games/rac4/decomp` as MIT (© Lynder063), with libgcc under GPL plus the runtime exception.
  - The rest of OpenRAC (port, launcher, tools) is GPL-3.0-or-later; the SDK and extractor are MIT (https://github.com/OpenRAC/OpenRAC/blob/master/LICENSE.md).
  - For private use either license is fine. Anything we ever distribute that links their code must follow GPL-3.0.
  - Reconstructed game code "belongs to its copyright holders" (rac4-decomp README).

### 1b. General PS2 static recompilers
- **PS2Recomp (ran-j), GPL-3.0, ~3.95k stars, last push 2026-11-24** (https://github.com/ran-j/PS2Recomp):
  - Translates R5900 to C++ with MMI and VU0 macro support, and has an IOP layer (ps2xIOP).
  - The upstream runtime ships "Basic GS/VU/file/system stubs". Recompendium sums it up as "GS, VU1 microcode, and
    DMA are still stubbed out; no playable game yet" upstream (https://recompendium.com/en/tool/ps2recomp/).
  - Testing is mainly on MSVC.
  - Playable games come from **forks** that add their own runtime:
    - **Devil Kings:** translated VU1 (`vu1rec.py`), VU1 threads, paraLLEl-GS Vulkan renderer up to 4x, 60 fps on a desktop CPU (https://github.com/DavvidMac/PS2Recomp-DevilKings).
    - **GoW II** port (https://github.com/cxldsakeb/GoW2-nativo-PS2/blob/main/docs/NOTES.md).
  - recomp.board counts 141 PS2Recomp projects; 17 of the 58 that report a status are playable or released, owner-reported (https://recomp.fyi/toolchain/ps2).
  - **No PS2Recomp project for any R&C game appears in that list (unverified beyond the board).**
- **ps2-web-recomp (snuri00), MIT, ~1.5k stars, last push 2026-11-12** (https://github.com/snuri00/ps2-web-recomp). This is the toolchain Lifeline used.
  - AOT EE-to-C++, with entry points found over repeated headless runs.
  - Recorded VU microprograms are compiled ahead of time.
  - Separate EE, VU1 and GS threads.
  - A native `ps2run` (wgpu/Vulkan, SDL2) via `port.sh --native-only`; `PS2_SCALE` sets the internal resolution; `--widescreen` is available.
  - Verified games: GT4 and GoW II. On Steam Deck, "nobody has tried it on one yet".
  - **Runtime-loaded code:** the recompiler has a "code window the game rewrites at runtime" mechanism. It captures
    what the game unpacks into a window as `<base>_<name>.bin` files and translates each one as a module (`--overlays`;
    `recomp/main.cpp`, `recomp/elf.cpp`). It also has a CORE-to-ELF converter for GT's packed core (`docs/gt3.md`).
    That is the hook Deadlocked's packed image and 47 overlays would need. Whether it copes with Deadlocked's format
    and overlay switching is **unverified**.

### 1c. Our Lifeline experience (lessons to reuse)
Sources: `/workspace/lifeline-recomp/FEASIBILITY.md`, `/workspace/lifeline-recomp-public/README.md`; public kit https://github.com/spyguy31796/lifeline-recomp.
- **What we built:** ps2-web-recomp pinned at `1b48087`, plus 12 patches of our own:
  - voice HLE, EE overrides, input remap, audio pacing, save states, widescreen present;
  - a faster VU1 interpreter with a shadow-check harness (`PS2_VU_CHECK`, `PS2_VU_SELFTEST`);
  - a Windows build.
- **How it runs:** natively on the Steam Machine (SteamOS 3) inside a rootless distrobox, so there are no host
  changes. A full build took ~5.5 minutes on the Steam Machine.
- **The key limit:** "On the Steam Machine the VU1 thread is the bottleneck in 3D scenes … VU microcode is
  interpreted, so performance depends on the CPU." Compiler flags helped "only a little". Lifeline is a slow,
  low-geometry game. **Deadlocked is a VU1-heavy 60 fps shooter with crowds** (the PCSX2 wiki notes dips on real
  hardware in crowded scenes, https://wiki.pcsx2.net/Ratchet:_Deadlocked). With the VU1 path as it stands, the
  same approach would likely fall short of 60 fps on the Steam Machine. **Risk: high** until VU1 programs are
  translated (as in the Devil Kings fork) or reimplemented natively (as in OpenRAC).
- **What carries over:**
  - widescreen through EE hooks on the camera aspect (HUD stretched);
  - the bring-your-own-disc build model;
  - SHA-pinned patches;
  - the distrobox build on SteamOS;
  - the perf log;
  - VU shadow-checking for any VU fast path.
- **Steam Machine hardware:** AMD Zen 4 with 6 cores and 12 threads (2 Zen 4 plus 4 Zen 4c), up to 4.8 GHz, and a
  cut-down Navi 33 RDNA3 GPU with 28 CUs and 8 GB (https://www.digitalfoundry.net/reviews/steam-machine-beautiful-hardware-console-performance-at-a-price).
  Single-thread speed is mid-range, which is what limits VU1 interpretation.

## 2. Community work
- **Horizon (online revival)** (https://rac-horizon.com/, https://github.com/Horizon-Private-Server):
  - Covers UYA, Deadlocked/Gladiator and Secret Agent Clank.
  - NTSC and PAL crossplay, new modes (Survival, Gun Game, Infected, Training …) and 25+ custom maps.
  - Online is reached through DNS on a real PS2, PCSX2 or DZO.
  - Custom maps for Deadlocked are NTSC-U/C only (https://github.com/Horizon-Private-Server/horizon-wiki/blob/main/getting-online/README.md).
  - **Code, all MIT:**
    - `horizon-deadlocked-patch`, the client patch, built with the PS2SDK (https://github.com/Horizon-Private-Server/horizon-deadlocked-patch);
    - `horizon-server`, a Medius emulator;
    - `horizon-forge`, a Unity map editor, with `horizon-forge-v2` as a new non-Unity design.
- **DreadZone Online (DZO):** "a special emulator for Deadlocked" from Horizon staff. It has better graphics and
  mouse and keyboard, with **Linux/Steam Deck** guides. It is online-only ("The single player mode of Deadlocked
  is not available") and needs a PS2 BIOS plus the NTSC-U ISO
  (https://github.com/Horizon-Private-Server/horizon-wiki/blob/main/getting-online/dzo/README.md). Its source and
  license were not found (**unverified**).
- **Widescreen and 60 fps codes:** PCSX2's official `SCUS-97465_9BFBCD42.pnach` has:
  - **Widescreen 16:9** (PsxFan107), including a hoverbike zoom fix;
  - **60 FPS split-screen** (SuperSamus): "Needs enable 180% EE Overclock to be stable".
  
  Sources: https://github.com/PCSX2/pcsx2_patches/blob/main/patches/SCUS-97465_9BFBCD42.pnach; background at https://forums.pcsx2.net/Thread-60-fps-codes?page=170.
  An alternative set adds "Force built-in widescreen" (https://github.com/PeterDelta/PCSX2/blob/main/patches/SCUS-97465_9BFBCD42.pnach).
  The single-player campaign already targets 60 fps; the dips are the PS2's own. **No unlocked or above-60 patch exists.**
- **Texture packs:**
  - SkyfighterZX's upscale pack v0.2 for SCUS-97465 (https://gbatemp.net/threads/ratchet-gladiator-deadlocked-upscaled-textures-scus-97465.633419/);
  - a fan 4K pack (https://www.reddit.com/r/RatchetAndClank/comments/1e6kvtr/what_do_you_think_of_my_4k_texture_pack_for/);
  - Xbox and PS5 button-prompt packs (https://gbatemp.net/threads/ratchet-deadlocked-ps2-xbox-and-ps5-button-texture-replacement-packs-100-complete.660947/).
  
  These are PCSX2 texture-replacement packs. Their licenses are unclear, and they are derived from game assets, so
  we would never commit them.
- **Modding tools:**
  - **Wrench** (chaoticgd, GPL-3.0, **archived**) supports R&C1–3 and Deadlocked:
    - ISO unpack and repack, packed-ELF and overlay unpack to ELF;
    - moby/tie/tfrag/shrub export, a level editor, and a save editor (https://github.com/chaoticgd/wrench).
    - Open issue: a repacked Deadlocked NTSC ISO freezes on planet load (https://github.com/chaoticgd/wrench/issues/313).
  - OpenRAC-Editor and the OpenRAC mod SDK (MIT) target the OpenRAC port.
- **Speedrun and QoL patches:** OpenRAC has speedrun docs for its R&C1 port (`docs/port/SPEEDRUN.md`, https://github.com/OpenRAC/OpenRAC).
  No Deadlocked-specific speedrun or QoL patch beyond the pnach above was found (**unverified**).

## 3. Baseline: PCSX2 on SteamOS
- **PCSX2 GameIndex SCUS-97465** (https://github.com/PCSX2/pcsx2/blob/master/bin/resources/GameIndex.yaml):
  - `compat: 5` (Perfect);
  - auto-applied `EETimingHack` (SPR errors), `disablePartialInvalidation` (vanishing geometry after pause or
    vendor), `halfPixelOffset: 4`, `nativeScaling: 1` and `autoFlush: 2` (bloom).
  - The PAL SCES-53285 entry has the same fixes.
- **PCSX2 wiki:**
  - Windows and Linux: Playable.
  - Framerate dips "occur on original hardware", notably the Endzone challenge.
  - "130% [EE cycle rate] fixes almost all slowdowns … Higher values than 130% lead to certain instabilities."
  - Software-renderer mipmapping is broken; use hardware mode.
  
  Source: https://wiki.pcsx2.net/Ratchet:_Deadlocked.
- **Steam Deck reports:** 2x native with Vulkan and hardware rendering is playable, with dips in crowds
  (https://www.reddit.com/r/RatchetAndClank/comments/16nexqp/whats_the_best_way_to_play_ratchet_deadlocked/).
  General Deck guidance is Vulkan at 2x (https://retrohandheldhq.com/posts/pcsx2-setup-guide/). These are anecdotal.
- **Steam Machine expectations:** a faster CPU and GPU than the Deck, so 3–4x internal resolution should be within
  reach. That is **unmeasured**; Phase 2 should measure it.
- **PCSX2 needs a PS2 BIOS** dumped from a console the user owns. The recomps don't.

## 4. Legal and asset boundaries
- Use only the user's own disc. Its hash is verified (section 0). Never commit, upload or share the ISO, the ELF,
  extracted assets, generated C/C++ translated from the game, built binaries, save states or texture packs.
  This is the same model as rac4-decomp ("Never commit game images, extracted game data or proprietary compiler
  binaries"), OpenRAC (https://openrac.dev/ FAQ) and ps2-web-recomp ("generated C++ … belong to the game's owners").
- Work in a private repo, with our own code, patches, configs and docs only. Keep the provenance doc as metadata only.
- **Toolchain licenses:**

| Tool | License |
|---|---|
| ps2-web-recomp | MIT |
| PS2Recomp | GPL-3.0 |
| OpenRAC port | GPL-3.0+ |
| rac4-decomp | GPL-3.0 per its repo, MIT per OpenRAC's table: resolve before reuse |
| Horizon | MIT |
| Wrench | GPL-3.0 |
| PCSX2 | GPL-3.0+ (https://github.com/PCSX2/pcsx2) |
| paraLLEl-GS | **unverified** |

- rac4-decomp's toolchain mirrors (SN ProDG, Sony SDK) are proprietary: "private prerequisites". We would only use
  them if we build the decomp, and never redistribute them.
- **Not legal advice.** Anything public needs the user's approval.

## 5. Open questions
1. Deadlocked's VU1 program inventory and how much is shared with R&C1 and UYA.
2. Can ps2-web-recomp's overlay/code-window capture handle the packed WAD image plus the 47 overlays?
3. Does the OpenRAC rac4-ntsc port build on SteamOS in distrobox, and how far does it get on our disc?
4. Is online wanted? A native build drops Horizon unless the network stack is carried over; DZO and PCSX2 already cover online.
5. May we contribute upstream? Our rule so far has been no contact with other authors.
