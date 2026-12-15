#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build dist
work=$(mktemp -d "$PWD/.build/run.XXXXXXXX")
stage="$work/volume"
app="$stage/RedMoon.app"
mkdir -p "$app/Contents/"{MacOS,Resources} "$work/RedMoon.iconset"
swiftc Sources/Placement.swift Sources/Filter.swift Tests/main.swift -o "$work/tests"
"$work/tests"
swift scripts/icon.swift "$work/RedMoon.iconset"
iconutil -c icns "$work/RedMoon.iconset" -o "$app/Contents/Resources/RedMoon.icns"
cp Info.plist "$app/Contents/"
swiftc -swift-version 6 -O -target "$(uname -m)-apple-macosx13.0" Sources/*.swift -o "$app/Contents/MacOS/RedMoon"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
if [[ ${1:-} == --dmg ]]; then
  version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
  file="dist/RedMoon-$version-$(uname -m).dmg"
  [[ ! -e "$file" && ! -e "$file.sha256" ]] || { echo "Release exists. Move it aside first."; exit 1; }
  ln -s /Applications "$stage/Applications"
  hdiutil create -volname RedMoon -srcfolder "$stage" -fs HFS+ -format UDZO "$file"
  hdiutil verify "$file"
  (cd dist && shasum -a 256 "${file##*/}" > "${file##*/}.sha256")
fi
