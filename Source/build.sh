#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="../Snowglobe.app/Contents"
mkdir -p "$app/MacOS"
mkdir -p "$app/Resources"
mkdir -p "$app/Resources/Artwork"
cp Artwork/*.png Artwork/*.jpg "$app/Resources/Artwork/"
# Precompute gallery previews so browsing the six buttons never decodes six wallpapers.
for scene in Artwork/scene-*.jpg; do
    preview="$app/Resources/Artwork/thumb-${scene##*/scene-}"
    sips -Z 192 -s formatOptions 95 "$scene" --out "$preview" >/dev/null
done
cp Snowglobe.icns "$app/Resources/"
cp Info.plist "$app/Info.plist"
xcrun clang -fobjc-arc -O2 -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 -framework Cocoa -framework QuartzCore -framework UniformTypeIdentifiers Snowglobe.m -o "$app/MacOS/Snowglobe"
codesign --force --sign - "../Snowglobe.app"
