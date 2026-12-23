#!/bin/bash
# Builds "Monitor Volume.app" into ./build.
# Usage: bash build.sh              build, install to /Applications and open
#        bash build.sh --no-install build only
set -euo pipefail
cd "$(dirname "$0")"

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "Apple's command line developer tools are required."
    echo "Click Install in the window that opens, then run this script again."
    xcode-select --install
    exit 1
fi

APP="build/Monitor Volume.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp Resources/Info.plist "$APP/Contents/Info.plist"

echo "Building..."
xcrun swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos14.2" \
    Sources/*.swift -o "$APP/Contents/MacOS/MonitorVolume"
codesign --force --sign - "$APP"

if [[ "${1:-}" == "--no-install" ]]; then
    echo "Built: $APP"
    exit 0
fi

# Quit a running copy, otherwise "open" would just bring the old one forward.
pkill -x MonitorVolume && sleep 1 || true
# A rebuilt ad hoc signature invalidates the old Accessibility entry. Clear it
# for this app only so macOS can ask again.
tccutil reset Accessibility local.monitorvolume >/dev/null 2>&1 || true
rm -rf "/Applications/Monitor Volume.app"
cp -R "$APP" /Applications/
open "/Applications/Monitor Volume.app"
echo "Installed. Look for the speaker icon in the menu bar."
