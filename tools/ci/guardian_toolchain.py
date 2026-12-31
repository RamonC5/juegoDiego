"""Install the exact, digest-checked Godot release for this branch's QA jobs."""
from pathlib import Path
import argparse
import hashlib
import os
import platform
import re
import shutil
import subprocess
import zipfile

ROOT=Path(__file__).resolve().parents[2]

def fetch(version,dest,name,slug,digest_path,algorithm):
    expected, expected_name = digest_path.read_text().split()
    if name!=expected_name: raise ValueError(f'{name} does not match the recorded version')
    file=dest/name
    subprocess.run(['curl','--fail','--location','--silent','--show-error','--retry','3',f'https://downloads.godotengine.org/?version={version}&flavor=stable&slug={slug}','--output',str(file)],check=True)
    h=hashlib.new(algorithm)
    with file.open('rb') as src:
        while block:=src.read(4<<20): h.update(block)
    if h.hexdigest()!=expected: raise ValueError(f'Checksum failed: {name}')
    return file

def copy_member(archive,name,dest):
    with zipfile.ZipFile(archive) as z, z.open(name) as src, dest.open('wb') as out: shutil.copyfileobj(src,out)

def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('dest',type=Path); a=p.parse_args(); dest=a.dest.resolve(); dest.mkdir(parents=True,exist_ok=True)
    v=(ROOT/'.godot-version').read_text().strip(); assert re.fullmatch(r'\d+\.\d+\.\d+',v)
    win=platform.system()=='Windows'; slug='win64.exe.zip' if win else 'linux.x86_64.zip'; base='Godot_v'+v+'-stable_'; digest='godot-windows-x86_64.sha512' if win else 'godot-linux-x86_64.sha512'
    archive=fetch(v,dest,base+slug,slug,ROOT/'tools'/digest,'sha512')
    if win:
        executable=base+'win64_console.exe'
        copy_member(archive,executable,dest/executable)
        copy_member(archive,base+'win64.exe',dest/(base+'win64.exe'))
        tpl=fetch(v,dest,base+'export_templates.tpz','export_templates.tpz',ROOT/'tools/godot-export-templates.sha256','sha256')
        target=Path(os.environ['APPDATA'])/'Godot'/'export_templates'/f'{v}.stable'; target.mkdir(parents=True,exist_ok=True)
        for f in ('windows_release_x86_64.exe','windows_release_x86_64_console.exe','version.txt'): copy_member(tpl,'templates/'+f,target/f)
    else:
        executable=base+'linux.x86_64'; copy_member(archive,executable,dest/executable); (dest/executable).chmod(0o755)
    with Path(os.environ['GITHUB_ENV']).open('a',encoding='utf-8') as env: env.write(f'GODOT_BIN={dest/executable}\n')

if __name__=='__main__': main()
