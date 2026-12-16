#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
mkdir -p build/release
for arch in arm64 x86_64; do
    if [[ "$arch" == arm64 ]]; then chip=AppleSilicon; else chip=Intel; fi
    image="build/release/MagicZoom-$chip.dmg"
    payload=$(mktemp -d "$PWD/build/image.XXXXXX")
    ditto --norsrc --noextattr "build/$arch/MagicZoom.app" "$payload/MagicZoom.app"
    ln -s /Applications "$payload/Applications"
    codesign --verify --strict "$payload/MagicZoom.app"
    hdiutil create -ov -volname "MagicZoom $version $chip" -srcfolder "$payload" -fs HFS+ -format UDZO "$image"
    if [[ -n "${SIGN_IDENTITY:-}" ]]; then
        codesign --sign "$SIGN_IDENTITY" --timestamp --identifier "io.github.qi-tony.MagicZoom.$arch.dmg" "$image"
        codesign --verify --strict "$image"
    fi
    hdiutil verify "$image"
done
cd build/release
shasum -a 256 MagicZoom-AppleSilicon.dmg MagicZoom-Intel.dmg | tee SHA256SUMS.txt
