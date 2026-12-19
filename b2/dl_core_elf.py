#!/usr/bin/env python3
"""B2: prepare Deadlocked's unpacked game image for ps2-web-recomp.

The boot program SCUS_974.65 is a small loader around one compressed image. The
image is unpacked and split into a plain ELF by rac4-decomp's own tooling
(tools/setup_asm.sh -> baserom/SCUS_974.65.elf, one LOAD segment per section).
We never ship that ELF; this script only rewrites program-header flags in a
private copy so that ps2-web-recomp translates the right parts:

  * .vutext (VU microcode, 0x100080) is not MIPS: drop PF_X so the EE
    recompiler does not decode it.
  * the level-code area is overwritten by a different overlay per level
    (47 of them): drop PF_X on the resident .text and declare the whole area a
    code *window* in windows.txt, so ps2-web-recomp captures one module per
    overlay image during its exploring runs (scripts/windows.py --extra).

  dl_core_elf.py <split.elf> <out core.elf> <out windows.txt>

Reads and writes only local files given on the command line.
"""
import struct
import sys

PF_X = 1
VUTEXT = 0x00100080
LEVEL_TEXT = 0x003F1000
# Level overlays' .text starts between 0x3A1580 and 0x4EEF00 and runs 2.6-3.1 MB
# (rac4-decomp docs/build/overlays.md). One window covers every placement.
WINDOW_BASE = 0x003A0000
WINDOW_END = 0x00800000


def main() -> None:
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    src, out, win = sys.argv[1:]
    elf = bytearray(open(src, 'rb').read())
    assert elf[:4] == b'\x7fELF' and elf[4] == 1 and elf[5] == 1, 'expects a 32-bit LE ELF'
    phoff, = struct.unpack_from('<I', elf, 28)
    phentsize, phnum = struct.unpack_from('<HH', elf, 42)
    changed = []
    for i in range(phnum):
        at = phoff + i * phentsize
        p_type, _, vaddr, _, filesz, memsz, flags, _ = struct.unpack_from('<8I', elf, at)
        if p_type == 1 and vaddr in (VUTEXT, LEVEL_TEXT) and flags & PF_X:
            struct.pack_into('<I', elf, at + 24, flags & ~PF_X)
            changed.append('%08x' % vaddr)
    if len(changed) != 2:
        sys.exit('unexpected segment layout (changed %s); is this the rac4-decomp split of SCUS_974.65 v1.00?' % changed)
    open(out, 'wb').write(elf)
    with open(win, 'w') as f:
        f.write('# Deadlocked level-code window (per-level overlays), base size in hex\n')
        f.write('%x %x\n' % (WINDOW_BASE, WINDOW_END - WINDOW_BASE))
    print('core.elf: cleared PF_X on', ', '.join(changed), '; window %x-%x' % (WINDOW_BASE, WINDOW_END))


if __name__ == '__main__':
    main()
