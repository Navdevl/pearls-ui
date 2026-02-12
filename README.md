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

Quick setup script:

```bash
./scripts/install-prerequisites.sh
```

Manual notes:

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
./scripts/build-and-run.sh
```

Build without launching:

```bash
./scripts/build-and-run.sh --no-open
```

Regenerate custom app icon (optional):

```bash
./scripts/generate-app-icon.sh
```

Add app to Login Items:

```bash
./scripts/add-login-item.sh
```

Remove from Login Items:

```bash
./scripts/add-login-item.sh --remove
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
- Settings also include `Test` buttons for midday/evening notifications.
- You can build and run locally without an Apple Developer account.
- Apple Developer account is required for signed/notarized distribution releases.
