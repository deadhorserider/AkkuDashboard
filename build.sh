#!/bin/bash
# Baut "Akku Dashboard.app" in ./build. Mit "install" wird die App zusätzlich nach /Applications kopiert.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
APP="build/Akku Dashboard.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/AkkuDashboard "$APP/Contents/MacOS/AkkuDashboard"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Gebaut: $APP"

if [ "${1:-}" = "install" ]; then
    rm -rf "/Applications/Akku Dashboard.app"
    cp -R "$APP" "/Applications/Akku Dashboard.app"
    echo "Installiert: /Applications/Akku Dashboard.app"
fi
