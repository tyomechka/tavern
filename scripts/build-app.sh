#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "=== 1. Generating Artwork ==="
swift "$ROOT/scripts/generate-artwork.swift" "$ROOT/Sources/Tavern/Resources"

echo "=== 2. Building Release Binaries (Tavern + tavern-screenshot-helper) ==="
swift build -c release

echo "=== 3. Creating AppIcon.icns ==="
ICONSET="$ROOT/.build/Tavern.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
SRC_PNG="$ROOT/Sources/Tavern/Resources/AppIcon.png"
for sz in 16 32 128 256 512; do
  sips -z $sz $sz "$SRC_PNG" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
  sz2=$((sz * 2))
  sips -z $sz2 $sz2 "$SRC_PNG" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
done
ICNS="$ROOT/.build/AppIcon.icns"
iconutil -c icns "$ICONSET" -o "$ICNS"

echo "=== 4. Packaging build/Tavern.app ==="
APP="$ROOT/build/Tavern.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$ROOT/.build/release/Tavern" "$APP/Contents/MacOS/Tavern"
cp "$ROOT/.build/release/tavern-screenshot-helper" "$APP/Contents/MacOS/tavern-screenshot-helper"
chmod +x "$APP/Contents/MacOS/Tavern" "$APP/Contents/MacOS/tavern-screenshot-helper"

cp "$ICNS" "$APP/Contents/Resources/AppIcon.icns"
# Copy SwiftPM resource bundle so Bundle.module finds AppIcon.png & HeroArt.png inside Tavern.app
if [ -d "$ROOT/.build/release/Tavern_Tavern.bundle" ]; then
  cp -R "$ROOT/.build/release/Tavern_Tavern.bundle" "$APP/Contents/Resources/"
fi

cat <<'PLIST' > "$APP/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>Tavern</string>
    <key>CFBundleExecutable</key>
    <string>Tavern</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.tavern.launcher</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Tavern</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

# Ad-hoc codesign so macOS launches cleanly without Gatekeeper hiccups locally
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

echo "=== Built: $APP ==="
du -sh "$APP"
