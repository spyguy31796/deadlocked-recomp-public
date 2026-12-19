# Upstreams (cloned separately, never vendored)

| Upstream | Use | Pinned commit (Dec 6, 2026) | License |
|---|---|---|---|
| [OpenRAC/OpenRAC](https://github.com/OpenRAC/OpenRAC) | B1: native port `openrac-rac4-ntsc`, extractor | `ccc58d8f614a8da75cd99422e191dbf19b89622e` | GPL-3.0-or-later (port, launcher, tools); SDK and extractor MIT (its LICENSE.md) |
| [OpenRAC/rac4-decomp](https://github.com/OpenRAC/rac4-decomp) | B1 source; B2 uses its `tools/setup_asm.sh` to unpack and split the packed boot image | `4a7372f50e345023672172c7e08a8cfba0f3170c` (OpenRAC's submodule pin) | **Ambiguous:** the repo's LICENSE file is GPL-3.0, but OpenRAC's LICENSE.md and game.json say MIT (© Lynder063). libgcc is GPL with the runtime exception; libm is newlib. Treat it as GPL-3.0 until the ambiguity is settled. Reconstructed game code belongs to its copyright holders. |
| [snuri00/ps2-web-recomp](https://github.com/snuri00/ps2-web-recomp) | B2: static recompiler and native runtime (the Lifeline toolchain) | `d8a0a452274447b8e1da984bba1a82f7716e3e8f` (HEAD); Lifeline pinned `1b48087` | MIT |

This is private use only. Nothing upstream-derived is in this repo except short config values and addresses we derived ourselves.
We make no upstream contact: no issues, PRs or comments.
