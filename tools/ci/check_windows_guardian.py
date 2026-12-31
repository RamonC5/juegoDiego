"""Validate the self-contained Windows x64 game (no editor, sidecar PCK or sources)."""
from pathlib import Path
import argparse
import hashlib
import json
import struct


def inspect(exe: Path) -> dict:
    size = exe.stat().st_size
    with exe.open('rb') as f:
        def read(off, n):
            if off < 0 or off + n > size:
                raise ValueError(f'Outside executable: {off}+{n}/{size}')
            f.seek(off)
            b = f.read(n)
            if len(b) != n:
                raise ValueError('Truncated file')
            return b
        if read(0, 2) != b'MZ': raise ValueError('Not a DOS/PE executable')
        pe, = struct.unpack('<I', read(60, 4))
        if read(pe, 4) != b'PE\x00\x00': raise ValueError('Not a PE executable')
        machine, count = struct.unpack('<HH', read(pe+4, 4))
        if machine != 0x8664 or not 1 <= count <= 96: raise ValueError('Not Windows x64')
        optional, = struct.unpack('<H', read(pe+20, 2))
        if read(pe+24, 2) != b'\x0b\x02': raise ValueError('Not a PE32+ image')
        for i in range(count):
            sec = read(pe+24+optional+i*40, 40)
            if sec[:8].rstrip(b'\x00') != b'pck': continue
            n, pos = struct.unpack_from('<II', sec, 16)
            # Godot aligns embedded packs, so the first header may follow padding.
            if pos <= 0 or n < 1000 or pos+n > size: raise ValueError('Truncated embedded PCK')
            start = read(pos, 64).find(b'GDPC')
            if start < 0: raise ValueError('Embedded PCK without GDPC header')
            version, major, minor = struct.unpack('<III', read(pos+start+4, 12))
            if major!=4 or version not in (2,3,4): raise ValueError(f'Unexpected PCK format {version}: {major}.{minor}')
            return {'filename':exe.name, 'arch':'x86_64', 'size':size, 'pck_offset':pos+start, 'pck_bytes':n-start, 'pck_version':version,'godot':f'{major}.{minor}'}
    raise ValueError('No embedded Godot PCK section')


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('exe',type=Path); p.add_argument('--manifest',type=Path); p.add_argument('--commit'); p.add_argument('--run')
    args=p.parse_args(); result=inspect(args.exe)
    with args.exe.open('rb') as f: result['sha256']=hashlib.file_digest(f,'sha256').hexdigest() if hasattr(hashlib,'file_digest') else hashlib.sha256(f.read()).hexdigest()
    result.update(commit=args.commit,run=args.run)
    report=json.dumps(result, indent=2)+'\n'
    if args.manifest: args.manifest.write_text(report,encoding='utf-8')
    print(report,end='')

if __name__=='__main__': main()
