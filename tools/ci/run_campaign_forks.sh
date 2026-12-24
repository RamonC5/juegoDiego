#!/usr/bin/env bash
# Exclusivamente validación manual. APK automática no depende de esta suite.
set -euo pipefail
mkdir -p .godot-logs
run() {
  local name="$1" fps="$2" tag="$3"; shift 3
  local log=".godot-logs/forks-${name}-${tag}.log"
  timeout 480s "$GODOT_BIN" --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
    --script "tools/tests/${name}.gd" -- "$@" 2>&1 | tee "$log"
  if grep -Eq '(^|[[:space:]])(SCRIPT ERROR|ERROR|Parse Error):' "$log"; then
    return 1
  fi
}
run test_campaign_forks_scope 60 scope
for fps in 30 60; do
  for compact in 0 1; do
    tag="$fps-$compact"
    options=(); ice=()
    if [ "$compact" = 1 ]; then options=(--compact); ice=(--compact --mirror); fi
    run test_forest_campaign_forks "$fps" "$tag" "--ticks=$fps" "${options[@]}"
    run test_coral_bifurcations "$fps" "$tag" "--ticks=$fps" "${options[@]}"
    SUPER_DIEGO_TEST_HZ="$fps" RUINAS_ROOF_COMPACT="$compact" RUINAS_TOUCH_MIRROR="$compact" \
      run test_ruins_roof_forks "$fps" "$tag"
    run test_ice_forks_v7 "$fps" "$tag" "--ticks=$fps" "${ice[@]}"
    CRISTAL_FORK_TICKS="$fps" CRISTAL_TOUCH_COMPACT="$compact" CRISTAL_TOUCH_MIRROR="$compact" \
      run test_crystal_campaign_forks "$fps" "$tag"
    PANTANO_FORK_HZ="$fps" PANTANO_FORK_COMPACT="$compact" \
      run test_swamp_campaign_forks "$fps" "$tag"
    run test_volcan_campaign_forks "$fps" "$tag" "--ticks=$fps" "${options[@]}"
  done
done
# Muestras sin aislamiento de fauna.
run test_forest_campaign_forks 60 live --ticks=60 --live
run test_coral_bifurcations 60 live --ticks=60 --live
CRISTAL_FORK_TICKS=60 CRISTAL_FORK_LIVE=1 run test_crystal_campaign_forks 60 live
run test_volcan_campaign_forks 60 live --ticks=60 --live
run test_swamp_canopy_journey 60 principal
PANTANO_ROUTE_ALTERNATE=1 run test_swamp_canopy_journey 60 alternativa
