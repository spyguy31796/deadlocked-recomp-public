# Phase 2 status (Track B native spike)

Updated 2026-12-06 11:35 PST. All disc data, extracted files, generated code, builds, save states and
screenshots stay in private local folders (box `private/`, Gaming-Desktop `%USERPROFILE%\Deadlocked\`,
WSL `~/deadlocked/`). Nothing here is game data.

## B2: ps2-web-recomp (Lifeline toolchain)

Reached: boot → logos → title ("Press the START button") → main menu → Single Player → New Game →
memory-card prompts (answered "No" / "Continue anyway: Yes") → difficulty select → intro FMV (IPU) →
"One week ago, somewhere in the Shadow Sector..." → **in-level** (with patch 0004; geometry still mostly missing, see below).

Fixed so far (patches in `patches/web-recomp/`, applied on a clean ps2-web-recomp d8a0a45):

| Patch | What |
|---|---|
| 0001 | diagnostics: `PS2_IOP_ALLOC_MAP` / `PS2_IOP_ALLOC_TRACE` |
| 0002 | diagnostics: `PS2_IOP_HEAP_TRACE` (the game's IOP heap RPCs) |
| 0003 | IOP `module_start` runs on a kernel-area stack, not a 16 KB user-heap stack that was never freed. Deadlocked loads all IRX into one fixed 0x7F600 block; the leak made 989snd (0x26C00) and then astrm's start thread (0x4000) fail. Both OOMs gone. |
| 0004 | VU0 micro programs that outlast 20k pairs keep running alongside the EE, advanced in slices at each COP2 register access and finished at macro ops / interlocked transfers / the next VCALLMS; spin detection: a 16-pair stretch that changes no VU0 register marks VU0 blocked and COP2 reads skip stepping until a register write, interlock or 64-access fallback. Fixes the pre-level VU0/EE deadlock: B2 now gets in-level. Needs eerecomp re-run (codegen change), done by `b2explore.sh`. |
| 0005 | diagnostics: `PS2_VU1_PROF=FROM,COUNT` times every VU1 program call in a frame window and prints the VU1 share of wall time and the busiest programs (`[vu1-prof]`). |
| 0007 | diagnostics: `PS2_GIF_HIST` prints the GIF tag shapes that wrote the most GS registers |
| 0008 | diagnostics: `PS2_XGKICK_CHECK` logs XGKICK packets with a GIF tag that runs past VU1 memory, with the kicking program |
| 0009 | **fix: XGKICK reads its packet at the next XGKICK or the end of the VU1 program** (the real GIF reads it while VU1 runs). VU1 program 00A8 kicks a packet before writing its later GIF tags/EOP; reading at the kick gave PATH1 garbage tags that swallowed the following packets, so most level geometry never drew. `PS2_XGKICK_EAGER=1` restores the old behaviour. |

Former blocker (fixed by 0004): the first level's code (window 0x3A0000) runs a VU0 micro program at
0x0000 that waits in a loop for the EE, while the EE spins on `qmfc2 $sp, vf9` / `qmfc2 $s6, vf11`
waiting for VU0's results. The runtime ran VU0 synchronously to completion, so both waited forever.

Level geometry: **fixed by 0009** (2026-12-06). Before: 2.7k primitives/frame, 48M PRIM writes and writes to
non-existent GS registers per run; after: 18.1M primitives per run vs 6.0M, no bad kicks (`PS2_XGKICK_CHECK`), Ratchet,
the arena, the stands and the enemy draw. The software GS showed the same loss as the GPU GS before the fix, so it was
never a renderer bug. Private before/after: `private/shots/before-0009-rtx-frame_04500.png`, `after-0009-rtx-frame_04500.png`.
Remaining visual issues: a large translucent pink rectangle over the centre of the frame (likely a glow/blend pass),
some noisy-looking textures in the stands (check against real hardware footage). The intro/"DreadZone Station" frames now draw the 3D ships and station cleanly instead of garbled tiles (private `after-0009-contact-3000-4650.png`).

Input script (scripts/gaming-desktop/b2level.sh): START 1900, X 2200/2500/2800, Right 3100,
X 3250/3500, state saved at 3600 (private), then START every 200 frames.

## Performance (patch 0005 `PS2_VU1_PROF`, cold boot, in-level frames 4400–4700, pause menu toggling)

Gaming-Desktop: Ryzen 7 7800X3D. Same emulation either way (identical GIF/GPU counters), so the runs compare directly.

| Run | ms/frame | VU1 ms/frame | VU1 0x0000 per call | VU0 (0004) ms/frame |
|---|---|---|---|---|
| WSL, Mesa llvmpipe (software GPU), compiled VU1, 0004 without spin detection | 160 | 61.7 (39 %) | 226 µs, 99 % inside XGKICK | not measured |
| WSL, llvmpipe, `PS2_VU_INTERPRET=1`, no spin detection | 151 | 51.3 (34 %) | 141 µs (524 VU steps ≈ 12 µs, rest XGKICK) | not measured |
| Windows RTX 4070 SUPER, no spin detection (`w2`) | 147–152 | 2.4 | 3.6 µs | 140.5 |
| Windows RTX, spin detection, 64-pair stretches, regs + VU0 memory (`w3`, ac64d4c) | 41.2 | 2.4 | | 30.8 (66 % spin pairs) |
| **Windows RTX, spin detection, 16-pair stretches, regs only (`w4`, b759c80, default)** | **23.5** | **2.4** | | **13.3** (54 % spin pairs) |
| **Steam Machine (Zen 4, RADV NAVI33), same Linux build as `b2-c4` (`sm1`, `sm2`)** | **21.2–21.3** | **1.9** | 2.7 µs | **11.5** |
| WSL llvmpipe, same build as `w4` (`b2-c4`) | 89.1 | 60.3 (GS backpressure) | | 12.7 |
| Windows RTX, `PS2_VU0_CHUNK=4` (`w5`) | 20.7 | 2.4 | | 10.4 (27 % spin) — **frame differs**, not safe |

`w3` and `w4` produce the same GIF/GPU/GS counters and a byte-identical frame 4500 as `w2`; `w5` does not (4-pair
stretches falsely block VU0 inside real work), so 16 is the default. `PS2_VU0_SPIN=0` turns blocking off.

(The earlier 298 ms/frame window, 4700–5300, was a heavier stretch on llvmpipe.)

**VU1 0x0000 is neither a VU1 bug nor heavy VU work.** It is a small transform/kick program (~524 VU steps, one
178-qword XGKICK per call, ~260 calls/frame). Its cost on llvmpipe was the GS: this runtime rasterizes in compute
shaders, which llvmpipe runs on the CPU, so every XGKICK blocked on the render queue. On a real GPU all of VU1 is
2.4 ms/frame.

**VU0 (patch 0004) checkpoint: 140.5 → 13.3 ms/frame on the RTX, now well under 30 ms.** Per frame (`w4`): 760
VCALLMS, 294k VU0 pairs of genuine work and 351k pairs of spin still stepped (one 16-pair stretch per handshake
before VU0 is marked blocked), 71k COP2 accesses skipped while blocked. At ~20 ns/pair in the exact interpreter that
is roughly **6 ms genuine work + 7 ms leftover spin/detection overhead**. Everything else (EE code, VU1, GS
submission) is ~10 ms/frame. Whole frame: **23.5 ms (~43 fps) on the 7800X3D + RTX 4070 SUPER**.

**Steam Machine, measured 2026-12-06 11:18 PST: 21.23 / 21.30 ms/frame (~47 fps)** on its own GPU ("AMD Steam Machine
(RADV NAVI33)", Mesa 26.2), frames 4400–4700, cold boot, same input script; slightly faster than the 7800X3D + RTX (23.5).
GPU dispatch counters identical to the RTX/WSL runs (same emulation); frame 4500 is deterministic run to run on the
Steam Machine and differs from the RTX frame only in ~230 pixels by >16 levels (GPU rounding). Per frame: VU0 11.5 ms,
VU1 1.9 ms, rest ~8 ms. 60 fps (16.7 ms) needs ~5 ms off, i.e. VU0 compiled / leftover spin removed.
Setup: `~/deadlocked-test` only (ps2run + bundled SDL2/libstdc++/libgcc_s via LD_LIBRARY_PATH, core.elf, disc.iso
SHA-1 verified), run with `scripts/steam-machine/smrun.sh TAG 4750 4400`, which refuses to launch if a game is running.

`PS2_VU_CHECK=1` (`wchk`, RTX): 16,800 VU1 calls sampled, 2,935 mismatches, all of the 20 detailed ones are
**flags only** (VF, VI, Q/P/I/R and VU1 memory identical; programs 0x3EB0, 0x0070, 0x00A8, 0x0000, 0x06E0). Frame
4500 identical to `w4`. So compiled VU1 is not what loses the level geometry.

Next, in order:
1. (Phase 3a) Geometry fixed (0009). Still to fix: the pink overlay and possibly noisy stand textures; look at the GS blend/texture side
   (texture/CLUT upload, PATH3/IMAGE transfers, the GS compute rasterizer) and at VIF unpack before VU1.
2. (Phase 3b) VU0 speed: compile VU0 micro programs (vurecomp already does VU1) or detect spin by PC (a stretch that returns
   to the same PC with no register change), then cut the 20,000-pair first budget per VCALLMS.
3. VU_CHECK: print every mismatch kind (not only the first 20) to confirm none touch VF/VI/memory; check whether
   the MAC/status flag difference is a vurecomp flag-pipeline bug worth fixing.

Puzzle (resolved in Phase 3(c), see below): runs resumed from the private new-game state made zero VU1 calls.
That was not a save-state bug. The resumed runs were showing the pre-rendered intro movie.

Windows run: `winbuild.ps1` (full build, ~4 min) / `winvu.ps1` (vu_micro.cpp only, seconds) / `winrun.ps1 -Tag T`.
Private outputs: `%USERPROFILE%\Deadlocked\win\` (logs `run-w1.log` … `run-w5.log`, `run-wchk.log`, frames `shots\w*`), box
`private/shots/win-rtx-inlevel-frame_04500.png`.

## B1: OpenRAC rac4-ntsc — blocked

- `--disc` build fails in hostgen (`func_0044A410`: expected an assembly-only function).
- Build from the decomp ELF works, but the run (hidden window, 1800 frames) never draws a frame: at
  boot `func_00138E08` jumps through an all-zero jump table (`jtbl_00194B30`) to 0, then the program
  hangs (killed after 15 min). Mesa picked the AMD iGPU through D3D12, not the RTX 4070.
- Upstream says only the main menu draws even when it works; B2 is already past that.

## Pink rectangle (Dec 6, 12:05 PST)

Traced with new capture diagnostics (patches 0010-0014, all opt-in under PS2_CAPTURE):
- The rectangle is drawn by one draw, a 32-triangle strip that forms a closed cylinder over the start pad.
  Its bottom ring has vertex colour C0/20/20 with alpha 64, and its top ring is black with alpha 0.
  It is textured with a 64x64 grey noise map (PSMT8, CLUT alpha 0x80, MODULATE, TCC=1).
- The draw uses ALPHA Cs*As+Cd and TEST ATE=1, ATST=NEVER, AFAIL=RGB_ONLY, Z GEQUAL.
- A pixel probe shows this draw alone adds about +38 red and +5 green/blue inside the box, which is what those registers produce.
- The glow pass that follows (draws 1914-1938, composited with Cs*Ad+Cd) is not the cause:
  framebuffer alpha is a uniform 0x80 under the rectangle, and the glow buffers only hold the bright HUD and ring.
- The GPU shader and the software raster both handle AFAIL=RGB_ONLY (no alpha or Z write) and FBA the same way.
- Conclusion: the GS reproduces this draw as the game sends it. The pink rectangle looks like the game's own light column over the training-course start pad,
  not a blend/FBA/TEST bug. It stays visible from frame 4500 to 6600.
- **Open:** treated as game-intended for now; verify later against footage or PCSX2.

## Phase 3(b): VU0 speed (in progress)

- 0015, PC-based spin detection: learned poll-loop heads block VU0 after one trip of at least 8 pairs with no Q landing.
  Frame 4500 is bit-identical. RTX 26.33 → 24.87 ms/frame, VU0 13.84 → 12.42 ms/frame.
  (Blocking after a single trip broke skinning: the loops poll flag/Q latency.)
- 0016, VU0 per-program profile under PS2_VU1_PROF: program 0x0000 is about 95% of VU0 work and all of the spin.
  It is a server loop the EE drives through COP2 registers; about half its calls run alongside the EE.
  The other programs end inside their call and add about 14k pairs per frame.
  Next: compile 0x0000 (vurecomp/JIT) with resumable entry at its poll-loop heads, exiting to the spin check at each head.
- 0017: PS2_VU0_RECORD=DIR saves each distinct VU0 program for vurecomp. 27 programs by frame 4710; the in-level 0x0000 program has 273 reachable pairs.
- 0018: `vurecomp --vu0` compiles recorded VU0 programs. It uses 4 KB masks and the qword0 accessor, enters at any branch target that is not a delay slot,
  shares the exact runner's FlagPipe, and exits back to the exact runner at the pipe-time budget, learned spin heads, unsupported pairs and jumps.
- 0019: `PS2_VU0_COMPILED=1` (default off) runs them inside the PC-spin stepper. Registration goes through host/main.cpp.
  The code is generated at build time from the user's own `PS2_VU0_RECORD` capture (scripts/gaming-desktop/winvu0gen.ps1) and never committed.
  First RTX run: **17.07 ms/frame, VU0 5.34 ms/frame** (was 24.87 / 12.42).
  Frame 4500 is visually the same but not bit-identical: 27% of pixels differ, mean 1.6 levels, mostly edges. That points to a numeric difference
  between generated and exact VU0 code. Next: a compiled-vs-exact check mode to find the instruction.
- 0020: `PS2_VU0_CHECK=1` reruns every compiled stretch on the exact runner from saved state and logs the first differences.
- 0021: VU0 code keeps the status/MAC flags live, because the EE reads them through CFC2.
- 0022: compiled entry is skipped while the exact runner's branch view still holds stale vi values (an EE write landed in between).
- 0023: VU0 code uses the exact runner's PS2 float rules (fp:: per lane, truncating) instead of host rounding. That removes the 1–3 ulp differences.
  With only 0x0000 compiled, **frame 4500 is bit-identical**. Check mode: 51.5M stretches compared, 1 differs
  (an input with an exponent of 255 that vfix clamps; it doesn't show in the frame).
  RTX: **19.78 ms/frame, VU0 7.89 ms/frame** (exact 0015 baseline 24.87 / 12.42). The scalar fp:: lanes cost about 2.5 ms compared with host-rounding vectors.
  Next: SIMD versions of fp::add/mul, raw (unclamped) operands, then compile the other 26 programs.
- 0024–0027: SIMD fp::add/sub/mul with the same results. 0027 does them in SSE2 float lanes, with the exact rounding error (TwoSum/TwoProduct)
  deciding the truncation; exponent-255 and near-overflow/underflow lanes take the scalar path. 0024's double version was slower on SSE2 and was replaced.
  Tested against fp:: on 80M random and edge lanes with 0 mismatches. 0025: VU0 code keeps raw (unclamped) operands, as the exact runner does.
  0026: the scalar fallbacks (OPMULA/OPMSUB) use fp:: too.
  With **all 27 recorded programs compiled: check mode 52.1M stretches, 0 differ; frame 4500 bit-identical.**
  RTX: **18.54 / 18.62 ms/frame, VU0 6.69 / 6.75 ms/frame** (exact 0015: 24.87 / 12.42).
  PS2_VU0_COMPILED stays default-off for now: it needs the user's own recording plus a build-time generate step, so the default can't hold for a fresh build.
  VU0 now gets about 173k compiled calls per frame at about 6 pairs each, so the per-call overhead (exits at slice budget and spin heads) is the next cost.
- 0028: compiled calls run to the slice budget instead of stopping at the 16-pair spin chunk (PS2_VU0_LONGRUN=0 restores the old limit).
  Still check-clean and bit-identical; about 61.5k calls per frame at about 7.4 pairs each, and only about 600 exact pairs per frame remain.
- 0029/0030 (diagnostics): under PS2_VU1_PROF, the time inside compiled code (about 3.0 ms/frame), the step_pcspin time (about 4.4 ms),
  and compiled vs exact pairs.
- 0031: flags() builds the MAC bits for all four lanes at once (same bits; tested on 20M random cases). Compiled code 3.14 → 2.96 ms/frame.
- **Measurement note:** PS2_VU1_PROF's own timers (two steady_clock reads per VU0 slice, about 94k slices per frame) add about 2.5–3.5 ms/frame.
  Timed with the profiler off (PS2_VU1_PROF=99999,1; PS2_TIME as before), RTX frames 4400–4700:
  **compiled VU0 (all 27 programs) 15.96 / 16.05 ms/frame, frame 4500 bit-identical**. Exact runner with 0015, same settings: 21.95 ms/frame.
  With the profiler on, the same build is 18.6–18.8 ms/frame and VU0 6.7 ms/frame. The profiler-on numbers in the sections above all include that overhead.
- Check mode (PS2_VU0_CHECK=1) over frames 0–4710 of this capture: 52.1M (0027) / 45.9M (0028) compiled stretches, 0 differ.
- PS2_VU0_COMPILED stays default-off for now. The compiled programs exist only after a build-time generate step from the user's own PS2_VU0_RECORD capture,
  and check mode has covered only this one capture. Proposed default rule: on whenever compiled programs are registered, with PS2_VU0_COMPILED=0 to turn it off.
- Second check window: cold boot to frame 7800, frames 4710–7800 past the recorded window, with VU0 programs that are not in the recording running exact.
  333.8M compiled stretches compared, 0 differ.
- 0032: **PS2_VU0_COMPILED is on by default.** It only acts when compiled programs are registered; PS2_VU0_COMPILED=0 turns it off.
  RTX with no env, profiler off: 16.04 ms/frame, frame 4500 identical. PS2_VU0_COMPILED=0, profiler on: 24.70 ms/frame, identical.

### Steam Machine re-measure (13:08–13:11 PST)
WSL build of 0001–0031 (scripts/gaming-desktop/wslsync.sh; 0032's default is not in this binary, so the runs pass PS2_VU0_COMPILED=1),
27 VU0 programs compiled at build time from the private recording. ps2run sha1 7456281b…, with the old binary kept as ps2run.prev. Libs unchanged.
smrun.sh (extra env now comes last, so PS2_VU1_PROF=99999,1 turns the profiler off), cold boot, frames 4400–4700:

| Steam Machine run | ms/frame | fps |
|---|---|---|
| compiled VU0, profiler off (sm3a) | **13.78** | 72.6 |
| compiled VU0, profiler off (sm3b) | **13.85** | 72.2 |
| compiled VU0, profiler on (sm3p) | 16.81 (VU0 6.20 ms/frame) | 59.5 |
| exact VU0, profiler off (sm3x) | 18.84 | 53.1 |
| Milestone 1 (0001–0005), profiler on (sm1) | 21.23 | 47.1 |

GPU: `AMD Steam Machine (RADV NAVI33) (Mesa 26.2.0-devel (git-5c65d4fc31))`. Frame 4500 is identical across sm3a/sm3b/sm3p/sm3x, so compiled and exact VU0 agree on the Steam Machine too.
Against the RTX frame, 49% of pixels differ, by 3.8 levels on average; 5% differ by more than 8 levels, mostly in the noisy crowd texture. It looks the same side by side.
That is the RADV-vs-RTX (Windows build) raster difference and is not VU0-related. This is under the 16.7 ms (60 fps) target.

## Phase 3(c): save states (done)
- `winstate.ps1` saves a state during a cold boot, or resumes it with the same inputs converted to snapshot-relative frames.
  RTX, all with compiled VU0, frames 4400–4700:

| Run | ms/frame | VU1 calls in window | Frame 4500 vs cold boot |
|---|---|---|---|
| cold boot | 18.76–18.83 | 430,025 (51 programs) | (reference) |
| resumed from 3600 | 18.73 | 430,025 | bit-identical |
| resumed from 4300 | 18.65 | 430,025 | bit-identical |
| resumed from 4400 | 18.69 (after 0033) | 430,025 | bit-identical |

  VU1, VIF1, GIF, XGKICK, GS and VU0 state (including the compiled-VU0 path) survive a save and resume. The first VU1 call lands at frame 3732 both ways.
  An old 0001–0005 `newgame.state` (frame 3600), loaded by today's WSL build, also gives 49,636 VU1 calls over 3700–4000 with the first at 3732.
- **The zero-VU1 puzzle came from the inputs.** After `--load-state`, main.cpp counts `--press` frames on from the snapshot, but b2prof.sh passed absolute frames (3700…).
  Its STARTs landed at 7300+, so the intro movie was never skipped. The window then timed the pre-rendered FMV, which is IPU-decoded and letterboxed:
  zero VU1 calls at about 5.5–6 ms/frame. A cold boot with no STARTs after 3600 does exactly the same: 5.54 ms/frame, no VU1 calls, and frame 4650 is identical to the resumed run.
  b2prof.sh now subtracts the snapshot frame.
- 0033: PS2_TIME started only on the exact frame FROM, so a resume at FROM never started its clock (it printed 794219.80 ms/frame).
  It now starts at the first frame inside the window.

## Phase 3(d): QoL (in progress)
- 0034: playable window build.
  - Windows window build: SDL2 VC package, SDL_MAIN_HANDLED, Win32 WebGPU surface (`scripts/gaming-desktop/winwindow.ps1`).
  - WebGPU present mode is FIFO (vsync) by default; `PS2_VSYNC=0` brings back immediate/mailbox.
  - `PS2_PAD=modern` gives a trigger layout: RT = R1 fire, LT = L2 aim/look, RB = R2 quick switch, LB = L1 jump.
  - Upstream already had the SDL GameController → DualShock 2 mapping, keyboard, rumble, F11 and audio-clock pacing.
- 0035: `PS2_FPS_LOG=1` writes the window-title stats to stderr every 5 s.
- Gaming-Desktop (RTX), `--window` with the cold-boot inputs: presents through WebGPU in a real Win32 window, FIFO vsync.
  58–59 fps through boot and menus and 59.0 fps in the level, with one dip to 40 fps at the level load (frame ~4430). 4710 frames in 86 s.
- WSL Linux build 0001–0035 (`wslsync.sh`, ps2run sha1 1095eea7…): `--window` runs paced at 60.1–60.6 fps. WSL has no display, so this used SDL's offscreen
  driver and the SDL presenter. On the Steam Machine the same binary presents through WebGPU on gamescope's X11/Wayland surface (not tried there yet).
- `scripts/steam-machine/deadlocked.sh`: launcher for a Steam non-Steam shortcut (fullscreen, saves/ and logs/ next to it, refuses a second copy).
  `docs/PLAY.md` has setup, controls, the modern layout and a Steam Input template suggestion.
- Deadlocked's native default control mode, Lock-Strafe, is already twin-stick (right stick aims and turns the camera, R1/Circle fire), so the modern mode is a pad remap, not a game patch.
- Steam Machine staged (file copy only, not launched): `~/deadlocked-test/ps2run` = 1095eea7… plus `deadlocked.sh`. The previous M3 binary is kept as `ps2run.m3`.
  `ldd` resolves everything (only SDL2 comes from lib/). An empty saves/ gets a new unformatted card on first boot.
- 0036: texture packs (item 3).
  - How it hashes: each 8 KB VRAM page keeps the hash of the last host upload into it, and drawing into a page clears it. A texture's key mixes its page hashes, format, size and (for 4/8-bit textures) the palette load's key.
  - Replacing: a matching same-size PNG goes in through the decode buffer. The decode pass copies its texels in place of the GS decode, and that texture is decoded even when the batch is small.
  - `PS2_TEX_DUMP=DIR` reads back the decoded texels after the submit and writes PNGs, each key once.
  - The PNG writer and inflate are our own (texpack.hpp). No libraries are needed.
- Gaming-Desktop (cold boot, `PS2_TIME` 4250–4550, profiler off):
  - Pre-0036: 27.27 ms/frame. 0036 with the hook off: 27.21. Replace on (2 PNGs): 27.21. Dump on: 27.52.
  - Frame 4500 matches the reference (sha1 6C632577DC…) with the hook off, in dump mode, and with replacements loaded. The tinted textures aren't on screen at that frame.
  - The dump wrote 83 PNGs. A cyan-tinted font showed at frame 450 (title credits), and a green-tinted emblem showed at frame 4050 (level fly-in). Screenshots are kept privately outside the repo.
- Linux build 0001–0036 (WSL, ps2run sha1 4fbad65d…):
  - A dump-mode smoke test (600 frames, llvmpipe) produced the same font key `102f29161cb78cfe` as Windows, so keys are the same across platforms.
  - Staged on the Steam Machine as `~/deadlocked-test/ps2run`, with the previous one kept as `ps2run.qol1` (1095eea7…). Not launched.
  - There's no `textures/` folder there, so the hook is off.
- PCSX2 naming isn't reusable as it stands: its keys are XXH3 over GS memory blocks in its own unswizzle order, plus CLUT and TEX0 bits. See docs/PLAY.md.
- Known limit: the same art loaded into different pages or in a different order gets a different key. The in-level HUD font has its own key, separate from the title-screen font.
- Higher-resolution packs would need:
  - Replacement textures of their own (a texture array or atlas, plus a per-setup scale), not the native-size decoded buffer.
  - The raster shader to take UVs at the replacement's resolution and filter it. It samples point/bilinear in texel units of `1 << tw` today.
  - Alpha/test and CLAMP region modes rescaled.
  - Probably `PS2_SCALE` above 1 so the extra detail survives into the framebuffer.

## Phase 3 reopened (2026-12-06 15:50): Steam Machine playtest

- **Both Game Mode runs ended on `[ee] no translated code`** (0x00594458 at frame 5975, 0x00620708 in-level at frame 4726). The static translation only covers code the exploration runs reached. The launcher now sets `PS2_INTERP=1` (the interpreter runs unseen code) and appends each miss to `logs/misses.txt` for the next translation round.
- 0037: `PS2_FRAME_LOG=FILE` writes one line per frame: wall time, emulation work, present wait, pace wait, queued audio, present interval. `scripts/steam-machine/framestats.py` summarises it.
- **Pacing root cause:** the audio queue never filled past ~15 ms, so it never paced. Speed came from FIFO present backpressure (`post_present` waits at 2 queued), which tied game speed to the display:
  - slow motion when a present missed a vblank or the compositor throttled (20 Hz on the Steam Machine with its TV off);
  - too fast on a display running above 60 Hz.
- 0038 fixes the pacing:
  - The emulation now runs on its own 59.94 Hz clock, with at most 2 frames of catch-up and no speed-up burst after a stall.
  - Mailbox present is used when the surface offers it (it does on the Steam Machine), and the render thread skips presents that a newer one has replaced.
  - `PS2_VSYNC=fifo` restores FIFO.
- **The real gameplay cost is higher than the old benchmark.** In-level emulation work is ~20 ms/frame on the Steam Machine (p50 17.5, p95 29) during scripted play, against 13.8 ms headless. The old 4400–4700 window was mostly the pause menu (START every 200 frames).
- Texture and culling checks so far:
  - Software GS (`PS2_GS=sw`) draws the same pink band and noisy pipe/crowd textures as the GPU GS, so those come from upstream of the GS backend, not from 0036.
  - With no `PS2_TEX_DIR` or `PS2_TEX_DUMP`, the 0036 hook is off (`texhook::on` stays false).
  - Compiled VU0 and the interpreter give identical counters and frames over 9000 frames of scripted play.
