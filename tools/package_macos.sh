#!/usr/bin/env bash
# Build only after checking the source. Verifies the archive includes an ARM64 Mach-O slice.
set -euo pipefail
cd "$(dirname "$0")/.."
bash tools/cloud_check.sh "$@"
engine="${GODOT_BIN:-godot}"
stage="$(mktemp -d build/export.XXXXXX)"
output="$stage/Soi17-macOS.zip"
xvfb-run -a "$engine" --audio-driver Dummy --path . --export-release "macOS" "$output" 2>&1 | tee build/export.log
if grep -Eq 'SCRIPT ERROR:|Parse Error:|ERROR:' build/export.log; then exit 1; fi
python3 tools/check_macos.py "$output" "$engine" 2>&1 | tee build/pack-check.log
mv "$output" build/Soi17-macOS.zip
rmdir "$stage" 2>/dev/null || true
printf '%s\n' "Build ready for Mac validation: build/Soi17-macOS.zip"
