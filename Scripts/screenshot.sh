#!/bin/sh
# Shows a screen of the app as a person would see it. Usage:
#   Scripts/screenshot.sh [product id | cart] [light|dark] [launch arguments...]
# Builds the app, launches it on the simulator, opens the product's detail if an id is given, or
# the cart for "cart", and saves a PNG under .build/screens/. Read that file to look at the screen.
# Any further arguments go to the app, such as -cartContents mug,mug,press once it has a cart.
# TEXT_SIZE sets the text size, such as accessibility-extra-extra-extra-large, the largest; the
# default is large, the system's default.
cd "$(dirname "$0")/.." || exit 1
product=${1:-}; mode=${2:-light}
[ $# -gt 2 ] && shift 2 || set --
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
xcrun simctl ui "$udid" content_size "${TEXT_SIZE:-large}"
xcrun simctl status_bar "$udid" override --time 9:41 >/dev/null 2>&1
bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
xcrun simctl install "$udid" "$app"
case "$product" in
    "") xcrun simctl launch "$udid" "$bundle" "$@" >/dev/null ;;
    cart) xcrun simctl launch "$udid" "$bundle" -openCart YES "$@" >/dev/null ;;
    *) xcrun simctl launch "$udid" "$bundle" -openProduct "$product" "$@" >/dev/null ;;
esac
sleep 4
file=".build/screens/${product:-catalog}-$mode${TEXT_SIZE:+-$TEXT_SIZE}.png"
xcrun simctl io "$udid" screenshot "$file" >/dev/null 2>&1
echo "$file"
