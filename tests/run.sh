#!/bin/sh
# Pure-logic tests (no Quickshell needed): geometry, undo history, layout
# import/export and widget schemas. Run from the repo root: sh tests/run.sh
set -e
cd "$(dirname "$0")/.."
for t in tests/*.test.js; do echo "== $t"; node "$t"; done
