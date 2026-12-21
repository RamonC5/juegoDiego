#!/usr/bin/env bash
# Cargar desde los runners; no muta el proyecto ni instala dependencias.
ritmo_godot() {
  local repo="$1" bin want actual
  bin=${GODOT_BIN:-$(command -v godot || command -v godot4 || true)}
  if [[ -z "$bin" || ! -x "$bin" ]]; then echo 'Indica GODOT_BIN o instala godot/godot4 en PATH.' >&2; return 2; fi
  if [[ -f "$repo/.godot-version" ]]; then
    want=$(tr -d '[:space:]' < "$repo/.godot-version")
    actual=$(ritmo_version "$bin")
    if [[ "$actual" != "$want".* && "$actual" != "$want" ]]; then
      echo "Motor esperado $want, encontrado $actual" >&2; return 2
    fi
  fi
  printf '%s\n' "$bin"
}

ritmo_xdg() {
  local temp="$1"
  export XDG_DATA_HOME="$temp/d" XDG_CONFIG_HOME="$temp/c" XDG_CACHE_HOME="$temp/i"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
}

# La sonda --version también inicializa fontconfig en algunos motores.
# No escribir caché en configuraciones del jugador ni emitir errores ajenos.
ritmo_version() {
  local bin="$1" temp out status=0
  temp=$(mktemp -d "${TMPDIR:-/tmp}/ritmoqa-version.XXXXXX")
  out=$(
    ritmo_xdg "$temp"
    "$bin" --version
  ) || status=$?
  rm -rf "$temp"
  if [[ "$status" != 0 ]]; then return "$status"; fi
  printf '%s\n' "$out"
}
