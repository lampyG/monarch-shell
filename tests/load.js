// Loads QML `.pragma library` JS files under node by stripping the pragma.
const fs = require("fs"), path = require("path")
module.exports = function load(rel) {
    const file = path.join(__dirname, "..", rel)
    const src = fs.readFileSync(file, "utf8").replace(/^\s*\.pragma\s+library\s*$/m, "")
    const m = { exports: {} }
    new Function("module", src)(m)
    return m.exports
}
