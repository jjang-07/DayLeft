#!/bin/bash
# Builds DayLeft, replaces the copy in /Applications and opens it.
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID="com.jjang07.DayLeft"
DEST="/Applications/DayLeft.app"

scripts/build.sh

# Asks every running copy to quit, then waits up to 10 seconds for them to exit.
echo "▸ Quitting DayLeft if it is running"
osascript -l JavaScript - "$BUNDLE_ID" <<'JS'
ObjC.import('AppKit');
function run([id]) {
  const running = () => $.NSRunningApplication.runningApplicationsWithBundleIdentifier(id).js;
  running().forEach(app => app.terminate);
  for (let i = 0; i < 50 && running().length > 0; i++) delay(0.2);
  if (running().length > 0) throw new Error('DayLeft did not quit. Quit it yourself, then try again.');
}
JS

echo "▸ Installing"
rm -rf "$DEST"
ditto build/DayLeft.app "$DEST"
open "$DEST"
echo "✓ $DEST"
