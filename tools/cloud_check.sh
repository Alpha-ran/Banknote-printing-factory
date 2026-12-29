#!/usr/bin/env bash
# Run inside the cloud checkout. An existing Godot 4 installation is required.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT_BIN:-godot}"
mkdir -p build
touch build/.gdignore
"$engine" --version | tee build/engine.txt
run_stage() {
    local stage="$1"
    shift
    "$engine" --headless --path . "$@" 2>&1 | tee "build/$stage.log"
    if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:|^FAIL ' "build/$stage.log"; then
        echo "Inspect build/$stage.log" >&2
        return 1
    fi
}
run_stage import --editor --quit
run_stage entry --quit-after 12 -- --m1
grep -q "SOI17_CHAI_LOADED 16" build/entry.log
grep -q "SOI17_FRONTAGE_LOADED" build/entry.log
grep -q "SOI17_BAR_LOADED" build/entry.log
grep -q "SOI17_BLENDER_LOADED" build/entry.log
grep -q "SOI17_BAR_CAST 13" build/entry.log
run_stage route --fixed-fps 60 --script res://tests/route.gd
grep -q 'Route failures 0' build/route.log
run_stage rules --script res://tests/rules.gd
grep -Eq 'Checks [1-9][0-9]* failures 0' build/rules.log
printf '%s\n' 'Headless checks complete.'
if [[ "${1:-}" == "--graphics" ]]; then
    draw_scene() { "$engine" "$@"; }
    if [[ "$(uname -s)" == Linux && -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
        if ! command -v xvfb-run >/dev/null; then
            echo "No display or xvfb-run for the graphical test" >&2
            exit 2
        fi
        draw_scene() { xvfb-run -a -s "-screen 0 2048x1200x24" "$engine" "$@"; }
    fi
    mkdir -p build/evidence build/penang
    draw_scene --audio-driver Dummy --disable-vsync --path . --resolution 1280x720 --script res://tests/third.gd 2>&1 | tee build/third.log
    if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:|THIRD_FAIL' build/third.log; then exit 1; fi
    grep -q 'THIRD_OK .* actions 8 frames' build/third.log
    draw_scene --audio-driver Dummy --disable-vsync --path . --resolution 1280x720 --script res://tests/seven.gd 2>&1 | tee build/seven.log
    if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:|SEVEN_SAVE_FAILED' build/seven.log; then exit 1; fi
    grep -q 'SEVEN_OK 41 failures false' build/seven.log
    mkdir -p build/second
    draw_scene --audio-driver Dummy --disable-vsync --path . --resolution 1280x720 --script res://tests/second.gd 2>&1 | tee build/second.log
    if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:|SEVEN_SAVE_FAILED' build/second.log; then exit 1; fi
    grep -q 'SECOND_OK 5 routes' build/second.log
    run_stage transfer --script res://tests/tour_rules.gd -- --transfer
    grep -Eq 'THIRD_RULES [1-9][0-9]* failures 0' build/transfer.log
    for size in 1280x720 1920x1080; do
        # Virtual displays have no physical sound card. Keep the normal graphics backend.
        draw_scene --audio-driver Dummy --disable-vsync --path . --resolution "$size" --script res://tests/capture.gd 2>&1 | tee "build/capture-$size.log"
        if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:' "build/capture-$size.log"; then exit 1; fi
        [[ "$(grep -c "^res://build/evidence/${size%x*}-" "build/capture-$size.log")" == 55 ]]
    done
    echo "Review both image sets and verify movement separately."
fi
