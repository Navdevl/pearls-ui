# Pearls UI

A native macOS menu bar app for managing Obsidian daily journal notes.

## What It Does

- Reads/writes daily markdown files (`YYYY-MM-DD.md`) in your vault folder
- Tracks `Planned` checklist items
- Captures `Adhoc` bullet entries
- Stores a `Verdict` (`Good` / `Bad`) with optional note
- Shows daily progress as `done/total` in the menu bar
- Sends configurable daily reminders (default: 12:00 and 17:00)

## Project Layout

- `App/` app entrypoint
- `Features/DailyJournal/` popover UI + view model
- `Core/Notes/` markdown parsing/serialization, repository, file watcher
- `Core/Notifications/` local reminder scheduling
- `Core/Settings/` persisted settings
- `Tests/` unit tests

## Prerequisites

Option A (recommended): Full Xcode
- Install Xcode from the Mac App Store
- `xcode-select -s /Applications/Xcode.app/Contents/Developer`

Option B (works in this repo): Homebrew Swift toolchain
- `brew install swift`

For project generation:
- `brew install xcodegen`

## Build and Run (CLI)

From repo root:

```bash
mkdir -p build dist
SDK=$(xcrun --sdk macosx --show-sdk-path)

/opt/homebrew/opt/swift/bin/swiftc \
  -sdk "$SDK" \
  -target arm64-apple-macosx14.0 \
  -framework SwiftUI \
  -framework AppKit \
  -framework Combine \
  -framework Foundation \
  -framework UserNotifications \
  App/*.swift Features/DailyJournal/*.swift Core/Notes/*.swift Core/Settings/*.swift Core/Notifications/*.swift \
  -o build/PearlsUI

APP_DIR="dist/PearlsUI.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp build/PearlsUI "$APP_DIR/Contents/MacOS/PearlsUI"

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "https://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>PearlsUI</string>
  <key>CFBundleIdentifier</key><string>com.naveen.pearlsui</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>PearlsUI</string>
  <key>CFBundleDisplayName</key><string>Pearls UI</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_DIR"
open "$APP_DIR"
```

## Build and Run (Xcode)

```bash
xcodegen generate
open PearlsUI.xcodeproj
```

Then run the `PearlsUI` scheme.

## Notes

- Notifications require macOS permission for the app.
- Settings include vault path, reminder times, and reminder messages.
- Login item setup can be done via System Settings or AppleScript.
