#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname -- "${BASH_SOURCE[0]}")/.."
mkdir -p tests/artifacts
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
mkdir -p tests/artifacts/visual_v1
export TMPDIR="$PWD/tests/artifacts/visual_v1/tmp"
mkdir -p "$TMPDIR"
# A dummy/headless renderer cannot provide visual acceptance. Fail explicitly before starting gamescope.
if ! compgen -G '/dev/dri/renderD*' > /dev/null; then
  echo 'HOST_GATE: no /dev/dri/renderD*; 0/24 rendered runs executed (6 sizes x EN/TR x UI/world).'
  printf '%s\n' '{"status":"HOST_GATE","reason":"no DRM render device","executed":0,"required_runs":24}' > tests/artifacts/visual_v1/rendered-status.json
  exit 77
fi
completed=0
uid_fallback_pattern='invalid UID:.*(using|fall(ing)? back to) text path'
diagnostic_pattern="gamescope|wlserver|xwayland|wayland|broken pipe|${uid_fallback_pattern}|SCRIPT ERROR|Parse Error|^ERROR:|leaked at exit"
# Host display-server noise recorded in round 12: tagged in diagnostics.log, never silently counted as a pass on its own.
host_diagnostic_pattern='Failed to bind socket|failed to read Wayland events: Broken pipe'
fail_run() {
  local rc="$1" reason="$2"
  cp "$log" tests/artifacts/visual_v1/first-failure.log
  {
    printf '%s (%s)\n' "$reason" "$log"
    rg -i "$diagnostic_pattern" "$log" || true
  } > tests/artifacts/visual_v1/first-failure-diagnostics.txt
  printf '%s\n' "$reason" >&2
  exit "$rc"
}
: > tests/artifacts/visual_v1/diagnostics.log
: > tests/artifacts/visual_v1/first-failure.log
: > tests/artifacts/visual_v1/first-failure-diagnostics.txt
# A failed run must not leave a stale RUNNING status behind: record FAIL with the count reached.
write_fail_status() {
  local rc=$?
  if [[ $rc -ne 0 ]]; then
    printf '%s\n' "{\"status\":\"FAIL\",\"executed\":$completed,\"required_runs\":24}" > tests/artifacts/visual_v1/rendered-status.json
  fi
}
trap write_fail_status EXIT
printf '%s\n' '{"status":"RUNNING","executed":0,"required_runs":24}' > tests/artifacts/visual_v1/rendered-status.json
for size in 1920x1080 1280x720 1440x1080 2560x1080 2560x1440 1080x1920; do
  width="${size%x*}"
  height="${size#*x}"
  for lang in en tr; do
   for suite in ui world; do
    log="tests/artifacts/visual_v1/${suite}-${size}-${lang}.log"
    shots="$PWD/tests/artifacts/visual_v1/${suite}-${size}-${lang}"
    mkdir -p "$shots"
    # Require fresh captures for this run.
    rm -f "$shots"/*.png
    run_rc=0
    timeout 360 nice -n 10 gamescope --backend headless -w "$width" -h "$height" -- \
      "${GODOT_BIN:-godot}" --audio-driver Dummy --path . --resolution "$size" --script "res://tests/$suite/run_$suite.gd" -- \
      --lang "$lang" --shots "$shots" > "$log" 2>&1 || run_rc=$?
    cat "$log"
    {
      printf '\n%s (exit %s)\n' "$log" "$run_rc"
      rg -i "$diagnostic_pattern" "$log" || true
    } >> tests/artifacts/visual_v1/diagnostics.log
    if [[ $run_rc -ne 0 ]]; then fail_run "$run_rc" "Rendered run exited $run_rc: $suite $size $lang"; fi
    if rg -q 'SCRIPT ERROR:|Parse Error:|^FAIL ' "$log"; then fail_run 1 "Rendered checks failed: $suite $size $lang"; fi
    if ! rg -q 'checks passed' "$log"; then fail_run 1 "Missing check summary: $suite $size $lang"; fi
    # NEXT 1: no skipped measurements anywhere in the matrix (DECISION_OVER_CRAFT_SKIPPED included).
    if rg -q 'SKIPPED' "$log"; then
      fail_run 1 "A measurement was skipped in this rendered run: $suite $size $lang"
    fi
    # An invalid-UID text-path fallback means a resource reference is broken even when checks pass.
    if rg -qi "$uid_fallback_pattern" "$log"; then
      fail_run 1 "Invalid UID fallback in rendered run: $suite $size $lang"
    fi
    if rg -qi "$host_diagnostic_pattern" "$log"; then
      printf 'HOST_DIAGNOSTIC %s %s %s\n' "$suite" "$size" "$lang" >> tests/artifacts/visual_v1/diagnostics.log
      rg -i "$host_diagnostic_pattern" "$log" >> tests/artifacts/visual_v1/diagnostics.log || true
    fi
    if [[ "$suite" == ui ]]; then
      # Compare captures by scenario name: scrolled variants shift numeric prefixes.
      required=(v8_craft craft_pip_open craft_pip_filled craft_pip_locked craft_pip_nested graft_ring tooltip tooltip_end castle_switcher shop tempo_rail drag_locked portrait_g1 portrait_g5 inspector inspector_nested structure_pick v8_merchant v8_ritual run_end meta_menu_account meta_menu_grace meta_menu_spec inspect_1_tower inspect_camp inspect_enemy_crowd inspect_enemy_damaged settings_camera_effects_off)
      for mode in cave altar caravan runestone tribe seraph receipt long_receipt reveal artifact_three artifact_single replace keeper; do
        required+=("decision_$mode")
      done
      required+=(decision_long_receipt_end decision_boss_pick decision_boss_replace)
    else
      required=(castle_near_before castle_near_after castle_far_before castle_far_after camp_near_before camp_near_after camp_far_before camp_far_after castle_effects_before castle_effects_after camp_effects_before camp_effects_after camera_calm_before camera_impulse_after camera_settled_after scale_1.5 scale_1.6 scale_1.8)
    fi
    for frame in "${required[@]}"; do
      if [[ "$suite" == ui ]] && ! rg -q "capture saved: ${frame}$" "$log"; then
        fail_run 1 "Required frame was not captured in this run: $suite $size $lang $frame"
      fi
      compgen -G "$shots/*_${frame}.png" > /dev/null || fail_run 1 "Missing required frame: $suite $size $lang $frame"
    done
    completed=$((completed + 1))
   done
  done
done
# NEXT 1: PASS only for the full 6 sizes x 2 locales x 2 suites matrix (the EXIT trap records FAIL otherwise).
if [[ $completed -ne 24 ]]; then
  echo "Rendered matrix incomplete: $completed/24 runs executed." >&2
  exit 1
fi
printf '{"status":"PASS","executed":%s,"required_runs":24}\n' "$completed" > tests/artifacts/visual_v1/rendered-status.json
