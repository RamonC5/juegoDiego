#!/usr/bin/env python3
"""Genera perfiles de autoría de viaje desde regiones y anclajes reales.

No modifica niveles. La vista usa, además, geometría efectiva del árbol
instanciado por ForestStage para perfilar el corredor en cada zona.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORLDS = ROOT / "game/data/worlds"
PACING = json.loads((WORLDS / "route_pacing.json").read_text())
MODES = [
    "forest", "coral", "ruins", "ice", "crystal", "swamp", "sky", "volcano"
]
def coords(value):
    return [list(map(float, p)) for p in re.findall(r"Vector2\((-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)\)", value)]
def field(text, key):
    line = re.search(rf"^{key}\s*=\s*(.*)$", text, re.M)
    return line.group(1) if line else ""
def project(x, bands):
    return round(x - sum(remove * min(max((x-a)/(b-a), 0), 1) for a,b,remove in bands if x>a), 5)
def build():
    profiles={}
    for world in range(1,9):
        for phase in range(1,4):
            id=f"world_{world:02d}_level_{phase:02d}"
            text=(WORLDS / f"world_{world:02d}" / f"level_{phase:02d}.tres").read_text()
            bands=PACING[id]
            def relocate(at):
                return [project(at[0],bands),at[1]]
            spawn=relocate((coords(field(text,"spawn")) or [[180,600]])[0])
            goal=relocate(coords(field(text,"goal"))[0])
            checks=list(map(relocate,coords(field(text,"checkpoints"))))
            assert len(checks)==3
            # Replica el selector de faroles efectivos (no elige por porcentaje del HUD).
            second=2 if (checks[2][0]-spawn[0])/(goal[0]-spawn[0])<=0.84 else 1
            rest=[checks[0],checks[second]]
            points=list(map(relocate,coords(field(text,"region_starts"))))
            names=json.loads(field(text,"region_names").split("](",1)[1][:-1])
            assert len(points)==len(names)
            # Cortes de autoría y anclajes reales; un corte que cae dentro de una
            # banda omitida puede coincidir con otro y no crea una zona ficticia.
            cuts=sorted(set([spawn[0],goal[0],*map(lambda p:p[0],rest),*[p[0] for p in points if spawn[0]<p[0]<goal[0]]]))
            rows=[]
            for i,(left,right) in enumerate(zip(cuts,cuts[1:])):
                middle=(left+right)/2
                region=max(index for index,p in enumerate(points) if p[0]<=middle)
                section=sum(1 for p in rest if p[0]<=middle)
                rows.append(dict(id=i,region=region,name=names[region],bounds=[left,right],section=section,
                                 links=[k for k in (i-1,i+1) if 0<=k<len(cuts)-1]))
            profiles[id]=dict(level_id=id,route_mode=MODES[world-1],anchors=[spawn,*rest,goal],
                              checkpoint_source_indices=[0,second],segments=rows)
    return {"schema":1,"profiles":profiles}
if __name__=="__main__":
    profiles=build()["profiles"]
    check="--check" in __import__("sys").argv
    for level_id,profile in profiles.items():
        world=level_id[:8]
        phase=level_id[-2:]
        path=WORLDS / world / f"journey_progress_{phase}.json"
        payload=json.dumps({"schema":1,**profile},ensure_ascii=False,separators=(",",":"))+"\n"
        if check:
            if not path.exists() or path.read_text()!=payload:
                raise SystemExit(f"Perfil de viaje desactualizado: {path}")
        else:
            path.write_text(payload)
    print("24 perfiles de recorrido coinciden con la autoría y compactación" if check else "24 perfiles escritos, uno por fase")
