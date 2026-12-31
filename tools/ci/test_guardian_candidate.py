"""Exercise the candidate only: actual packaged selector/retry and eight authored fights."""
from pathlib import Path
import argparse
import os
import re
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
SUITES=[('test_nudor_infantil','NUDOR INFANTIL'),('test_corazan_infantil_v2','CORAZÁN INFANTIL V2'),('test_infantil_345','INFANTIL W3-W5'),('test_jefes_infantiles_678','INFANTIL 678'),('test_jefes_infantiles_integracion','V2 INTEGRACIÓN: 24 arenas')]
REGRESSIONS=[
    ('test_title_v2','PORTADA V2'),('test_title_v3','PORTADA V3/V4'),('test_entrance','ENTRADA:'),('test_tuti_objectives','OBJETIVOS'),
    ('test_phase_cards','TARJETAS DE FASE'),('test_entry_responsive_v3','ENTRADA RESPONSIVA V3'),
    ('test_guardian_collection_ids','COLECCIÓN GUARDIANES V2'),('test_boss_pose','POSES DE GUARDIANES'),('test_campaign_guardians','GUARDIANES:'),
    ('test_tuti_story','RESCATE DE TUTI'),('test_guardian_touch_readability','LECTURA TÁCTIL GUARDIANES'),
    ('test_hud_guardian_infantil','HUD INFANTIL'),('test_guardian_retry_heart','AYUDA INFANTIL'),
    ('test_guardian_arsenal_ui','ARSENAL UI'),('test_guardian_stride','ZANCADA'),
    ('test_enemy_motion','RESULTADO ANIMACIÓN'),('test_arsenal_tematico','ARSENAL TEMÁTICO'),
    ('test_guardian_outer_edges_v3','BORDES V3'),('test_guardian_refuerzos_v3','REFUERZOS V3'),
    ('test_nudor_reto_v3','NUDOR BORDES V3'),('test_corazan_conchas_v3','CORAZÁN CONCHAS V3'),
    ('test_early_guardian_routes_v3','RUTAS V3 W3-W5'),('test_reto_tardios_v3','RETO TARDÍO V3'),
    ('test_reto_tardios_lanzamiento_v3','LANZAMIENTO TARDÍO V3'),
    ('test_tuti_copy_v4','COPIA TUTI V4'),
    ('test_prologue_tuti_dialogue_v3','DIÁLOGO TUTI V3'),('test_prologue_capture','CAPTURA DE TUTI'),
    ('test_prologue_tuti_walk','MARCHA TUTI'),('test_prologue_marker','INDICADOR DEL PRÓLOGO'),
    ('test_prologue_selector','SELECTOR MUNDO 0'),('test_tuti_prologue','MUNDO 0:'),
    ('test_prologo_faroles_v4_integracion','V4 INTEGRACION:')]



def run(engine,rate,output,pack,suites):
    output.mkdir(parents=True,exist_ok=True)
    errors=[]
    for name, summary in suites:
        packed = pack and name in (SUITES[-1][0], 'test_prologue_tuti_dialogue_v3', 'test_prologo_faroles_v4_integracion')
        with tempfile.TemporaryDirectory(prefix='guardian-profile-') as tmp:
            profile=Path(tmp).resolve(); cwd=profile if packed else ROOT
            env=dict(os.environ,XDG_DATA_HOME=str(profile),JEFES_QA_PROFILE=str(profile),LC_ALL='C.UTF-8',NUDOR_RATE=str(rate))
            if rate==30: env.update(NUDOR_COMPACT='1',CORAZAN_COMPACT='1')
            else: env.pop("NUDOR_COMPACT",None)
            if os.name=='nt': env.update(APPDATA=str(profile),LOCALAPPDATA=str(profile))
            cmd=[str(engine),'--headless','--fixed-fps',str(rate),'--resolution','640x360' if rate==30 else '1280x720']
            if packed: cmd+=['--main-pack',str(pack)]
            else: cmd+=['--path',str(ROOT)]
            cmd+=['--script',str(ROOT/'tools/tests'/f'{name}.gd'),'--']
            if name=='test_corazan_infantil_v2': cmd+=[f'--hz={rate}']+(['--dos-pulgares'] if rate==30 else [])
            if name=='test_corazan_conchas_v3': cmd+=[f'--hz={rate}']
            if name in ('test_prologue_capture','test_tuti_prologue','test_prologo_faroles_v4_integracion'): cmd+=[f'--hz={rate}']
            if name=='test_prologo_faroles_v4_integracion': env.update(SUPER_DIEGO_QA_V4_PROFILE=str(profile),XDG_DATA_HOME=str(profile/'data'),XDG_CONFIG_HOME=str(profile/'config'))
            if name=='test_prologue_capture' and rate==30: env['SUPER_DIEGO_CAPTURE_ASPECT']='mobile'
            if name in ('test_infantil_345','test_early_guardian_routes_v3') and rate==30: cmd+=['--physics30','--compact','--mirror']
            if name=='test_jefes_infantiles_678' and rate==30: cmd+=['--compact']
            if name in ('test_tuti_copy_v4','test_jefes_infantiles_678','test_jefes_infantiles_integracion','test_tuti_story','test_arsenal_tematico','test_guardian_outer_edges_v3','test_guardian_refuerzos_v3','test_reto_tardios_v3','test_reto_tardios_lanzamiento_v3'): cmd+=[f'--ticks={rate}']
            print(' '.join(cmd),flush=True)
            log=output/f'{name}-{rate}Hz.log'
            with log.open('wb') as f: result=subprocess.run(cmd,cwd=cwd,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=420)
            message=log.read_text(encoding='utf-8',errors='replace')
            print('\n'.join(message.splitlines()[-8:]),flush=True)
            if result.returncode or summary not in message or re.search(r'(?m)^\s*(SCRIPT ERROR|ERROR):',message):
                errors.append(f'{name} {rate} Hz => {result.returncode}; see {log}')
                # Give the CI footer actionable assertion errors from earlier frames.
                # Do not dump the environment or the unfiltered whole log.
                diagnostics=[line for line in message.splitlines() if re.match(r'^\s*(FALLO|SCRIPT ERROR|ERROR:)',line)]
                for line in diagnostics[:25]: print(f'[{name}] {line}',flush=True)
    if errors: raise RuntimeError('\n'.join(errors))


def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--godot',required=True,type=Path); p.add_argument('--hz',required=True,choices=[30,60],type=int); p.add_argument('--evidence',required=True,type=Path); p.add_argument('--pack',type=Path); p.add_argument('--only-package',action='store_true'); p.add_argument('--regressions-only',action='store_true'); a=p.parse_args()
    if a.only_package and not a.pack: p.error('--only-package requires --pack')
    run(a.godot.resolve(),a.hz,a.evidence.resolve(),a.pack.resolve() if a.pack else None,SUITES[-1:] if a.only_package else REGRESSIONS if a.regressions_only else SUITES+REGRESSIONS)

if __name__=='__main__': main()
