"""Film short samples from the real, successful controllers; never a source of QA pass/fail.

Run under Xvfb or an actual display, with ffmpeg/ffprobe on PATH. The final video is
silent. No overlays, concept art or synthetic motion: pixels come from Godot frames.
"""
from pathlib import Path
import argparse
import os
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--godot',required=True,type=Path); p.add_argument('--out',required=True,type=Path); p.add_argument('--world',type=int); a=p.parse_args()
    out=a.out.resolve(); out.mkdir(parents=True,exist_ok=True); parts=[]
    suites={1:'test_nudor_infantil',2:'test_corazan_infantil_v2',3:'test_infantil_345',4:'test_infantil_345',5:'test_infantil_345',6:'test_jefes_infantiles_678',7:'test_jefes_infantiles_678',8:'test_jefes_infantiles_678'}
    for world,suite in suites.items():
        dest=out/f'{world:02d}.mp4'; parts.append(dest)
        if a.world and world!=a.world: continue
        with tempfile.TemporaryDirectory(prefix='guardian-film-') as name:
            path=Path(name); raw=path/'frames.avi'
            args={1:[],2:['--hz=30','--dos-pulgares'],3:['--physics30','--compact'],4:['--physics30','--compact'],5:['--physics30','--compact']}
            options=args.get(world,['--ticks=30','--compact'])+[f'--world={world}','--tier=1']
            env=dict(os.environ,XDG_DATA_HOME=str(path),NUDOR_COMPACT='1',NUDOR_RATE='30',CORAZAN_COMPACT='1',LC_ALL='C.UTF-8')
            cmd=[str(a.godot.resolve()),'--path',str(ROOT),'--resolution','640x360','--rendering-method','gl_compatibility','--fixed-fps','30','--write-movie',str(raw),'--quit-after','240','--script',str(ROOT/'tools/tests'/f'{suite}.gd'),'--',*options]
            with (out/f'world-{world}-capture.log').open('wb') as log:
                subprocess.run(cmd,env=env,stdout=log,stderr=subprocess.STDOUT,check=True,timeout=240)
            if raw.stat().st_size<16384: raise ValueError(f'No rendered AVI: {world}')
            subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-ss','2','-i',str(raw),'-t','5.5','-an','-vf','scale=640:360:force_original_aspect_ratio=decrease,pad=640:360:(ow-iw)/2:(oh-ih)/2,setsar=1','-c:v','libx264','-preset','veryfast','-crf','20','-pix_fmt','yuv420p',str(dest)],check=True)
            print('Recorded',world,dest.stat().st_size,flush=True)
    if a.world or not all(k.exists() for k in parts): return
    listing=out/'concat.txt'; listing.write_text(''.join(f"file '{k.name}'\n" for k in parts),encoding='utf-8')
    subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','concat','-safe','1','-i',str(listing),'-an','-c','copy','-movflags','+faststart',str(out/'super-diego-jefes-infantiles.mp4')],check=True)
if __name__=='__main__': main()
