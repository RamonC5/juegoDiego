#!/usr/bin/env bash
set -Eeu -o pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=comun.sh
source "$here/comun.sh"
repo=$(realpath "$1")
out=$(realpath -m "$2")
shift 2
mkdir -p "$out"
xdg=$(mktemp -d "${TMPDIR:-/tmp}/ritmoqa-mapa.XXXXXX")
trap 'rm -rf "$xdg"' EXIT
ritmo_xdg "$xdg"
godot=$(ritmo_godot "$repo")
"$godot" --headless --path "$repo" --script "$here/observar_niveles.gd" -- "$out/escenas.jsonl" "$@" >"$out/mapa.log" 2>&1
if grep -Eq '^(SCRIPT ERROR|ERROR):' "$out/mapa.log"; then cat "$out/mapa.log"; exit 1; fi
tail -1 "$out/mapa.log"
