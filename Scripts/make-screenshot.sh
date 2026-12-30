#!/bin/bash
# Builds and runs the screenshot tool, writing docs/access-granted.png.
set -euo pipefail
cd "$(dirname "$0")/.."

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Every app source except main.swift, which would launch the real app.
SOURCES=()
for file in Sources/Terminalita/*.swift; do
    [ "$(basename "$file")" = main.swift ] || SOURCES+=("$file")
done

swiftc -O -D SCREENSHOT_TOOL \
    "${SOURCES[@]}" \
    Scripts/make-screenshot.swift \
    -o "$TMP/make-screenshot"

mkdir -p docs
"$TMP/make-screenshot" docs/access-granted.png
"$TMP/make-screenshot" docs/preferences.png prefs
