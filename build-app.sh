#!/bin/bash
# Builds Terminalita.app in this directory.
#
#   UNIVERSAL=1        build for Apple silicon and Intel (needs full Xcode)
#   SIGN_IDENTITY=...  sign with this certificate, e.g. "Developer ID
#                      Application: ..."; without it the app is ad-hoc signed
set -euo pipefail
cd "$(dirname "$0")"

BUILD_ARGS=(-c release)
if [ "${UNIVERSAL:-0}" = 1 ]; then
    BUILD_ARGS+=(--arch arm64 --arch x86_64)
fi
swift build "${BUILD_ARGS[@]}"
BIN_DIR=$(swift build "${BUILD_ARGS[@]}" --show-bin-path)

if [ ! -f Resources/AppIcon.icns ]; then
    ./Scripts/generate-icon.sh
fi

APP="Terminalita.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Terminalita" "$APP/Contents/MacOS/Terminalita"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
if [ -n "${SIGN_IDENTITY:-}" ]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
else
    codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"

echo "Built $APP"
echo "Run it with:  open $APP"
echo "Exit it with: Esc  then  :  then  q"
