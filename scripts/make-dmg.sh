#!/bin/sh
# Packs build/Limitka.app into build/Limitka.dmg, with a link to Applications next to it.
set -eu
cd "$(dirname "$0")/.."

CONTENT=build/dmg
rm -rf "$CONTENT"
mkdir -p "$CONTENT"
ditto build/Limitka.app "$CONTENT/Limitka.app"
ln -s /Applications "$CONTENT/Applications"

hdiutil create -quiet -volname Limitka -srcfolder "$CONTENT" -format UDZO -ov build/Limitka.dmg
rm -rf "$CONTENT"
echo "Built build/Limitka.dmg"
