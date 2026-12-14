#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
app="$PWD/WindWorks.app"
mkdir -p .build
checksum=$(shasum -a 256 Sources/*.swift Assets/* build.sh | shasum -a 256)
if [[ -x "$app/Contents/MacOS/WindWorks" && -f .build/version && "$(<.build/version)" == "$checksum" ]]; then
    echo "WindWorks jest aktualny."
    exit 0
fi
echo "Buduję WindWorks dla Apple Silicon…"
stage=$(mktemp -d "$PWD/.build/package.XXXXXX")
trap 'rm -rf "$stage"' EXIT
contents="$stage/WindWorks.app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
swiftc -target arm64-apple-macos14.0 -O -whole-module-optimization -module-cache-path .build/modules Sources/*.swift -o "$contents/MacOS/WindWorks"
cp Assets/Info.plist "$contents/Info.plist"
cp Assets/WindWorks.icns "$contents/Resources/"
codesign --force --sign - "$stage/WindWorks.app"
codesign --verify --strict "$stage/WindWorks.app"
if [[ -d "$app" ]]; then mv "$app" "$stage/previous.app"; fi
mv "$stage/WindWorks.app" "$app"
print -r -- "$checksum" > .build/version
echo "Gotowe."
