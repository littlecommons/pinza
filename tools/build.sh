#!/bin/zsh
# Builds the app for the simulator (or `tools/build.sh device`) and prints only what matters.
cd "${0:h}/.."
python3 generate_project.py >/dev/null || exit 1
to='generic/platform=iOS Simulator'; [[ $1 == device ]] && to='generic/platform=iOS'
extra=(ARCHS=arm64); [[ "$*" == *release* ]] && extra+=(-configuration Release)
xcodebuild -project Project.xcodeproj -scheme App -destination "$to" -derivedDataPath build "${extra[@]}" build > build.log 2>&1; r=$?
grep -E "(error|warning):" build.log | grep -E "^/" | grep -v "Metadata extraction" | sort -u | sed "s|$PWD/||" | head -${LINES_SHOWN:-60}
[[ $r == 0 ]] && echo "built" || echo "FAILED"; exit $r
