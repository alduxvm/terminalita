#!/bin/bash
# Builds and runs the screenshot tool, writing docs/access-granted.png.
set -euo pipefail
cd "$(dirname "$0")/.."

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

swiftc -O -D SCREENSHOT_TOOL \
    Sources/Terminalita/TerminalView.swift \
    Sources/Terminalita/AppDelegate.swift \
    Sources/Terminalita/FakeCode.swift \
    Sources/Terminalita/WordBank.swift \
    Sources/Terminalita/Languages.swift \
    Scripts/make-screenshot.swift \
    -o "$TMP/make-screenshot"

mkdir -p docs
"$TMP/make-screenshot" docs/access-granted.png
"$TMP/make-screenshot" docs/preferences.png prefs
