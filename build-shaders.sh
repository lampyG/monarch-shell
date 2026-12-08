#!/usr/bin/env bash
# Bake every .frag into a Qt 6 shader pack that ShaderEffect can load.
set -euo pipefail
cd "$(dirname "$0")/shaders"
QSB=/usr/lib/qt6/bin/qsb
for f in *.frag; do
    "$QSB" --qt6 "$f" -o "${f%.frag}.frag.qsb"
    echo "baked $f -> ${f%.frag}.frag.qsb"
done
