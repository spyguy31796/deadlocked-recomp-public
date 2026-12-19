# deadlocked-recomp

Native Linux/SteamOS build work for **Ratchet: Deadlocked** (PS2, NTSC-U `SCUS-97465` v1.00, Redump 15053).
Phase 2 is a native spike that runs two tracks side by side:

- **B1:** build OpenRAC's `rac4-ntsc` port against the user's own disc. OpenRAC is cloned separately and pinned by commit, never vendored here.
- **B2:** apply the Lifeline toolchain (snuri00/ps2-web-recomp plus our patches) to Deadlocked.

Status and findings: [docs/STATUS.md](docs/STATUS.md). Phase 1: [research](docs/phase1-research.md), [proposal](docs/phase1-proposal.md).

## Rules
- This repo holds **no game data**: no ISO, ELF, extracted or decompiled-from-disc files, generated C/C++, builds, saves or texture packs.
  Those live in private build folders outside the repo (box: `/workspace/recomp-team/deadlocked/private/`;
  Gaming-Desktop: WSL `~/deadlocked/`).
- `tools/check_no_game_data.sh` runs as the pre-commit hook (`git config core.hooksPath hooks`). Run `--all` before every push.
- Upstream code is referenced by commit only. See [docs/UPSTREAMS.md](docs/UPSTREAMS.md) for each upstream's license.
