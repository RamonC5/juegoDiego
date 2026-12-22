#!/usr/bin/env bash
set -Eeu -o pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=comun.sh
source "$here/comun.sh"
repo=$(realpath "$1")
out=$(realpath -m "$2")
mode=${3:-visual}
res=${4:-1280x720}
if [[ "$mode" != perf && "$mode" != marcha && "$mode" != visual && "$mode" != trompiz && "$mode" != dosel && "$mode" != volcan-lectura && "$mode" != volcan-ciclo ]]; then echo "Modo no válido: $mode" >&2; exit 2; fi
if [[ ! "$res" =~ ^[0-9]+x[0-9]+$ ]]; then echo "Resolución no válida: $res" >&2; exit 2; fi
mkdir -p "$out"
export RITMO_CORTES=${RITMO_CORTES:-"$here/cortes.json"}
export RITMO_MARCAS=${RITMO_MARCAS:-"$here/marcas.json"}
export RITMO_RESOLUCION="$res"
export LIBGL_ALWAYS_SOFTWARE=${LIBGL_ALWAYS_SOFTWARE:-1} LP_NUM_THREADS=${LP_NUM_THREADS:-2}
xdg=$(mktemp -d "${TMPDIR:-/tmp}/ritmoqa-render.XXXXXX")
server=""
cleanup() { if [[ -n "$server" ]]; then kill "$server" 2>/dev/null || true; fi; rm -rf "$xdg"; }
trap cleanup EXIT
ritmo_xdg "$xdg"
args=(--fixed-fps 60)
user=()
script="$here/capturar_ritmo.gd"
if [[ "$mode" == perf ]]; then args=(--disable-vsync); user=(--perf); export vblank_mode=0; fi
if [[ "$mode" == marcha ]]; then
  if [[ "$res" != 1280x720 ]]; then echo 'La serie de marcha usa 1280x720.' >&2; exit 2; fi
  script="$here/perfil_marcha.gd"; args=(--disable-vsync); export vblank_mode=0
fi
if [[ "$mode" == dosel ]]; then
  if [[ "$res" != 1280x720 ]]; then echo 'El diagnóstico de dosel usa 1280x720.' >&2; exit 2; fi
  script="$here/perfil_dossel.gd"; args=(--disable-vsync); export vblank_mode=0
fi
if [[ "$mode" == trompiz ]]; then
  script="$here/trompiz_integrado.gd"; export SUPER_DIEGO_TACTICAL_CAPTURE="$out"
fi
if [[ "$mode" == volcan-lectura ]]; then
  script="$here/volcan_ruedas_y_vapor.gd"
fi
if [[ "$mode" == volcan-ciclo ]]; then
  script="$here/perfil_vapor_real.gd"; args=(--disable-vsync); export vblank_mode=0
fi
godot=$(ritmo_godot "$repo")
command=(timeout "${RITMO_TIMEOUT:-240}" "$godot" --path "$repo" --rendering-method gl_compatibility \
 --resolution "$res" --audio-driver Dummy "${args[@]}" --script "$script" -- "$out" "${user[@]}")
if [[ "${RITMO_DISPLAY_EXISTENTE:-0}" == 1 ]]; then
  : "${DISPLAY:?Indica DISPLAY visible para reutilizarlo.}"
  "${command[@]}" >"$out/godot.log" 2>&1
elif [[ "${RITMO_X_TCP:-0}" == 1 ]]; then
  # El modo normal es Unix. Usar TCP solo si el sandbox bloquea ese socket;
  # también aquí exigimos cookie y usamos la dirección de bucle local.
  xvfb=${XVFB_BIN:-$(command -v Xvfb || true)}
  if [[ -z "$xvfb" || ! -x "$xvfb" ]]; then echo 'Indica XVFB_BIN o instala Xvfb.' >&2; exit 2; fi
  port=${RITMO_DISPLAY:-28023}
  export DISPLAY="127.0.0.1:$port" XAUTHORITY="$xdg/Xauthority"
  touch "$XAUTHORITY"; chmod 0600 "$XAUTHORITY"
  cookie=$(od -An -tx1 -N16 /dev/urandom | tr -d ' \n')
  xauth -f "$XAUTHORITY" add "$DISPLAY" MIT-MAGIC-COOKIE-1 "$cookie"
  "$xvfb" ":$port" -listen tcp -nolisten unix -nolisten local -screen 0 "${res}x24" -auth "$XAUTHORITY" >"$out/xvfb.log" 2>&1 &
  server=$!
  for n in {1..20}; do
    xdpyinfo -display "$DISPLAY" >/dev/null 2>&1 && break
    kill -0 "$server"
    sleep .15
  done
  xdpyinfo -display "$DISPLAY" >/dev/null
  "${command[@]}" >"$out/godot.log" 2>&1
else
  if [[ -n "${XVFB_BIN:-}" ]]; then export PATH="$(dirname "$XVFB_BIN"):$PATH"; fi
  xvfb-run -a -e "$out/xvfb.log" -s "-screen 0 ${res}x24 -nolisten tcp" "${command[@]}" >"$out/godot.log" 2>&1
fi
if grep -Eq '^(SCRIPT ERROR|ERROR):' "$out/godot.log"; then cat "$out/godot.log"; exit 1; fi
tail -1 "$out/godot.log"
