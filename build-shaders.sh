#!/usr/bin/env bash
# Bake every shaders/*.frag into a Qt 6 shader pack (*.frag.qsb) that
# ShaderEffect can load. Only needed after editing a .frag file; the baked
# packs are committed so a normal install does not need qsb.
set -euo pipefail
cd "$(dirname "$0")/shaders"

QSB=""
for candidate in qsb qsb6 /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb /usr/lib/qt/bin/qsb; do
    if command -v "$candidate" >/dev/null 2>&1; then QSB="$candidate"; break; fi
done
if [ -z "$QSB" ]; then
    echo "error: qsb not found. Install Qt 6 shader tools (e.g. qt6-shadertools)." >&2
    exit 1
fi

for f in *.frag; do
    "$QSB" --qt6 "$f" -o "${f%.frag}.frag.qsb"
    echo "baked $f -> ${f%.frag}.frag.qsb"
done
