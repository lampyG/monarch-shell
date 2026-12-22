const assert = require("assert")
const IO = require("./load.js")("core/LayoutIO.js")
let n = 0
function t(name, fn) { fn(); n++; console.log("ok  " + name) }
const ctx = { widgetIds: ["clock", "media"], screens: ["DP-1", "HDMI-A-1"] }
const inst = [{ id: "a", widgetId: "clock", screen: "DP-1", x: 0.1, y: 0.2, w: 240, h: 120, settings: { background: true } }]

t("round trip", () => {
    const r = IO.parse(IO.serialize(inst, [{ name: "DP-1", width: 1920, height: 1080 }], "t"), ctx)
    assert.ok(r.ok); assert.strictEqual(r.instances.length, 1)
    assert.strictEqual(r.instances[0].widgetId, "clock"); assert.strictEqual(r.instances[0].id, undefined)
})
t("rejects invalid json / wrong format / newer version", () => {
    assert.ok(!IO.parse("{nope", ctx).ok)
    assert.ok(!IO.parse('{"format":"x"}', ctx).ok)
    assert.ok(!IO.parse(JSON.stringify({ format: IO.FORMAT, version: 99, instances: [] }), ctx).ok)
})
t("unknown widgets skipped and reported", () => {
    const doc = { format: IO.FORMAT, version: 1, instances: [{ widgetId: "evil", screen: "DP-1" }, { widgetId: "media", screen: "DP-1" }, 5] }
    const r = IO.parse(JSON.stringify(doc), ctx)
    assert.ok(r.ok); assert.strictEqual(r.instances.length, 1); assert.strictEqual(r.skipped.length, 2)
    assert.ok(r.warnings.length > 0)
})
t("unknown monitor remapped with warning", () => {
    const doc = { format: IO.FORMAT, version: 1, instances: [{ widgetId: "clock", screen: "eDP-9" }] }
    const r = IO.parse(JSON.stringify(doc), ctx)
    assert.strictEqual(r.instances[0].screen, "DP-1"); assert.ok(r.warnings[0].indexOf("eDP-9") >= 0)
})
t("too many widgets rejected", () => {
    const many = Array.from({ length: 201 }, () => ({ widgetId: "clock" }))
    assert.ok(!IO.parse(JSON.stringify({ format: IO.FORMAT, version: 1, instances: many }), ctx).ok)
})
console.log(n + " tests passed")
