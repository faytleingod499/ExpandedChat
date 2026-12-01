#!/bin/bash
# Makes the Thunderstore zip from package/ (rebuild package/ExpandedChat/ExpandedChat.pck first with pack.gd, see the README):
#   out/ExpandedChat-<version>.zip
set -e
cd "$(dirname "$0")"
mkdir -p out
V=$(python3 -c "import json;print(json.load(open('thunderstore/manifest.json'))['version_number'])")
rm -f out/ExpandedChat-$V.zip
T=$(mktemp -d)
cp thunderstore/manifest.json thunderstore/README.md thunderstore/CHANGELOG.md thunderstore/icon.png $T/
cp LICENSE $T/
mkdir -p $T/GDWeave/mods/ExpandedChat
cp package/ExpandedChat/manifest.json package/ExpandedChat/ExpandedChat.pck $T/GDWeave/mods/ExpandedChat/
(cd $T && zip -qr - .) > out/ExpandedChat-$V.zip
rm -rf $T
echo "out/ExpandedChat-$V.zip"
