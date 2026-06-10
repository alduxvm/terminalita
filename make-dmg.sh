#!/bin/bash
# Builds the app and packages it into Terminalita.dmg with an
# Applications shortcut for drag-and-drop installing.
set -euo pipefail
cd "$(dirname "$0")"

./build-app.sh

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp -R Terminalita.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f Terminalita.dmg
hdiutil create -volname "Terminalita" -srcfolder "$STAGE" -ov -format UDZO Terminalita.dmg

echo "Built Terminalita.dmg"
