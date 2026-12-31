#!/bin/zsh
# Builds once, then runs every suite at the same time. Prints only what matters, and fails when any suite does.
cd "$(dirname "$0")/../Kit" || exit 1
swift build --build-tests > /dev/null 2>&1 || { swift build --build-tests 2>&1 | grep -E "error:" | sort -u; exit 1 }
out=$(mktemp -d); failed=0; suites=(Model Drawings Storage Exchange Rows)
for s in $suites; do { swift test --skip-build --filter "${s}Tests" > "$out/$s" 2>&1 && touch "$out/$s.passed" } & done
wait
for s in $suites; do
  echo "== $s"; grep -E "✘|↳|kinds|Test run with [1-9]|Fatal" "$out/$s" | grep -v "Library Version\|Target Platform" | cut -c1-300 | tail -${LINES_EACH:-14}
  [[ -e "$out/$s.passed" ]] || { echo "$s failed"; failed=1 }
done
exit $failed
