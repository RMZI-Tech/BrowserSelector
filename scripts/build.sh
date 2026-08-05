#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="Browser Selector"
EXEC_NAME="BrowserSelector"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"
CONTENTS="$APP/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

echo "Building ${EXEC_NAME}..."
swift build -c release

BIN="$(swift build -c release --show-bin-path)/${EXEC_NAME}"

echo "Assembling ${APP_NAME}.app..."
rm -rf "$APP"
mkdir -p "$MACOS" "$RESOURCES"
cp "$BIN" "$MACOS/$EXEC_NAME"
cp "$ROOT/Resources/Info.plist" "$CONTENTS/Info.plist"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP" 2>/dev/null || true
fi

if [[ -x "$LSREGISTER" ]]; then
  "$LSREGISTER" -f "$APP"
fi

echo "Built: $APP"

if [[ "${SKIP_INSTALL:-}" != "1" ]]; then
  DEST="$INSTALL_DIR/$APP_NAME.app"
  echo "Installing to $DEST..."
  rm -rf "$DEST"
  cp -R "$APP" "$DEST"
  if [[ -x "$LSREGISTER" ]]; then
    "$LSREGISTER" -f "$DEST"
  fi
  echo "Installed: $DEST"
fi

echo
echo "Next:"
echo "  System Settings -> Desktop & Dock -> Default web browser -> Browser Selector"
echo "  Then click any http/https link."
