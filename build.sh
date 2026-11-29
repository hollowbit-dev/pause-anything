#!/bin/bash
# Builds dist/Pause Anything.app (ad-hoc signed)
set -e; cd "$(dirname "$0")"
swift build -c release
A="dist/Pause Anything.app"; rm -rf "$A"; mkdir -p "$A/Contents/MacOS"
cp .build/release/PauseAnything "$A/Contents/MacOS/"
cat > "$A/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleName</key><string>Pause Anything</string><key>CFBundleExecutable</key><string>PauseAnything</string>
<key>CFBundleIdentifier</key><string>dev.hollowbit.pauseanything</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string><key>LSUIElement</key><true/><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSHighResolutionCapable</key><true/></dict></plist>
P
codesign -s - --force "$A"; echo "built $A"
