#!/usr/bin/env bash
set -euo pipefail

if [[ "${OSTYPE:-}" != darwin* ]]; then
  echo "This script supports macOS only." >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ACTION="add"
ITEM_NAME="PearlsUI"
APP_PATH="$REPO_ROOT/dist/PearlsUI.app"
HIDDEN="false"

usage() {
  cat <<USAGE
Usage: ./scripts/add-login-item.sh [options]

Options:
  --remove               Remove login item instead of adding it
  --hidden               Add login item as hidden
  --app-path <path>      Path to .app bundle (default: dist/PearlsUI.app)
  --name <name>          Login item name (default: PearlsUI)
  -h, --help             Show this help
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --remove)
      ACTION="remove"
      shift
      ;;
    --hidden)
      HIDDEN="true"
      shift
      ;;
    --app-path)
      APP_PATH="${2:-}"
      if [[ -z "$APP_PATH" ]]; then
        echo "Missing value for --app-path" >&2
        exit 1
      fi
      shift 2
      ;;
    --name)
      ITEM_NAME="${2:-}"
      if [[ -z "$ITEM_NAME" ]]; then
        echo "Missing value for --name" >&2
        exit 1
      fi
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ "$ACTION" == "add" ]]; then
  if [[ ! -d "$APP_PATH" ]]; then
    echo "App bundle not found: $APP_PATH" >&2
    echo "Build first with ./scripts/build-and-run.sh" >&2
    exit 1
  fi
  APP_PATH="$(cd "$(dirname "$APP_PATH")" && pwd)/$(basename "$APP_PATH")"
fi

osascript <<'APPLESCRIPT' "$ACTION" "$ITEM_NAME" "$APP_PATH" "$HIDDEN"
on run argv
    set actionType to item 1 of argv
    set itemName to item 2 of argv
    set itemPath to item 3 of argv
    set hiddenString to item 4 of argv
    set hiddenFlag to false

    if hiddenString is "true" then
        set hiddenFlag to true
    end if

    tell application "System Events"
        if actionType is "remove" then
            if exists login item itemName then
                delete login item itemName
                return "Removed login item: " & itemName
            else
                return "Login item not found: " & itemName
            end if
        else
            if exists login item itemName then
                delete login item itemName
            end if

            make login item at end with properties {name:itemName, path:itemPath, hidden:hiddenFlag}
            return "Added login item: " & itemName & " -> " & itemPath
        end if
    end tell
end run
APPLESCRIPT
