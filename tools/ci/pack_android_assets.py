"""Mount the actual Godot resources from the APK in an isolated CLI smoke run."""
from pathlib import Path
from zipfile import ZIP_STORED, ZipFile
import argparse


def pack_assets(apk: Path, output: Path) -> None:
    with ZipFile(apk) as source, ZipFile(output, 'w', compression=ZIP_STORED) as target:
        names = set()
        for entry in source.infolist():
            if not entry.filename.startswith('assets/') or entry.is_dir():
                continue
            name = entry.filename.removeprefix('assets/')
            if not name or name in names:
                raise ValueError(f'Invalid duplicate APK resource: {name}')
            names.add(name)
            target.writestr(name, source.read(entry))
        if 'project.binary' not in names:
            raise ValueError('APK has no exported Godot project.binary')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apk', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    pack_assets(args.apk, args.output)
