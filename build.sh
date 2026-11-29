#!/bin/bash
# Builds dist/Pause Anything.app (Apple Silicon + Intel, ad-hoc signed) and, with "dmg", the installer.
set -e; cd "$(dirname "$0")"; V=1.0.0
for a in arm64 x86_64; do swift build -c release --triple $a-apple-macosx14.0 --scratch-path .build/$a; done
A="dist/Pause Anything.app"; rm -rf "$A"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
lipo -create .build/arm64/release/PauseAnything .build/x86_64/release/PauseAnything -output "$A/Contents/MacOS/PauseAnything"
cp assets/icon.icns LICENSE assets/HotKey-LICENSE.txt "$A/Contents/Resources/"
cat > "$A/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleName</key><string>Pause Anything</string><key>CFBundleExecutable</key><string>PauseAnything</string>
<key>CFBundleIdentifier</key><string>dev.hollowbit.pauseanything</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleIconFile</key><string>icon</string>
<key>CFBundleShortVersionString</key><string>$V</string><key>CFBundleVersion</key><string>$V</string><key>LSUIElement</key><true/><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSHighResolutionCapable</key><true/><key>NSHumanReadableCopyright</key><string>Hollowbit Studio</string></dict></plist>
P
codesign -s - --force "$A"; echo "built $A"
if [ "$1" = dmg ]; then T=$(mktemp -d); cp -R "$A" "$T/"; ln -s /Applications "$T/Applications"
  hdiutil create -quiet -ov -volname "Pause Anything" -srcfolder "$T" -format UDZO "dist/PauseAnything-$V-mac.dmg"; rm -r "$T"; ls -l dist/*.dmg; fi
