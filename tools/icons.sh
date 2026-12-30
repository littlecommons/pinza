#!/bin/zsh
# Draws the icons and puts the chosen one in the app: tools/icons.sh [pinza|tendal|perchero]
set -e
cd "$(dirname "$0")/.."; mkdir -p work
[[ work/make-icon -nt tools/make-icon.swift ]] || swiftc -O tools/make-icon.swift -o work/make-icon
for n in pinza tendal perchero; do work/make-icon $n work/icons/$n; done
work/make-icon ${1:-pinza} App/Assets.xcassets/AppIcon.appiconset
echo "icon: ${1:-pinza}"
