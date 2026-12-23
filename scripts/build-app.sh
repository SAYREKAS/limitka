#!/bin/sh
# Builds build/Limitka.app. With --install, also copies it to /Applications and opens it.
#
# VERSION=1.2.3 sets the version. UNIVERSAL=1 builds for Apple silicon and Intel
# together, which needs the full Xcode.
set -eu
cd "$(dirname "$0")/.."

VERSION=${VERSION:-0.1.0}
APP=build/Limitka.app

set -- "${1:-}" -c release
if [ "${UNIVERSAL:-}" = 1 ]; then set -- "$@" --arch arm64 --arch x86_64; fi
MODE=$1
shift

swift build "$@" --product Limitka
BIN=$(swift build "$@" --show-bin-path)/Limitka

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
# macOS picks the look of standard controls by the SDK version in the binary, and
# SwiftPM may record the deployment target there instead.
xcrun vtool -set-build-version macos 13.0 "$(xcrun --sdk macosx --show-sdk-version)" -replace \
  -output "$APP/Contents/MacOS/Limitka" "$BIN"
chmod +x "$APP/Contents/MacOS/Limitka"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>io.github.limitka</string>
  <key>CFBundleName</key><string>Limitka</string>
  <key>CFBundleExecutable</key><string>Limitka</string>
  <key>CFBundleIconFile</key><string>Limitka</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>uk</string></array>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
ICONSET=build/Limitka.iconset
swift scripts/make-icon.swift "$ICONSET"
mkdir -p "$APP/Contents/Resources"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Limitka.icns"

# The hardened runtime stops other programs from injecting code into the app.
# Without an Apple certificate macOS knows a build only by its hash, and refuses to launch
# another copy at login. The fixed requirement lets it recognise every build of Limitka.
codesign --force --options runtime --sign - \
  -r='designated => identifier "io.github.limitka"' "$APP"
echo "Built $APP"

if [ "$MODE" = "--install" ]; then
  pkill -x Limitka 2>/dev/null || true
  rm -rf /Applications/Limitka.app
  cp -R "$APP" /Applications/
  open /Applications/Limitka.app
fi
