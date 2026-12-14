#!/bin/zsh
set -eu
cd "$(dirname "$0")"
./build.sh
mkdir -p .build dist
stage=$(mktemp -d "$PWD/.build/installer.XXXXXX")
trap 'rm -rf "$stage"' EXIT
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Assets/Info.plist)
result="dist/WindWorks-$version.pkg"
mkdir "$stage/root"
ditto WindWorks.app "$stage/root/WindWorks.app"
pkgbuild --analyze --root "$stage/root" "$stage/contents.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$stage/contents.plist"
pkgbuild --root "$stage/root" --component-plist "$stage/contents.plist" --install-location /Applications --identifier pl.windworks.simulator.pkg --version "$version" "$stage/component.pkg"
productbuild --package "$stage/component.pkg" "$stage/WindWorks.pkg"
pkgutil --payload-files "$stage/component.pkg"
mv "$stage/WindWorks.pkg" "$result"
echo "Utworzono $result"
