#!/bin/sh
# Run from any directory. Interactive suites need a windowing session.
set -eu
cd "$(dirname "$0")/.."
engine=${GODOT:-godot}
out=$(mktemp -d "${TMPDIR:-/tmp}/jingzhou.XXXXXX")
echo "Logs in $out"
suite() {
    name=$1
    shift
    log="$out/$name.txt"
    status=0
    "$engine" "$@" --path . --log-file "$out/$name.log" --script "tests/$name.gd" --quit-after 3600 >"$log" 2>&1 || status=$?
    if [ "$status" -ne 0 ] || grep -E 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$log" | grep -v 'ret != noErr' >/dev/null || ! grep -E 'failed 0|0 failed|0 errors' "$log" >/dev/null; then
        echo "Failed $name"
        tail -30 "$log"
        exit 1
    fi
    tail -1 "$log"
}
for t in operations balance field fronts fronts_campaign story story_campaign navy navy_campaign diplomacy diplomacy_campaign jingxiang maneuvers economy careers corps campaign jingzhou siege front works rations skirmish tactics gate gate_plan harbour personnel plans logistics; do
    suite "$t" --headless
done
if [ "${1:-}" = "--ui" ]; then
    for t in operations_ui field_ui refinement_ui style_ui fronts_ui story_ui navy_ui diplomacy_ui jingxiang_ui maneuvers_ui economy_ui careers_ui map_orders_ui corps_ui campaign_ui jingzhou_ui gate_ui legion gorge sites_ui harbour_ui works_ui front_ui rations_ui personnel_ui plans_ui logistics_ui guanyu jiangling pixel siege_ui drill skirmish_ui; do
        suite "$t"
    done
fi
