# Gaming-Desktop (WSL Ubuntu) scripts

These run as the normal user in WSL, in `~/deadlocked/` only. They make no sudo calls and change no Windows PATH, registry or VS settings.
The copies Gaming-Desktop runs live in `%USERPROFILE%\Deadlocked\scripts\`.

| Script | What it does |
|---|---|
| `envrc.sh` | Puts the user-level micromamba toolchain (`~/deadlocked/tools/env`: clang, cmake, ninja, SDL, Vulkan headers…) first on PATH |
| `env.sh` | Creates that toolchain (conda-forge) |
| `copyiso.sh` | Copies the user's own ISO into `~/deadlocked/private/disc.iso` (chmod 700 dir) and prints its SHA-1 |
| `clone.sh` | Clones OpenRAC (and the pinned rac4-decomp submodule) and ps2-web-recomp into `~/deadlocked/src`; extracts and hashes the boot ELF privately |
| `b1build.sh` | B1: links the private ISO into OpenRAC's `baserom/`, runs rac4-decomp `setup_asm.sh`, and builds `openrac-rac4-ntsc` |
| `b2port.sh` | B2: runs `b2/dl_core_elf.py` on the decomp's split ELF, then ps2-web-recomp `port.sh --native-only` |
| `b2run.sh` | B2: applies our patches (only when the patch set changed, tracked by `~/deadlocked/logs/applied.stamp`, to avoid a ~4 min rebuild), builds `ps2run`, runs headless |
| `b2level.sh` / `b2state.sh` | B2: menu path to a new game (saves the private new-game state) / resume from that state |
| `b2prof.sh FRAMES FROM` | B2: from the new-game state into the level, then `PS2_VU1_PROF` (patch 0005) and `PS2_TIME` over FROM..FROM+600; extra env such as `PS2_PROFILE` passes through (outputs private) |
| `b2cold.sh FRAMES FROM` | B2: cold boot through the menus (no state saved), START every 200 frames, `PS2_VU1_PROF` + `PS2_TIME` over FROM..FROM+300; log copied to `~/deadlocked/logs/b2run-$B2TAG.log` |
| `wintools.sh` | Downloads user-level Windows build tools into `%USERPROFILE%\Deadlocked\win\tools`: LLVM 19.1.7 (clang-cl, lld-link; installer unpacked with 7z, not installed) and wgpu-native v29.0.1.1 (the version `fetch_wgpu.sh` pins at d8a0a45) |
| `winbuild.ps1` | Builds a headless `ps2run.exe` on Windows (real GPU through wgpu-native/D3D12 or Vulkan) in `%USERPROFILE%\Deadlocked\win`: clones the pinned upstream, applies 0001–0005 plus `0006-windows-headless-build.patch` (kept in `scripts\winpatches\` on Gaming-Desktop so the WSL tree doesn't rebuild), reuses the WSL-generated C++. Uses VS Build Tools' vcvars64 for its own process only |
| `winvu.ps1` | Windows tree: re-applies only the `vu_micro.cpp` parts of 0004/0005 and relinks (seconds, no full rebuild) |
| `winapply.ps1 -Patch NAME` | Windows tree: applies one more patch from `scripts\patches` (skips it if already applied) and relinks |
| `winvu0gen.ps1 [-Rec DIR] [-Out DIR]` | Builds vurecomp (clang-cl, vcvars for this process only) and compiles the VU0 programs recorded with `PS2_VU0_RECORD` into C++. Copy `vu0_*.cpp` into the `PS2_GENERATED` folder and relink; run with `PS2_VU0_COMPILED=1`. Recordings and generated code contain game micro-code: keep them on the machine, never in git |
| `winrun.ps1 -Tag T [-Frames 4750] [-From 4400] [-Env 'K=V',...]` | Windows `ps2run.exe` cold boot on the real GPU, same presses as `b2cold.sh`; log `win\run-T.log`, frames `win\shots\T` (private) |
| `wslsync.sh` | WSL tree: puts the repo patch set (copied to `~/deadlocked/patches-sync`, without the Windows-only 0006) onto a clean d8a0a45 copy and rsyncs only changed files into the tree. Then it builds vurecomp, compiles the VU0 programs from the private recording (`VU0REC`, default `win\vu0rec`) into the `PS2_GENERATED` folder and relinks `ps2run`. The generated code stays private |
| `winstate.ps1 -Tag T -Mode save\|load [-SaveAt N] [-Frames F] [-From W] [-PressUntil P]` | Windows cold boot that saves a state at frame N (`win\states`, private), or resumes it with the same presses converted to snapshot-relative frames. Profiler and PS2_TIME run over absolute frames W..W+300 |
| `winwindow.ps1` | Windows tree: playable window build. Downloads the SDL2 2.32.10 VC package into `win\tools` (user level) if missing, reconfigures with `SDL2_DIR`, relinks `ps2run.exe` and copies `SDL2.dll` beside it. Run with `--window`/`--fullscreen` (needs patch 0034) |
| `wslvu.sh` | WSL tree: re-applies only the `vu_micro.cpp` parts of 0004/0005 and relinks (no full rebuild) |
