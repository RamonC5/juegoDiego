#!/usr/bin/env bash
# Perfil corto. No comparar el refugio nuevo con apoyos ausentes en la base.
set -Eeu -o pipefail
here=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
candidate=$(realpath "$2")
out=$(realpath -m "$3")
mkdir -p "$out"
[[ ! -e "$out/serie.txt" ]] || { echo 'Conserva la serie anterior: usa otra carpeta.' >&2; exit 2; }
manifest() { (
  cd "$1"; { find game -type f -print0; printf '%s\0' project.godot; } |
    sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1
); }
before_a=$(manifest "$base")
before_b=$(manifest "$candidate")
printf 'inicio UTC %s\nbase_runtime=%s\ncandidate_runtime=%s\n' "$(date -u +%FT%TZ)" "$before_a" "$before_b" > "$out/serie.txt"
for escenario in marcha orilla; do
  for label in A1 B A2; do
    repo="$base"
    if [[ "$label" == B ]]; then repo="$candidate"; fi
    printf '%s %s %s inicio %s\n' "$escenario" "$label" "$(git -C "$repo" rev-parse HEAD 2>/dev/null || echo desconocido)" "$(date -u +%FT%TZ)" | tee -a "$out/serie.txt"
    if [[ "$escenario" == marcha ]]; then
      RITMO_MARCHA_ID=world_08_level_01 "$here/renderer.sh" "$repo" "$out/$label/marcha" marcha 1280x720
    else
      RITMO_VAPOR_ESTACION=orilla RITMO_VAPOR_CICLOS=2 "$here/renderer.sh" "$repo" "$out/$label/orilla" volcan-ciclo 960x540
    fi
    printf '%s %s fin %s\n' "$escenario" "$label" "$(date -u +%FT%TZ)" | tee -a "$out/serie.txt"
  done
done
# No distorsionar el intervalo entre A1 y A2 con otra escena de 3 ciclos.
printf 'B refugio exclusivo inicio %s\n' "$(date -u +%FT%TZ)" | tee -a "$out/serie.txt"
RITMO_VAPOR_ESTACION=refugio RITMO_VAPOR_CICLOS=3 "$here/renderer.sh" "$candidate" "$out/B/refugio" volcan-ciclo 960x540
after_a=$(manifest "$base")
after_b=$(manifest "$candidate")
printf 'fin UTC %s\nbase_runtime_fin=%s\ncandidate_runtime_fin=%s\n' "$(date -u +%FT%TZ)" "$after_a" "$after_b" | tee -a "$out/serie.txt"
if [[ "$before_a" != "$after_a" || "$before_b" != "$after_b" ]]; then
  echo 'Cambió el runtime durante el A/B/A; invalidar.' >&2; exit 1
fi
python - "$out" <<'PY' > "$out/RESUMEN.md"
import json,pathlib,statistics,sys
p=pathlib.Path(sys.argv[1])
print('# Volcán focal: marcha y dos respiraderos en reloj real\n')
print('Los tres pases conservan el runtime. Intervalos reales entre cuadros de render Godot Compatibility, no móviles ni 30/60 de física. Se compara el tramo en marcha de suelo compartido, y la orilla quieta visible antes del cruce. Las variantes de terreno, modo y horarios de 8-3 NO son cámara interna equivalente. El refugio nuevo solo puede evaluarse en la candidata; no se le asigna delta frente a referencia inexistente.\n')
print('## 8-1: misma marcha a 1280×720\n')
print('| Pase | x inicio→fin (mediana) | Cuadros totales | p95 mediana ms (rango) | FPS medias mediana | Drawcalls medias mediana | s simulados mediana |')
print('|--|--:|--:|--:|--:|--:|--:|')
for label in ('A1','B','A2'):
 r=[json.loads(i) for i in (p/label/'marcha/marcha.jsonl').read_text().splitlines()]
 assert len(r)==3 and all(i['bien'] and i['salud'][0]==i['salud'][1] for i in r)
 med=lambda k:statistics.median(i[k] for i in r)
 m95=[i['p95_ms'] for i in r]
 print(f"| {label} | {statistics.median(i['desde'][0] for i in r):.0f}→{statistics.median(i['hasta'][0] for i in r):.0f} | {sum(i['muestras'] for i in r)} | {statistics.median(m95):.2f} ({min(m95):.2f}–{max(m95):.2f}) | {med('fps_medio'):.2f} | {med('draws_promedio'):.1f} | {med('sim_s'):.2f} |")
print('\n## 8-3: dos ciclos quietos desde misma orilla a 960×540\n')
print('| Pase | Modo | Boquillas x (@salida s) | Vueltas | Cuadros | p50/p95 total ms |')
print('|--|--:|--:|--:|--:|--:|')
def rec(label,at):
 d=[json.loads(i) for i in (p/label/at/'reloj.jsonl').read_text().splitlines()]
 assert all(i['ok'] for i in d),[(i['criterio'],i['dato']) for i in d if not i['ok']]
 return next(i['dato'] for i in reversed(d) if 'reparto' in i['dato'])
for label in ('A1','B','A2'):
 d=rec(label,'orilla')
 x=', '.join(f'{a:.0f} (@{b:.2f})' for a,b in d['boquillas'])
 t=d['reparto']['todos']
 print(f"| {label} | {d['modo']} | {x} | {d['vueltas']} | {t['n']} | {t['p50']:.2f}/{t['p95']:.2f} |")
print('\n## 8-3: B desde el refugio pisado, muestra por estado local, sin base comparable\n')
d=rec('B','refugio')
print(f"Desde ({d['pos_inicio'][0]:.1f}, {d['pos_inicio'][1]:.1f}), {d['vueltas']} vueltas locales de {d['periodo_local']:.2f}s, salud {d['salud']}.\n")
print('| Estado | Cuadros | p50 ms | p95 ms |')
print('|--|--:|--:|--:|')
for k,v in sorted(d['reparto'].items()):
 print(f"| {k} | {v['n']} | {v['p50']:.2f} | {v['p95']:.2f} |")
PY
