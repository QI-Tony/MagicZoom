#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to the Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to the notarytool keychain profile name}"
if [[ $# == 0 ]]; then
    ./package.sh
    for chip in AppleSilicon Intel; do
        file="build/release/MagicZoom-$chip.dmg"
        record="build/notary-$chip.json"
        xcrun notarytool submit "$file" -p "$NOTARY_PROFILE" --output-format json > "$record"
        echo "$chip submission: $(plutil -extract id raw "$record")"
    done
elif [[ "$*" != "--resume" ]]; then
    echo 'Usage: ./notarize.sh [--resume]' >&2
    exit 2
fi
for chip in AppleSilicon Intel; do
    id=$(plutil -extract id raw "build/notary-$chip.json")
    file="build/release/MagicZoom-$chip.dmg"
    xcrun notarytool wait "$id" -p "$NOTARY_PROFILE" --output-format json > "build/status-$chip.json"
    if [[ "$(plutil -extract status raw "build/status-$chip.json")" != Accepted ]]; then
        xcrun notarytool log "$id" -p "$NOTARY_PROFILE" "build/issues-$chip.json"
        exit 1
    fi
    xcrun stapler staple "$file"
    xcrun stapler validate "$file"
    codesign --verify --strict "$file"
    spctl --assess --type open --context context:primary-signature --verbose=4 "$file"
done
cd build/release
shasum -a 256 MagicZoom-AppleSilicon.dmg MagicZoom-Intel.dmg | tee SHA256SUMS.txt
