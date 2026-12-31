"""Interleaved A/B from two imported checkouts using actual GL frames, not fixed FPS."""
from pathlib import Path
import argparse, json, os, statistics, subprocess, tempfile
ROOT=Path(__file__).resolve().parents[2]
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--base',required=True,type=Path)
    p.add_argument('--godot',required=True,type=Path)
    p.add_argument('--out',required=True,type=Path)
    p.add_argument('--samples',type=int,default=60)
    a=p.parse_args()
    output=a.out.resolve();output.mkdir(parents=True,exist_ok=True)
    data=[]
    for size in ('640x360','1280x720'):
        for world in range(1,9):
            order=('base','candidate') if world%2 else ('candidate','base')
            for label in order:
                project=a.base.resolve() if label=='base' else ROOT
                with tempfile.TemporaryDirectory(prefix='guardian-v3-render-') as name:
                    tmp=Path(name)
                    env=dict(os.environ,XDG_DATA_HOME=str(tmp/'data'),XDG_CONFIG_HOME=str(tmp/'config'),XDG_CACHE_HOME=str(tmp/'cache'),LP_NUM_THREADS='2')
                    cmd=[str(a.godot.resolve()),'--rendering-method','gl_compatibility','--audio-driver','Dummy','--resolution',size,'--path',str(project),'--script',str(ROOT/'tools/tests/medir_jefes_infantiles.gd'),'--',f'--output={tmp}',f'--world={world}',f'--samples={a.samples}']
                    log=output/f'{size}-{world:02d}-{label}.log'
                    with log.open('wb') as f:
                        r=subprocess.run(cmd,cwd=project,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=180)
                    msg=log.read_text(encoding='utf-8',errors='replace')
                    if r.returncode or 'RENDER GUARDIAN: 1 escenas, 0 errores' not in msg or '\nSCRIPT ERROR:' in msg or '\nERROR:' in msg:
                        raise RuntimeError(f'{size} / {world} / {label}: {r.returncode}; see {log}')
                    record=json.loads((tmp/f'render-{world:02d}.json').read_text())
                    result=record['results'][0]
                    assert result['n']==a.samples and f"{result['width']}x{result['height']}"==size
                    data.append(dict(label=label,size=size,driver=record['driver'],**result))
                    print(label,size,world,result['mean_fps'],result['p95_ms'],result.get('static_memory_bytes'),flush=True)
    report={'samples_per_run':a.samples,'frames':sum(x['n'] for x in data),'engine':'4.7.2','profiles':data,'notes':'Software GL: initial combat, no fixed FPS; does not certify physical Android or all attack states.'}
    (output/'comparativa.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
    for size in ('640x360','1280x720'):
        pairs=[(next(x for x in data if x['size']==size and x['id']==f'world_{w:02d}_boss' and x['label']=='base'),next(x for x in data if x['size']==size and x['id']==f'world_{w:02d}_boss' and x['label']=='candidate')) for w in range(1,9)]
        print(size,'median fps delta %',statistics.median((c['mean_fps']/b['mean_fps']-1)*100 for b,c in pairs),flush=True)
if __name__=='__main__':main()
