"""Diagnostic producer for V9 scope: never write repository fixtures automatically.

Capture both exact base 72fd006 and candidate with:
  CORAL_COMBAT_SCOPE_CAPTURE=/tmp/.../coral.json godot --headless --... test_coral_combat_scope.gd
  godot --headless --... probe_coral_v9_scope.gd -- /tmp/.../global-normalized.json
The producer verifies all historical hashes and invariant families and emits
two temporary JSON files for explicit human/agent review. It rejects protected
differences rather than making them pass. No automatic baseline updates.
"""
from collections import Counter
import json
from pathlib import Path
import sys

BASE = "72fd00616ccdef8354930c0565f606fa6b9ed0f3"
FILES = Path(__file__).parent / "fixtures"
LEVELS = [f"world_02_level_{n:02}" for n in range(1, 4)]
BOSS = "world_02_boss"
V9_HUNTERS = ({"sword":8},{"eel":5,"jelly":5,"sword":2},{"shark":4,"eel":2,"jelly":2,"sword":1})
SCOPE_REASONS = {
    "static_geometry_digest": "Costa V9 sustituye corredor submarino por relieve físico seco, canales y apoyos.",
    "static_platforms_digest": "Apoyos sobre rocas, madera, acantilados y desembarcos de V9.",
    "route_digest": "Secuencia mixta por fases; reanclaje de plataformas, estaciones y llaves al recorrido físico.",
    "optional_digest": "Los mismos identificadores persistentes se recolocan a cotas/hábitat de acceso real.",
    "fauna_digest": "Reasignación de las mismas especies al apoyo terrestre y bolsas reales de nado.",
    "unique_slots": "Índices redistribuidos por progreso y hábitat, manteniendo censo por especie.",
    "combat_profiles_digest": "Adaptadores de ataque de pinza y salto emergente, preparación reactiva y hábitat.",
    "bodies_digest": "Reordenación de las plazas: multiconjunto de anatomías, tamaños y pisotón idéntico.",
    "keys_digest": "Mismas llaves y X o posición aprobada; cota sobre recorrido físico V9.",
    "mission_digest": "Recolocación espacial documentada de faroles/claros; identidad de misión preservada.",
}
LOCAL_REASONS = {
    "hunters": "Cuota V9 de depredadores 8/12/9 para no aglomerar ataques tras acortar bahías; todas las especies especiales se conservan, hogar y límites físicos ajustados.",
    "shelters": "Remansos seguros reanclados en agua físicamente existente, cantidad preservada.",
    "water": "Volúmenes V9 de buceo real y rompientes/canales en alternancia; corrientes y pecios reanclados.",
    "passages": "Carriles y pasos de V8 se sustituyen por decisiones de subida/bajada en relieve mixto V9.",
    "keys": "Mismas tres llaves/slots; cota reanclada a trayectoria y apoyo reales.",
    "faroles": "Los dos faroles siguen siendo intermedios sin curación y los claros conservan sus IDs.",
    "enemy_slots": "Mismo censo y tallas V8; hogar, dominio e índice redistribuidos por hábitat.",
    "objects": "Mismas estaciones y arrojadizos; nueva cota y permiso acuático según soporte/agua.",
    "relief_spans": "Capítulos de relieve submarino conservados únicamente en enclaves de buceo; resto pasa a soporte emergido.",
}
BOSS_REASONS = {
    "start": "Corazán V9 comienza en apoyo emergido para entrar voluntariamente al agua.",
    "supplies": "Reanclar los tres objetos lanzables en apoyos secos; mismos IDs, sin coste.",
    "ground": "Arena mixta con suelo real y apoyos emergidos.",
    "static_geometry_digest": "Añadir plataformas de superficie y mecanismos submarinos de arena mixta; resto de jefes intocable.",
}
ID_REASONS = {
    "lights": "Dos faroles físicos intermedios, ajuste espacial explícito V9.",
    "rest": "Tres claros físicos conservados, ajuste espacial explícito V9.",
    "stations": "Reordenación espacial de los mismos IDs de arrojadizos.",
}

def read(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))

def _format(obj, level=0):
    """Readable named fields + compact numeric rows. Avoid massive blank indentation."""
    flat=json.dumps(obj,sort_keys=True,ensure_ascii=False,separators=(",",":"))
    if not isinstance(obj,(dict,list)) or not obj or (isinstance(obj,list) and len(flat)<=260):
        return flat
    pad="  "*level
    child=pad+"  "
    if isinstance(obj,dict):
        body=",\n".join(child+json.dumps(key,ensure_ascii=False)+": "+_format(value,level+1)
                         for key,value in sorted(obj.items()))
        return "{\n"+body+"\n"+pad+"}"
    body=",\n".join(child+_format(value,level+1) for value in obj)
    return "[\n"+body+"\n"+pad+"]"

def write(path, obj):
    Path(path).write_text(_format(obj)+"\n", encoding="utf-8")

def diff(before, after, reasons, context):
    assert set(before) == set(after), f"{context}: cambian campos"
    changes = {}
    for key in before:
        if before[key] != after[key]:
            assert key in reasons, f"{context}: diferencia protegida {key}"
            changes[key] = {"before":before[key],"after":after[key],"reason":reasons[key]}
    return changes

def census(rows):
    return Counter(row[0] for row in rows)

def anatomy(rows):
    return sorted(([row[1], *row[12:16]] for row in rows),key=lambda r: json.dumps(r,separators=(",",":")))

def wrecks(rows):
    return [wreck for pool in rows for wreck in pool[-1]]

def build(base_dir, candidate_dir, output_dir):
    base_dir, candidate_dir, output_dir = map(Path,(base_dir,candidate_dir,output_dir))
    assert output_dir.resolve().is_relative_to(Path("/tmp")), "El productor sólo escribe destinos temporales /tmp"
    output_dir.mkdir(parents=True,exist_ok=True)
    b = read(base_dir/"global-normalized.json")
    c = read(candidate_dir/"global-normalized.json")
    local_b = read(base_dir/"coral.json")["levels"]
    local_c = read(candidate_dir/"coral.json")["levels"]
    assert set(b)==set(c)==set(LEVELS+[BOSS])
    assert set(local_b)==set(local_c)==set(LEVELS)
    hist=read(FILES/"forest_fauna_v2_scope.json")
    port=read(FILES/"forest_fauna_v2_portones_delta.json")["adventures"]
    v8=read(FILES/"coral_relief_v8_global_delta.json")["levels"]
    v5text=read(FILES/"coral_combat_text_delta.json")["levels"]
    v8_local=read(FILES/"coral_relief_scope.json")["phases"]
    global_delta={"base":BASE,"reason":"Aventura mixta V9 aprobada 23/12 23:07 CET; deltas sólo W2, sin sustituir referencia histórica ni portones/V8.","levels":{}}
    local_delta={"base":BASE,"historical":"V5/V8 intactos, before captura Godot 4.7.2 exacta #439","levels":{}}
    for phase, level in enumerate(LEVELS,1):
        x,y=b[level],c[level]
        old=hist[level]
        expected = {key:v8[level]["scope"].get(key,{}).get("after",port[level]["scope"].get(key,old[key])) for key in old}
        assert x["snapshot"]==expected, f"{level}: la base de captura no coincide con V8/histórico"
        assert x["territory"]==v8[level]["territory_after"], f"{level}: territorio de referencia cambiado"
        assert x["gate"]==y["gate"]==port[level]["gate_geometry"], f"{level}: portón cambiado"
        assert x["manifest"]==y["manifest"]==v8_local[str(phase)]["collection_ids"], f"{level}: ID o tipo de colección alterado"
        assert len(y["manifest"])==[74,80,86][phase-1]
        assert anatomy(x["rows"])==anatomy(y["rows"]), f"{level}: cambia anatomía"
        assert Counter(x["identity"]["stations"])==Counter(y["identity"]["stations"]), f"{level}: cambian tipos de suministros"
        identity_changes=diff(x["identity"],y["identity"],ID_REASONS,level+" identidad")
        assert len(y["identity"]["lights"])==2 and len(y["identity"]["rest"])==3
        assert x["identity"]["key_identity"]==y["identity"]["key_identity"]
        global_changes=diff(x["snapshot"],y["snapshot"],SCOPE_REASONS,level+" global")
        if "mission_digest" in global_changes:
            assert set(identity_changes).intersection({"lights","rest"}), "Digest misión cambió sin traslado de claro/farol"
        assert set(x["text"])==set(y["text"]), f"{level}: cambian indices"
        texts={}
        for i, orig in x["text"].items():
            e=v5text[level][i]
            approved={"kind":e["kind"],**e["after"]}
            if i in v8[level]["text"]:
                approved={k:v8[level]["text"][i][k] for k in ("kind","warning","counter")}
            assert orig==approved, f"{level} #{i}: texto de captura base no coincide con V5/V8"
            if orig!=y["text"][i]:
                texts[i]={"before":orig,"after":y["text"][i],"reason":"Plaza redistribuida a hábitat/variante V9; conserva preparación corporal y respuesta física."}
        global_delta["levels"][level] = {
            "reason":"Reordenación y dominios de fauna en nuevos apoyos/volúmenes reales; mismos censo/tallas/ID y reserva terminal.",
            "scope":global_changes, "territory_before":x["territory"],"territory_after":y["territory"],
            "anatomy_before":anatomy(x["rows"]),"text":texts,
        }
        lx,ly=local_b[level],local_c[level]
        assert census(lx["enemy_slots"])==census(ly["enemy_slots"]),f"{level}: censo fauna distinto"
        assert census(ly["hunters"])==Counter(V9_HUNTERS[phase-1]) and set(census(lx["hunters"]))==set(census(ly["hunters"])),f"{level}: cuota expresa de depredadores V9 distinta"
        assert len(lx["shelters"])==len(ly["shelters"]),f"{level}: cambia refugios"
        assert [x[0] for x in lx["keys"]]==[x[0] for x in ly["keys"]]==[0,1,2],f"{level}: slots llaves"
        assert len(lx["faroles"])==len(ly["faroles"])==2
        assert len(wrecks(lx["water"]))==len(wrecks(ly["water"]))==[1,3,2][phase-1],f"{level}: número de pecios alterado"
        assert sum(bool(w[4]) for w in wrecks(lx["water"]))==sum(bool(w[4]) for w in wrecks(ly["water"])),f"{level}: carga reversible perdida"
        changes=diff(lx,ly,LOCAL_REASONS,level+" local")
        local_delta["levels"][level]={
            "before":lx,"changes":changes,"identity_before":x["identity"],
            "identity_changes":identity_changes,"wreck_count_after":len(wrecks(ly["water"])),
        }
        print(f"{level}: {len(global_changes)} campos globales, {len(changes)} familias locales, {len(texts)} textos; {len(y['manifest'])} IDs, censo y anatomías exactos.")
    assert b[BOSS]==hist[BOSS], "Corazán base no coincide con histórica"
    assert [s[0] for s in b[BOSS]["supplies"]]==[s[0] for s in c[BOSS]["supplies"]]
    global_delta["boss"]=diff(b[BOSS],c[BOSS],BOSS_REASONS,"Corazán V9")
    write(output_dir/"coral_v9_global_delta.json",global_delta)
    write(output_dir/"coral_v9_scope_delta.json",local_delta)
    print("Corazán campos autorizados:", list(global_delta["boss"]))
    print("Deltas sólo en",output_dir,"(revisar antes de copiar a fixtures).")

if __name__=="__main__":
    if len(sys.argv)!=4:
        raise SystemExit("Uso: build_coral_v9_deltas.py BASE_DIR CANDIDATE_DIR TEMP_OUTPUT_DIR")
    build(*sys.argv[1:])
