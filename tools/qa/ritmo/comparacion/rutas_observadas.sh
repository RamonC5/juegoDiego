#!/usr/bin/env bash
set -Eeu -o pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=comun.sh
source "$here/comun.sh"
repo=$(realpath "$1")
out=$(realpath -m "$2")
rates=(${3:-60})
shift $(( $# > 2 ? 3 : 2 ))
modes=("$@")
if [[ ${#modes[@]} == 0 ]]; then modes=(forest ice volcan); fi
mkdir -p "$out"
godot=$(ritmo_godot "$repo")
for rate in "${rates[@]}"; do
  ids=()
  for name in "${modes[@]}"; do
    (
      xdg=$(mktemp -d "${TMPDIR:-/tmp}/ritmoqatrace.XXXXXX")
      trap 'rm -rf "$xdg"' EXIT
      ritmo_xdg "$xdg"
      export RITMO_TRACE="$out/$name-$rate.jsonl" RITMO_RATE="$rate" RITMO_ZONAS="$here/zonas.json"
      log="$out/$name-$rate.log"
      rc=0
      timeout "${RITMO_TIMEOUT:-320}" "$godot" --headless --path "$repo" --fixed-fps "$rate" --script "$here/traza_$name.gd" >"$log" 2>&1 || rc=$?
      if grep -Eq '^(SCRIPT ERROR|ERROR):' "$log"; then rc=1; fi
      echo "status=$rc" >> "$log"
      if [[ "$rc" != 0 ]]; then tail -40 "$log" >&2; exit "$rc"; fi
      tail -2 "$log" | sed "s/^/$name $rate: /"
    ) & ids+=("$!")
  done
  result=0
  for pid in "${ids[@]}"; do wait "$pid" || result=1; done
  if [[ "$result" != 0 ]]; then exit "$result"; fi
done
