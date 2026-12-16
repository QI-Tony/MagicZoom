#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p build/MagicZoom.iconset
swift=(xcrun swiftc -swift-version 5 -module-cache-path build/ModuleCache)
args=(-import-objc-header Sources/Mouse.h -framework IOKit -framework CoreGraphics)
xcrun clang -Wall -O2 -fblocks -c Sources/Mouse.c -o build/Mouse.o
"${swift[@]}" "${args[@]}" build/Mouse.o Sources/Pinch.swift Sources/Permissions.swift Tests/main.swift -o build/Tests
build/Tests
"${swift[@]}" Tests/Icon.swift -o build/Icon
build/Icon
plutil -lint Info.plist Resources/*.lproj/*.strings
for arch in arm64 x86_64; do
    target="$arch-apple-macosx$MACOSX_DEPLOYMENT_TARGET"
    work=$(mktemp -d "$PWD/build/stage.XXXXXX")
    app="$work/MagicZoom.app"
    resources="$app/Contents/Resources"
    bin="$app/Contents/MacOS/MagicZoom"
    mkdir -p "$app/Contents/MacOS" "$resources" "build/$arch"
    cp Info.plist "$app/Contents/"
    cp -R Resources/*.lproj LICENSE build/MagicZoom.icns "$resources/"
    xcrun clang -Wall -O2 -fblocks -target "$target" -c Sources/Mouse.c -o "build/Mouse-$arch.o"
    "${swift[@]}" -O -target "$target" "${args[@]}" "build/Mouse-$arch.o" Sources/*.swift -o "$bin"
    [[ "$(xcrun lipo -archs "$bin")" == "$arch" ]]
    if [[ -n "${SIGN_IDENTITY:-}" ]]; then
        codesign --force --sign "$SIGN_IDENTITY" --options runtime --timestamp "$app"
        codesign -dv --verbose=4 "$app" 2>&1 | grep '^Authority=Developer ID Application:'
    else
        codesign --force --sign - --timestamp=none "$app"
    fi
    codesign --verify --strict --verbose=2 "$app"
    if [[ "$(uname -m)" == "$arch" ]]; then
        "$bin" --check-localization -AppleLanguages '(en)' | grep -Fx 'Ready'
        "$bin" --check-localization -AppleLanguages '(zh-Hans)' | grep -Fx '已就绪'
    fi
    if [[ -e "build/$arch/MagicZoom.app" ]]; then
        mv "build/$arch/MagicZoom.app" "$work/previous.app"
    fi
    mv "$app" "build/$arch/"
    echo "$PWD/build/$arch/MagicZoom.app"
done
