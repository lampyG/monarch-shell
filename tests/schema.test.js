const assert = require("assert")
const S = require("./load.js")("core/WidgetSchema.js")
let n = 0
function t(name, fn) { fn(); n++; console.log("ok  " + name) }
const schema = [
    { key: "mode", type: "choice", default: "bars", options: [{ value: "bars" }, { value: "wave" }] },
    { key: "h24", type: "bool", default: true },
    { key: "size", type: "number", default: 40, min: 20, max: 80, step: 4 },
    { key: "label", type: "text", default: "", maxLength: 5 }
]
t("defaults", () => assert.deepStrictEqual(S.defaults(schema), { mode: "bars", h24: true, size: 40, label: "" }))
t("choice falls back", () => assert.strictEqual(S.coerce(schema, { mode: "evil" }).mode, "bars"))
t("number clamped + stepped", () => {
    assert.strictEqual(S.coerce(schema, { size: 999 }).size, 80)
    assert.strictEqual(S.coerce(schema, { size: 1 }).size, 20)
    assert.strictEqual(S.coerce(schema, { size: 43 }).size, 44)
    assert.strictEqual(S.coerce(schema, { size: "abc" }).size, 40)
})
t("text truncated", () => assert.strictEqual(S.coerce(schema, { label: "abcdefgh" }).label, "abcde"))
t("unknown keys preserved", () => assert.strictEqual(S.coerce(schema, { background: false }).background, false))
t("valueOf default", () => assert.strictEqual(S.valueOf(schema, {}, "size"), 40))
t("no schema is fine", () => assert.deepStrictEqual(S.coerce(null, { a: 1 }), { a: 1 }))
console.log(n + " tests passed")
