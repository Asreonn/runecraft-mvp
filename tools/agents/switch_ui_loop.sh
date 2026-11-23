#!/usr/bin/env bash
# One-off (2026-11-19): when the UI loop's round 1 implementation ends, stop the v1 loop (its reviewer model is refused)
# and continue with glm_ds_loop2.sh, reviewing round 1 first.
cd "$(dirname "$0")/../.."
S=work/vn3_ui_polish/LOOP_STATUS
until grep -q "round 1: implement exit" "$S" 2>/dev/null; do
  systemctl --user is-active --quiet rc-vn3_ui_polish2 || exit 0
  sleep 2
done
systemctl --user stop rc-vn3_ui_polish2
sleep 2
[ -f work/vn3_ui_polish/impl_2.log ] && mv work/vn3_ui_polish/impl_2.log work/vn3_ui_polish/old/impl_2_aborted.log
rm -f work/vn3_ui_polish/review_1.log
systemd-run --user --unit=rc-vn3_ui_polish3 --collect --property=RuntimeMaxSec=86400 --working-directory="$PWD" \
  --setenv=START_ROUND=1 --setenv=REVIEW_FIRST=1 bash tools/agents/glm_ds_loop2.sh work/vn3_ui_polish 6
