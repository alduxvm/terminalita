#!/bin/bash
# Builds the app and packages it into Terminalita.dmg with an
# Applications shortcut for drag-and-drop installing.
#
# Takes the same settings as build-app.sh, but is universal by default. With
# SIGN_IDENTITY set the disk image is signed too, and notarized by Apple when
# one of these is also set:
#   NOTARY_PROFILE                        a profile saved with
#                                         "xcrun notarytool store-credentials"
#   NOTARY_KEY, NOTARY_KEY_ID, NOTARY_ISSUER
#                                         App Store Connect API key (.p8 path)
set -euo pipefail
cd "$(dirname "$0")"

UNIVERSAL="${UNIVERSAL:-1}" ./build-app.sh

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp -R Terminalita.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f Terminalita.dmg
hdiutil create -volname "Terminalita" -srcfolder "$STAGE" -ov -format UDZO Terminalita.dmg

if [ -n "${SIGN_IDENTITY:-}" ]; then
    codesign --force --timestamp --sign "$SIGN_IDENTITY" Terminalita.dmg

    NOTARY_ARGS=()
    if [ -n "${NOTARY_PROFILE:-}" ]; then
        NOTARY_ARGS=(--keychain-profile "$NOTARY_PROFILE")
    elif [ -n "${NOTARY_KEY:-}" ]; then
        NOTARY_ARGS=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
    fi
    if [ ${#NOTARY_ARGS[@]} -gt 0 ]; then
        xcrun notarytool submit Terminalita.dmg --wait --timeout 45m "${NOTARY_ARGS[@]}"
        # Fails unless Apple accepted the submission.
        xcrun stapler staple Terminalita.dmg
    else
        echo "Signed but NOT notarized: no notary credentials given."
    fi
fi

echo "Built Terminalita.dmg"
