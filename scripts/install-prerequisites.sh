#!/usr/bin/env bash
set -euo pipefail

if [[ "${OSTYPE:-}" != darwin* ]]; then
  echo "This installer supports macOS only." >&2
  exit 1
fi

log() {
  echo "[prereq] $*"
}

fail() {
  echo "[prereq] ERROR: $*" >&2
  exit 1
}

ensure_clt() {
  if xcode-select -p >/dev/null 2>&1 && xcrun --sdk macosx --show-sdk-path >/dev/null 2>&1; then
    log "Xcode Command Line Tools already available."
    return
  fi

  log "Xcode Command Line Tools not found. Triggering installation prompt..."
  xcode-select --install || true
  fail "Finish Command Line Tools installation, then rerun this script."
}

ensure_homebrew() {
  if command -v brew >/dev/null 2>&1; then
    log "Homebrew found: $(command -v brew)"
    return
  fi

  fail "Homebrew is required. Install it from https://brew.sh and rerun this script."
}

ensure_brew_package() {
  local package="$1"

  if brew list --versions "$package" >/dev/null 2>&1; then
    log "$package already installed."
  else
    log "Installing $package..."
    brew install "$package"
  fi
}

verify_tools() {
  local swiftc_path
  if [[ -x "/opt/homebrew/opt/swift/bin/swiftc" ]]; then
    swiftc_path="/opt/homebrew/opt/swift/bin/swiftc"
  elif command -v swiftc >/dev/null 2>&1; then
    swiftc_path="$(command -v swiftc)"
  else
    fail "swiftc is still unavailable after installation."
  fi

  command -v xcodegen >/dev/null 2>&1 || fail "xcodegen is not available after installation."

  log "swiftc: $swiftc_path"
  log "xcodegen: $(command -v xcodegen)"
}

main() {
  log "Checking prerequisites for Pearls UI..."
  ensure_clt
  ensure_homebrew

  ensure_brew_package swift
  ensure_brew_package xcodegen

  verify_tools

  cat <<'DONE'

Setup complete.
Next steps:
  1) ./scripts/build-and-run.sh
  2) (optional) xcodegen generate && open PearlsUI.xcodeproj
DONE
}

main "$@"
