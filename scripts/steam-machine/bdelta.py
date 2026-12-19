#!/usr/bin/env python3
"""bdelta.py: block delta for copying a rebuilt ps2run in fewer pieces.
  hash FILE OUT            1 MiB block sha1 list of FILE
  pack NEW OLDHASHES OUT   blocks of NEW that differ from OLDHASHES (plus NEW's size and sha1), gzip
  apply OLD PACK OUT       rebuild NEW from OLD and PACK, verify its sha1
"""
import gzip, hashlib, struct, sys
B = 1 << 20

def blocks(d):
    return [hashlib.sha1(d[i:i + B]).hexdigest() for i in range(0, len(d), B)]

mode = sys.argv[1]
if mode == 'hash':
    open(sys.argv[3], 'w').write('\n'.join(blocks(open(sys.argv[2], 'rb').read())))
elif mode == 'pack':
    new = open(sys.argv[2], 'rb').read()
    old = open(sys.argv[3]).read().split()
    out = [struct.pack('<Q', len(new)), hashlib.sha1(new).digest()]
    n = 0
    for i, h in enumerate(blocks(new)):
        if i >= len(old) or old[i] != h:
            chunk = new[i * B:(i + 1) * B]
            out += [struct.pack('<II', i, len(chunk)), chunk]
            n += 1
    with gzip.open(sys.argv[4], 'wb', 6) as f:
        f.write(b''.join(out))
    print(f'{n} of {len(blocks(new))} blocks differ; sha1 {hashlib.sha1(new).hexdigest()}')
elif mode == 'apply':
    old = open(sys.argv[2], 'rb').read()
    p = gzip.open(sys.argv[3], 'rb').read()
    size, = struct.unpack_from('<Q', p, 0)
    want = p[8:28]
    new = bytearray(old[:size].ljust(size, b'\0'))
    at = 28
    while at < len(p):
        i, n = struct.unpack_from('<II', p, at)
        at += 8
        new[i * B:i * B + n] = p[at:at + n]
        at += n
    if hashlib.sha1(new).digest() != want:
        sys.exit('sha1 mismatch')
    open(sys.argv[4], 'wb').write(new)
    print('ok', hashlib.sha1(new).hexdigest())
