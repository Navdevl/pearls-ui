#!/usr/bin/env bash
set -euo pipefail

if [[ "${OSTYPE:-}" != darwin* ]]; then
  echo "This script supports macOS only." >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

APP_NAME="PearlsUI"
BUNDLE_ID="com.naveen.pearlsui"
MIN_MACOS="14.0"
BUILD_DIR="$REPO_ROOT/build"
DIST_DIR="$REPO_ROOT/dist"
APP_DIR="$DIST_DIR/${APP_NAME}.app"
BINARY_PATH="$BUILD_DIR/$APP_NAME"
ICON_FILE="$REPO_ROOT/App/Resources/AppIcon.icns"

NO_OPEN=false
if [[ "${1:-}" == "--no-open" ]]; then
  NO_OPEN=true
fi

if command -v xcrun >/dev/null 2>&1; then
  SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
else
  echo "xcrun not found. Install Xcode Command Line Tools first." >&2
  exit 1
fi

if [[ -x "/opt/homebrew/opt/swift/bin/swiftc" ]]; then
  SWIFTC="/opt/homebrew/opt/swift/bin/swiftc"
elif command -v swiftc >/dev/null 2>&1; then
  SWIFTC="$(command -v swiftc)"
else
  echo "swiftc not found. Install Swift toolchain (e.g. 'brew install swift')." >&2
  exit 1
fi

echo "Using swift compiler: $SWIFTC"
echo "Using macOS SDK: $SDK_PATH"

mkdir -p "$BUILD_DIR" "$DIST_DIR"

"$SWIFTC" \
  -sdk "$SDK_PATH" \
  -target arm64-apple-macosx14.0 \
  -framework SwiftUI \
  -framework AppKit \
  -framework Combine \
  -framework Foundation \
  -framework UserNotifications \
  App/*.swift Features/DailyJournal/*.swift Core/Notes/*.swift Core/Settings/*.swift Core/Notifications/*.swift \
  -o "$BINARY_PATH"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BINARY_PATH" "$APP_DIR/Contents/MacOS/$APP_NAME"
if [[ -f "$ICON_FILE" ]]; then
  cp "$ICON_FILE" "$APP_DIR/Contents/Resources/AppIcon.icns"
else
  echo "Warning: $ICON_FILE not found. App will use default icon."
fi

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "https://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>${APP_NAME}</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>${APP_NAME}</string>
  <key>CFBundleDisplayName</key><string>Pearls UI</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleIconFile</key><string>AppIcon.icns</string>
  <key>LSMinimumSystemVersion</key><string>${MIN_MACOS}</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_DIR"

echo "Built app: $APP_DIR"

if [[ "$NO_OPEN" == false ]]; then
  open "$APP_DIR"
  echo "Launched $APP_NAME"
fi
