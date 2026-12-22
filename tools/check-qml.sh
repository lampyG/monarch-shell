#!/usr/bin/env bash
# Syntax check for every QML file. Quickshell's own modules (Quickshell.*, qs.*)
# are not installed in CI, so import/type warnings are expected and ignored;
# only structural problems fail the run: syntax errors and duplicated names.
# qmllint: `qmllint` (Qt 6) or `pyside6-qmllint`/PySide6's bundled binary.
set -uo pipefail
cd "$(dirname "$0")/.."

LINT="${QMLLINT:-}"
if [ -z "$LINT" ]; then
    for c in qmllint qmllint6 /usr/lib/qt6/bin/qmllint pyside6-qmllint; do
        if command -v "$c" >/dev/null 2>&1; then LINT="$c"; break; fi
    done
fi
if [ -z "$LINT" ]; then echo "error: qmllint not found (set QMLLINT=/path/to/qmllint)" >&2; exit 2; fi

bad=0; n=0
while IFS= read -r f; do
    n=$((n + 1))
    out=$("$LINT" "$f" 2>&1)
    # qmllint reports syntax problems as `Warning: ... [syntax]`; the
    # import/unqualified/type categories are noise without Quickshell installed.
    pat='^(Error:|.*\[(syntax|duplicated-name)\])'
    if printf '%s\n' "$out" | grep -E "$pat" >/dev/null; then
        echo "FAIL $f"; printf '%s\n' "$out" | grep -E -A3 "$pat" | head -12
        bad=$((bad + 1))
    fi
done < <(find . -name '*.qml' -not -path './.git/*' | sort)
echo "checked $n QML files, $bad with errors"
[ "$bad" -eq 0 ]
