"""Generate conservative horizontal compaction bands on straight, unoccupied ground.

The source scenes remain the authoring baseline. No obstacle, platform trajectory,
checkpoint approach or secret footprint is scaled. Each retained band is linear, so
legacy collectible coordinates can be mapped to the shorter route and back.
"""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROFILE = ROOT / "game/data/worlds/route_pacing.json"
NUM = r"-?\d+(?:\.\d+)?"
VECTORS = re.compile(r"(Vector[234]|Rect2)\((" + NUM + r"(?:,\s*" + NUM + r")+?)\)")

# Preserve the already tested join at Playa del Resguardo. The new encounter at
# Paseo de las Conchas must not win the repeat score and disappear from the game.
AUTHORED_JOINS = {"world_02_level_03": (38260, 41065)}


def vectors(text):
    return [tuple(map(float, s.split(","))) for _, s in VECTORS.findall(text)]


def subtract(intervals, left, right):
    return [(lo, hi) for a, b in intervals
            for lo, hi in ((a, min(b, left)), (max(a, right), b)) if hi > lo]


def build():
    profiles = {}
    report = []
    for world in range(1, 9):
        for level in range(1, 4):
            ident = f"world_{world:02d}_level_{level:02d}"
            directory = ROOT / f"game/data/worlds/world_{world:02d}"
            source = (directory / f"level_{level:02d}.tres").read_text()
            metadata = json.loads((ROOT / "docs/niveles" / f"{ident}.json").read_text())
            low, high = map(sum, zip(*(s["minutos_estimados"] for s in metadata["segmentos"] if s["principal"])))
            goal = vectors(re.search(r"^goal = (.*)$", source, re.M)[1])[0][0]
            spawn_match = re.search(r"^spawn = (.*)$", source, re.M)
            spawn = vectors(spawn_match[1])[0][0] if spawn_match else 180
            rects = vectors(re.search(r"^ground_sections = (.*)$", source, re.M)[1])
            bands = [(max(spawn + 600, x + 240), min(goal - 240, x + w - 240))
                     for x, y, w, _ in rects if y == 600]
            def protect(left, right, padding):
                nonlocal bands
                bands = subtract(bands, left-padding, right+padding)

            structural = []
            sacred = []
            def retain(left, right, padding):
                sacred.append((left-padding,right+padding))
                protect(left,right,padding)
            def solid_feature(left,right,padding):
                structural.append((left-padding,right+padding))
                protect(left,right,padding)
            ignored_blocks = {"Gate07", "Ruta06Diana1", "Ruta06Diana2"} if ident == "world_01_level_01" else set()
            block_start = None
            skip_block = False
            for line in source.splitlines():
                if line.startswith("["):
                    block_start = None
                    skip_block = any(f'id="{bid}"' in line for bid in ignored_blocks)
                if skip_block:
                    continue
                if " = " not in line:
                    continue
                key, raw = line.split(" = ", 1)
                points = vectors(raw)
                if key == "start_position" and points:
                    block_start = points[0][0]
                elif key == "end_position" and points and block_start is not None:
                    left, right = sorted((block_start, points[0][0]))
                    solid_feature(left, right, 245)
                elif key in ("raised_platforms", "recovery_platforms", "bridge_rect", "recovery_bounds"):
                    for x, _, w, _ in points:
                        solid_feature(x, x+w, 40)
                elif key == "enemy_spawns":
                    for x, _, a, b in points:
                        solid_feature(min(x, a), max(x, b), 55)
                elif key == "vine_crossings":
                    for x, _ in points:
                        solid_feature(x, x+2100, 170)
                elif key in ("key_positions", "crystal_positions", "fragment_positions", "firefly_nest"):
                    for x, *_ in points:
                        retain(x,x,200)
                elif key in ("position", "target_position", "pine_position", "object_spawns", "spring_positions"):
                    for x, *_ in points:
                        solid_feature(x, x, 165)
                elif key in ("checkpoints", "checkpoint"):
                    for x, *_ in points:
                        retain(x, x, 330)
                elif key == "region_starts":
                    for x, *_ in points:
                        protect(x, x, 130)
                elif key in ("secret_grove", "canopy_secret"):
                    for x, *_ in points:
                        if x >= 0:
                            retain(x-1700, x+1700, 160)
            special = directory / f"secret_{level:02d}.json"
            if special.exists():
                x = json.loads(special.read_text())["x"]
                retain(x-300, x+1560, 90)
            # Keep each gate and its complete pair of stations together.
            groups = {}
            blocks = re.split(r"(?=^\[sub_resource)",source,flags=re.M)
            for block in blocks[1:]:
                head = block.split("\n",1)[0]
                bid = re.search(r'id="([^"]+)"',head)[1]
                nums=[]
                for line in block.splitlines()[1:]:
                    if line.startswith("["):
                        break
                    if line.startswith(("bridge_rect ", "target_position ", "pine_position ", "recovery_bounds ", "position ")):
                        for v in vectors(line):
                            nums.extend([v[0],v[0]+v[2]] if len(v)==4 else [v[0]])
                    if line.startswith("stations "):
                        for ref in re.findall(r'SubResource\("([^"]+)"\)',line):
                            nums.extend(groups[ref])
                groups[bid]=nums
                if nums and bid not in ignored_blocks:
                    solid_feature(min(nums),max(nums),38)
            regions = [p[0] for p in vectors(re.search(r"^region_starts = (.*)$",source,re.M)[1])]
            segments = [s for s in metadata["segmentos"] if s["principal"]]
            assert len(regions)==len(segments),(ident,len(regions),len(segments))
            candidates = []
            # Join a repeated interior section by matching two banks on the same
            # surface. A join may omit repeated features but may never split one.
            for index in range(2,len(regions)-1):
                if ignored_blocks and index != 7:
                    continue
                begin,end=regions[index:index+2]
                open_banks=[(max(begin-240,x+135),min(end+250,x+w-135))
                            for x,y,w,_ in rects if y==600 and x+w>begin-240 and x<end+250]
                open_banks=[(a,b) for a,b in open_banks if b>=a]
                samples=sorted({round(x) for a,b in open_banks for x in (a,b,*range(round(a),round(b),90))})
                for a in samples:
                    for b in samples:
                        if b-a < 1050 or a>begin+(end-begin)*.65 or b<begin+(end-begin)*.35 or any(a<hi and b>lo for lo,hi in sacred):
                            continue
                        if any(lo<a<hi or lo<b<hi for lo,hi in structural):
                            continue
                        enclosed = sum(a<=lo and hi<=b for lo,hi in structural)
                        if not enclosed:
                            continue
                        # Prefer removing repetitions to shaving only ground;
                        # use the authored interval as an estimate, not a timer.
                        span=(b-a)/(end-begin)
                        minutes=sum(segments[index]["minutos_estimados"])/2
                        estimated=60*minutes*span
                        candidates.append((abs(estimated-60)-min(enclosed,5)*0.45,round(a),round(b),index,estimated))
            if ident in AUTHORED_JOINS:
                join = AUTHORED_JOINS[ident]
                candidates = [candidate for candidate in candidates if candidate[1:3] == join]
                if not candidates:
                    raise ValueError(f"{ident}: el empalme de autoría {join} ya no es seguro")
            if candidates:
                _,a,b,index,estimated=min(candidates)
                selected=[[a,b,b-a]]
                if estimated<48:
                    second = [(abs(estimated+extra-60),c,d,other,extra)
                              for _,c,d,other,extra in candidates if (d+450<=a or b+450<=c) and other!=index]
                    if second and min(second)[0] < abs(estimated-60):
                        _,c,d,other,extra=min(second)
                        selected.append([c,d,d-c])
                        index=f"{index}+{other}"
                        estimated+=extra
                target=sum(s[2] for s in selected)
            else:
                index=None
                estimated=None
                selected=[]
                target=round((goal-spawn)/((low+high)/2))
                eligible = sorted(((round(a),round(b)) for a,b in bands if b-a>=180),key=lambda p:p[0])
                capacity = [int((b-a)*0.62) for a,b in eligible]
                remaining=min(target,sum(capacity))
                remaining_capacity=sum(capacity)
                for (a,b),cap in zip(eligible,capacity):
                    cut=round(remaining*cap/remaining_capacity) if remaining_capacity else 0
                    remaining-=cut
                    remaining_capacity-=cap
                    if cut>0:
                        selected.append([a,b,cut])
            selected.sort()
            for a,b,cut in selected:
                assert a<b and 0<cut<=b-a
            assert all(a2>=b1 for (_,b1,_),(a2,_,_) in zip(selected,selected[1:]))
            total = sum(s[2] for s in selected)
            assert total > 0, ident
            profiles[ident] = selected
            report.append((ident, low, high, int(goal), total, target, total/330, len(selected), index, estimated))
    return json.dumps(profiles, ensure_ascii=False, separators=(",",":"))+"\n",report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if the committed profile is stale")
    args = parser.parse_args()
    output, report = build()
    if args.check:
        if PROFILE.read_text()!=output:
            raise SystemExit("Perfil de ritmo desactualizado. Regenera con plan_route_pacing.py.")
    else:
        PROFILE.write_text(output)
    for ident, low, high, goal, cut, target, sprint, bands, index, estimated in report:
        print(f"{ident} {low:.2f}–{high:.2f} min; {cut}/{target} px de {goal}; {sprint:.1f} s carrera recta; {bands} bandas; sección {index}: {estimated}")


if __name__ == "__main__":
    main()
