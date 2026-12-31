"""Measure eight actual GL windows. Separate processes avoid cached biomes distorting each other."""
from pathlib import Path
import argparse
import json
import os
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]

def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--godot',required=True,type=Path); p.add_argument('--size',required=True,choices=['640x360','1280x720']); p.add_argument('--out',required=True,type=Path); p.add_argument('--pack',type=Path); p.add_argument('--samples',default=120,type=int); a=p.parse_args()
    out=a.out.resolve(); out.mkdir(parents=True,exist_ok=True)
    records=[]; engine=a.godot.resolve()
    for world in range(1,9):
        with tempfile.TemporaryDirectory(prefix='guardian-render-') as name:
            path=Path(name); env=dict(os.environ,XDG_DATA_HOME=str(path),LP_NUM_THREADS='2')
            cmd=[str(engine),'--rendering-method','gl_compatibility','--audio-driver','Dummy','--resolution',a.size]
            cmd+=['--main-pack',str(a.pack.resolve())] if a.pack else ['--path',str(ROOT)]
            cmd+=['--script',str(ROOT/'tools/tests/medir_jefes_infantiles.gd'),'--',f'--output={out}',f'--world={world}',f'--samples={a.samples}']
            logfile=out/f'world-{world}-renderer.log'
            with logfile.open('wb') as log:
                r=subprocess.run(cmd,cwd=path if a.pack else ROOT,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=240)
            msg=logfile.read_text(encoding='utf-8',errors='replace')
            if r.returncode or 'RENDER GUARDIAN: 1 escenas, 0 errores' not in msg or 'SCRIPT ERROR:' in msg or '\nERROR:' in msg: raise RuntimeError(f'{world}: {r.returncode}; see {logfile}')
            result=json.loads((out/f'render-{world:02d}.json').read_text())
            rec=result['results'][0]; w,h=map(int,a.size.split('x'))
            assert rec['id']==f'world_{world:02d}_boss' and (rec['width'],rec['height'])==(w,h) and rec['n']==a.samples
            records.append(rec); print('Render:',rec,flush=True)
    result['results']=records; (out/'render.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print('RENDER GUARDIAN: 8 escenas')

if __name__=='__main__': main()
