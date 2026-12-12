#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=".build/Spotify 线路开关.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" .build/Switch.iconset
cp Resources/Info.plist "$app/Contents/"
swift Scripts/Icon.swift
iconutil -c icns .build/Switch.iconset -o "$app/Contents/Resources/Switch.icns"
for arch in arm64 x86_64; do
    swiftc -swift-version 5 -O -target "$arch-apple-macosx13.0" -module-name SpotifySwitch \
        -file-prefix-map "$PWD"=. Sources/*.swift -o ".build/SpotifySwitch-$arch"
done
lipo -create .build/SpotifySwitch-arm64 .build/SpotifySwitch-x86_64 -output "$app/Contents/MacOS/SpotifySwitch"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
