#!/usr/bin/env bash
# Build only after checking the source. Verifies the archive includes an ARM64 Mach-O slice.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "${GITHUB_ACTIONS:-}" == true && "${1:-}" == --after-cloud-check ]]; then
    # The earlier required step in the same job ran both resolutions.
    grep -q 'Route failures 0' build/route.log
    grep -Eq 'Checks [1-9][0-9]* failures 0' build/rules.log
    grep -q 'SEVEN_OK 41 failures false' build/seven.log
    grep -Eq '^SECOND_OK 5 routes [0-9]+ checks 14 frames
    for size in 1280x720 1920x1080; do
        [[ "$(grep -c "^res://build/evidence/${size%x*}-" "build/capture-$size.log")" == 55 ]]
    done
else
    bash tools/cloud_check.sh "$@"
fi
engine="${GODOT_BIN:-godot}"
stage="$(mktemp -d build/export.XXXXXX)"
output="$stage/Soi17-macOS.zip"
"$engine" --headless --path . --export-release "macOS" "$output" 2>&1 | tee build/export.log
if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:' build/export.log; then exit 1; fi
python3 tools/check_macos.py "$output" "$engine" 2>&1 | tee build/pack-check.log
mv "$output" build/Soi17-macOS.zip
rmdir "$stage" 2>/dev/null || true
printf '%s\n' "Build ready for Mac validation: build/Soi17-macOS.zip"
 build/second.log
    for size in 1280x720 1920x1080; do
        [[ "$(grep -c "^res://build/evidence/${size%x*}-" "build/capture-$size.log")" == 55 ]]
    done
else
    bash tools/cloud_check.sh "$@"
fi
engine="${GODOT_BIN:-godot}"
stage="$(mktemp -d build/export.XXXXXX)"
output="$stage/Soi17-macOS.zip"
"$engine" --headless --path . --export-release "macOS" "$output" 2>&1 | tee build/export.log
if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:' build/export.log; then exit 1; fi
python3 tools/check_macos.py "$output" "$engine" 2>&1 | tee build/pack-check.log
mv "$output" build/Soi17-macOS.zip
rmdir "$stage" 2>/dev/null || true
printf '%s\n' "Build ready for Mac validation: build/Soi17-macOS.zip"
