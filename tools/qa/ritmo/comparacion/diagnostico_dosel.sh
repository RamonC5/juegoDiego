#!/usr/bin/env bash
set -Eeu -o pipefail
here=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
candidate=$(realpath "$2")
out=$(realpath -m "$3")
mkdir -p "$out"
[[ ! -e "$out/diagnostico.txt" ]] || { echo 'Conserva el diagnóstico anterior: usa otra carpeta.' >&2; exit 2; }
for p in A1 B A2; do
  where="$base"; export RITMO_DOSSEL_MODE=base
  if [[ "$p" == B ]]; then where="$candidate"; export RITMO_DOSSEL_MODE=candidato; fi
  echo "$p $(git -C "$where" rev-parse HEAD 2>/dev/null || echo desconocido) $(date -u +%FT%TZ)" | tee -a "$out/diagnostico.txt"
  "$here/renderer.sh" "$where" "$out/$p" dosel 1280x720
done
python - "$out" <<'PY' >"$out/RESUMEN.md"
import json,sys,pathlib,statistics
p=pathlib.Path(sys.argv[1]); groups={}
print('## Diagnóstico local de presentación DOSSEL (solo 1-3)\n')
print('Mismo punto estático y escenario; el cambio visible/oculto de B alterna un solo CanvasItem con su recuperación. Sus cuerpos siguen activos en ambos estados. No es una prueba de calidad visual ni de un dispositivo físico.\n')
print('| Pase | Variante | p50 ms | p95 ms | Drawcalls media | FPS media |')
print('|---|---|---:|---:|---:|---:|')
for pass_ in ('A1','B','A2'):
 for line in (p/pass_/'dossel.jsonl').read_text().splitlines():
  row=json.loads(line); mode=row['nivel'].split('/')[-1]; family=mode.split('-')[0]
  print(f"| {pass_} | {mode} | {row['frame_ms_p50']:.2f} | {row['frame_ms_p95']:.2f} | {row['draw_calls_promedio']:.1f} | {row['fps_promedio']:.2f} |")
  groups.setdefault(family,[]).append(row)
print('\nMedianas descriptivas de subpases para comparar, no intervalos de confianza:')
for k,v in groups.items():
 print(f"- {k}: p50 {statistics.median(r['frame_ms_p50'] for r in v):.2f} ms; p95 {statistics.median(r['frame_ms_p95'] for r in v):.2f} ms.")
PY
