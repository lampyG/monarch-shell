#!/usr/bin/env bash
# Shader gate for CI: every shaders/*.frag must compile with qsb, and every one
# must have a committed .frag.qsb (installs do not run qsb). Compiles into a
# temp dir; the committed packs are never touched.
set -uo pipefail
cd "$(dirname "$0")/../shaders"

QSB="${QSB:-}"
if [ -z "$QSB" ]; then
    for c in qsb qsb6 /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb /usr/lib/qt/bin/qsb; do
        if command -v "$c" >/dev/null 2>&1; then QSB="$c"; break; fi
    done
fi
if [ -z "$QSB" ]; then echo "error: qsb not found (set QSB=/path/to/qsb)" >&2; exit 2; fi

# --qt6 exists from Qt 6.5; older qsb (e.g. Ubuntu's 6.4) needs the explicit targets.
if "$QSB" --help 2>&1 | grep -q -- '--qt6'; then FLAGS=(--qt6)
else FLAGS=(--glsl "100 es,120,150" --hlsl 50 --msl 12); fi

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
bad=0; n=0
for f in *.frag; do
    n=$((n + 1))
    if ! "$QSB" "${FLAGS[@]}" "$f" -o "$tmp/$f.qsb" 2>"$tmp/err"; then
        echo "FAIL compile $f"; head -8 "$tmp/err"; bad=$((bad + 1)); continue
    fi
    if [ ! -s "$f.qsb" ]; then echo "FAIL $f has no committed $f.qsb (run ./build-shaders.sh)"; bad=$((bad + 1)); fi
    # A source newer than its pack means someone edited the .frag without re-baking.
    if [ "$f" -nt "$f.qsb" ] && [ -z "${CI:-}" ]; then echo "WARN $f is newer than $f.qsb"; fi
done
echo "checked $n shaders, $bad problems"
[ "$bad" -eq 0 ]
