#!/bin/bash
# Builds build/DayLeft.app without Xcode, using only the Command Line Tools (swiftc + codesign).
# Set CODESIGN_IDENTITY to choose a signing identity.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/DayLeft.app"
ICON="Resources/AppIcon.icns"
VERSION="0.1"; BUILD="1"

[ -f "$ICON" ] || { echo "✗ Missing icon: $PWD/$ICON" >&2; exit 1; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "▸ Compiling"
# Main-actor default isolation + approachable concurrency, same as MacLock.
xcrun swiftc -target arm64-apple-macosx26.0 -swift-version 6 -O -whole-module-optimization \
  -module-name DayLeft -parse-as-library \
  -default-isolation MainActor \
  -enable-upcoming-feature NonisolatedNonsendingByDefault \
  -enable-upcoming-feature InferIsolatedConformances \
  $(find App Core -name '*.swift') \
  -o "$APP/Contents/MacOS/DayLeft"

echo "▸ Bundling"
cp "$ICON" "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleIdentifier</key><string>com.jjang07.DayLeft</string>
	<key>CFBundleName</key><string>DayLeft</string>
	<key>CFBundleDisplayName</key><string>DayLeft</string>
	<key>CFBundleExecutable</key><string>DayLeft</string>
	<key>CFBundleIconFile</key><string>AppIcon</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>$VERSION</string>
	<key>CFBundleVersion</key><string>$BUILD</string>
	<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
	<key>LSMinimumSystemVersion</key><string>26.0</string>
	<key>LSUIElement</key><true/>
	<key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
	<key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
plutil -lint -s "$APP/Contents/Info.plist"

# $CODESIGN_IDENTITY, else the first Apple Development certificate, else ad hoc ("-").
IDENTITY="${CODESIGN_IDENTITY:-}"
if [ -z "$IDENTITY" ]; then
  IDENTITY=$(security find-identity -v -p codesigning | awk '/"Apple Development/ && !n++ { print $2 }')
fi
IDENTITY="${IDENTITY:--}"

echo "▸ Signing ($IDENTITY)"
codesign --force --options runtime --timestamp=none --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict "$APP"
echo "✓ $APP"
