#!/bin/sh
# Shows a screen of the app as a person would see it. Usage:
#   Scripts/screenshot.sh [product id] [light|dark]
# Builds the app, launches it on the simulator, opens the product's detail if an id is given,
# and saves a PNG under .build/screens/. Read that file to look at the screen.
cd "$(dirname "$0")/.." || exit 1
product=${1:-}; mode=${2:-light}
simulator=${SIMULATOR:-iPhone 18 Pro}
mkdir -p .build/screens .build/check/logs
Scripts/setup.sh >/dev/null 2>&1 || { echo "Scripts/setup.sh failed"; exit 1; }
if ! xcodebuild build -project App/AgenticShopApp.xcodeproj -scheme AgenticShopApp \
    -destination "platform=iOS Simulator,name=$simulator" -derivedDataPath .build/AppDerivedData \
    -quiet >.build/check/logs/screenshot-build.txt 2>&1; then
    echo "The app does not build:"; grep -E "error: " .build/check/logs/screenshot-build.txt | head -10; exit 1
fi
app=$(find .build/AppDerivedData/Build/Products -name AgenticShopApp.app -maxdepth 2 | head -1)
udid=$(xcrun simctl list devices available | grep -F "$simulator (" | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$udid" 2>/dev/null
xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
xcrun simctl ui "$udid" appearance "$mode"
xcrun simctl status_bar "$udid" override --time 9:41 >/dev/null 2>&1
bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
xcrun simctl install "$udid" "$app"
if [ -n "$product" ]; then
    xcrun simctl launch "$udid" "$bundle" -openProduct "$product" >/dev/null
else
    xcrun simctl launch "$udid" "$bundle" >/dev/null
fi
sleep 4
file=".build/screens/${product:-catalog}-$mode.png"
xcrun simctl io "$udid" screenshot "$file" >/dev/null 2>&1
echo "$file"
