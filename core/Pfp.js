.pragma library

// Profile picture helpers: path validation, safe stored filenames, and the
// small shell scripts executed by ProfileState. Nothing here touches the disk.

var MAX_PATH = 1024
var EXTS = [".png", ".jpg", ".jpeg", ".webp", ".bmp"]

function validPath(p) {
    if (typeof p !== "string" || !p || p.length >= MAX_PATH) return ""
    if (p.charAt(0) !== "/" || p.indexOf("..") >= 0 || /[\u0000-\u001f]/.test(p)) return ""
    var lower = p.toLowerCase()
    for (var i = 0; i < EXTS.length; i++)
        if (lower.slice(-EXTS[i].length) === EXTS[i]) return p
    return ""
}

function slug(name) {
    var s = String(name === undefined || name === null ? "" : name)
        .toLowerCase().replace(/[^a-z0-9_-]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 40)
    return s || "pfp"
}

function storedPath(dir, name) { return dir + "/" + slug(name) + ".png" }

// Convert/copy a chosen image into dst (PNG) and mirror it to the face file.
// Every user-controlled value is passed as a positional argument, never interpolated.
function setScript() {
    return [
        "umask 077",
        'src=$1; dst=$2; face=$3',
        'mkdir -p "$(dirname "$dst")" "$(dirname "$face")" || exit 1',
        'tmp="$dst.tmp.$$"',
        'if command -v magick >/dev/null 2>&1; then',
        '  magick "$src" -auto-orient -resize "512x512>" "png:$tmp" || exit 1',
        'elif command -v convert >/dev/null 2>&1; then',
        '  convert "$src" -auto-orient -resize "512x512>" "png:$tmp" || exit 1',
        'else',
        '  cp -f "$src" "$tmp" || exit 1',
        "fi",
        'mv -f "$tmp" "$dst" || exit 1',
        'cp -f "$dst" "$face.tmp.$$" && mv -f "$face.tmp.$$" "$face" || exit 1'
    ].join("\n")
}

// Mirror src into the face file, or clear the face file when src is empty.
// Writes through a temp file so readers never see a half-written image.
function syncScript() {
    return [
        "umask 077",
        'src=$1; face=$2',
        'mkdir -p "$(dirname "$face")" || exit 1',
        'if [ -n "$src" ] && [ -f "$src" ]; then',
        '  cp -f "$src" "$face.tmp.$$" && mv -f "$face.tmp.$$" "$face" || exit 1',
        'else',
        '  rm -f "$face" || exit 1',
        "fi"
    ].join("\n")
}

// Adopt an existing ~/.face/pfp.png as the Default picture on first load.
function adoptScript() {
    return [
        "umask 077",
        'face=$1; dst=$2',
        '[ -f "$face" ] || exit 1',
        '[ -f "$dst" ] && exit 1',
        'mkdir -p "$(dirname "$dst")" || exit 1',
        'cp -f "$face" "$dst" || exit 1'
    ].join("\n")
}

function removeScript() { return 'umask 077; rm -f "$1"' }

if (typeof module !== "undefined") module.exports = {
    MAX_PATH: MAX_PATH, EXTS: EXTS, validPath: validPath, slug: slug,
    storedPath: storedPath, setScript: setScript, syncScript: syncScript,
    adoptScript: adoptScript, removeScript: removeScript
}
