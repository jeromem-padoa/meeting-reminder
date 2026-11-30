#!/usr/bin/env bash
# Compile MeetingReminder.app. Utilisation :
#   ./build.sh            -> build/MeetingReminder.app
#   ./build.sh --install  -> idem + copie dans /Applications et lancement
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="MeetingReminder"
APP="build/$APP_NAME.app"

echo "▸ Compilation (release)…"
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

echo "▸ Assemblage du bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
cp Resources/Info.plist "$APP/Contents/Info.plist"

echo "▸ Signature ad hoc…"
codesign --force --sign - --timestamp=none "$APP"

echo "✓ $APP"

if [[ "${1:-}" == "--install" ]]; then
  echo "▸ Installation dans /Applications…"
  pkill -x "$APP_NAME" 2>/dev/null || true
  rm -rf "/Applications/$APP_NAME.app"
  cp -R "$APP" /Applications/
  open "/Applications/$APP_NAME.app"
  echo "✓ Lancé depuis /Applications/$APP_NAME.app"
fi
