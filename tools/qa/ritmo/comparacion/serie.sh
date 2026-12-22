#!/usr/bin/env bash
set -Eeu -o pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=comun.sh
source "$here/comun.sh"
base=$(realpath "$1")
candidate=$(realpath "$2")
out=$(realpath -m "$3")
mode=${4:-ambas}
if [[ "$mode" != ambas && "$mode" != marcha && "$mode" != perf ]]; then echo "Modo de serie inválido: $mode" >&2; exit 2; fi
mkdir -p "$out"
if [[ -f "$out/serie.txt" ]]; then echo 'La carpeta ya contiene una serie. Usa otra para preservar la primera.' >&2; exit 2; fi
manifest() {
  (
    cd "$1"
    { find game -type f -print0; printf '%s\0' project.godot; } |
      sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1
  )
}
{
  printf 'Comienzo UTC: %s\n' "$(date -u +%FT%TZ)"
  printf 'Linux: %s\n' "$(uname -sm)"
  if [[ -r /proc/cpuinfo ]]; then printf 'CPU visitante: %s\n' "$(awk -F': *' '/model name/{print $2; exit}' /proc/cpuinfo)"; fi
  printf 'CPU lógicas disponibles: %s\n' "$(nproc)"
  printf 'Godot: %s\n' "$(ritmo_version "$(ritmo_godot "$base")")"
  printf 'base_HEAD=%s\ncandidate_HEAD=%s\n' "$(git -C "$base" rev-parse HEAD 2>/dev/null || echo desconocido)" "$(git -C "$candidate" rev-parse HEAD 2>/dev/null || echo desconocido)"
  printf 'Puntos=%s\n' "$(sha256sum "${RITMO_CORTES:-"$here/cortes.json"}" | cut -d' ' -f1)"
} > "$out/serie.txt"
before_a=$(manifest "$base")
before_b=$(manifest "$candidate")
printf 'base_runtime_inicio=%s\ncandidate_runtime_inicio=%s\n' "$before_a" "$before_b" >> "$out/serie.txt"
for pass in A1 B A2; do
  where="$base"
  if [[ "$pass" == B ]]; then where="$candidate"; fi
  echo "$pass inicio $(date -u +%FT%TZ)" | tee -a "$out/serie.txt"
  if [[ "$mode" != marcha ]]; then "$here/renderer.sh" "$where" "$out/$pass/estatico" perf; fi
  if [[ "$mode" != perf ]]; then "$here/renderer.sh" "$where" "$out/$pass/marcha" marcha; fi
  echo "$pass fin $(date -u +%FT%TZ)" | tee -a "$out/serie.txt"
done
after_a=$(manifest "$base")
after_b=$(manifest "$candidate")
printf 'base_runtime_fin=%s\ncandidate_runtime_fin=%s\n' "$after_a" "$after_b" >> "$out/serie.txt"
if [[ "$before_a" != "$after_a" || "$before_b" != "$after_b" ]]; then
  echo 'Cambió el runtime durante el A/B/A; invalidar la serie.' >&2
  exit 1
fi
