// Run: node tests/layout.test.js
const assert = require("assert")
const L = require("./load.js")("core/Layout.js")
const H = require("./load.js")("core/EditHistory.js")
const screen = { w: 1920, h: 1080 }
let n = 0
function t(name, fn) { fn(); n++; console.log("ok  " + name) }

t("grid snap", () => {
    const r = L.snapMove({ x: 13, y: 21, w: 200, h: 100 }, [], screen, { grid: 8, snapToOthers: false })
    assert.deepStrictEqual([r.x, r.y], [16, 24])
})
t("snap to other widget left edge", () => {
    const others = [{ x: 400, y: 100, w: 200, h: 100 }]
    const r = L.snapMove({ x: 403, y: 300, w: 150, h: 80 }, others, screen, { threshold: 6 })
    assert.strictEqual(r.x, 400)
    assert.ok(r.guides.some(g => g.orient === "v" && g.pos === 400))
})
t("snap centre to screen centre", () => {
    const r = L.snapMove({ x: 860, y: 500, w: 200, h: 80 }, [], screen, { threshold: 6 })
    assert.strictEqual(r.x, 860) // centre = 960
    assert.ok(r.guides.some(g => g.pos === 960))
})
t("clamped inside screen", () => {
    const r = L.snapMove({ x: -50, y: 5000, w: 200, h: 100 }, [], screen, {})
    assert.deepStrictEqual([r.x, r.y], [0, 980])
})
t("resize se grows, top-left fixed", () => {
    const r = L.resizeRect("se", { x: 100, y: 100, w: 200, h: 100 }, 80, 40,
        { minW: 100, maxW: 800, minH: 60, maxH: 600 }, [], screen, { snapToOthers: false })
    assert.deepStrictEqual([r.x, r.y, r.w, r.h], [100, 100, 284, 140])
})
t("resize nw keeps bottom-right fixed", () => {
    const r = L.resizeRect("nw", { x: 400, y: 300, w: 200, h: 100 }, -80, -40,
        { minW: 100, maxW: 800, minH: 60, maxH: 600 }, [], screen, { snapToOthers: false })
    assert.strictEqual(r.x + r.w, 600)
    assert.strictEqual(r.y + r.h, 400)
    assert.strictEqual(r.w, 280)
})
t("resize respects min size without moving opposite edge", () => {
    const r = L.resizeRect("w", { x: 400, y: 300, w: 200, h: 100 }, 500, 0,
        { minW: 160, maxW: 800, minH: 60, maxH: 600 }, [], screen, { snapToOthers: false })
    assert.strictEqual(r.w, 160)
    assert.strictEqual(r.x + r.w, 600)
})
t("resize edge handle leaves other axis alone", () => {
    const r = L.resizeRect("e", { x: 100, y: 100, w: 200, h: 100 }, 40, 999,
        { minW: 100, maxW: 800, minH: 60, maxH: 600 }, [], screen, { snapToOthers: false })
    assert.strictEqual(r.h, 100); assert.strictEqual(r.y, 100)
})
t("resize cannot leave screen", () => {
    const r = L.resizeRect("se", { x: 1800, y: 1000, w: 100, h: 60 }, 400, 400,
        { minW: 50, maxW: 8000, minH: 50, maxH: 8000 }, [], screen, { snapToOthers: false })
    assert.ok(r.x + r.w <= 1920 && r.y + r.h <= 1080)
})
t("keep aspect", () => {
    const r = L.resizeRect("e", { x: 100, y: 100, w: 200, h: 100 }, 100, 0,
        { minW: 50, maxW: 800, minH: 50, maxH: 600 }, [], screen, { snapToOthers: false, keepAspect: true })
    assert.strictEqual(r.w / r.h, 2)
})
t("history push/undo/redo", () => {
    let h = H.create()
    h = H.push(h, "s0"); h = H.push(h, "s1")
    let u = H.undo(h, "s2"); assert.strictEqual(u.snapshot, "s1"); h = u.history
    assert.ok(H.canRedo(h))
    let r = H.redo(h, "s1"); assert.strictEqual(r.snapshot, "s2"); h = r.history
    assert.ok(!H.canRedo(h))
})
t("history: new edit clears redo, dedups, limits", () => {
    let h = H.create()
    h = H.push(h, "a"); h = H.push(h, "a")
    assert.strictEqual(h.past.length, 1)
    h = H.undo(h, "b").history
    h = H.push(h, "c")
    assert.ok(!H.canRedo(h))
    for (let i = 0; i < 300; i++) h = H.push(h, "x" + i)
    assert.strictEqual(h.past.length, 100)
})
t("undo on empty is a no-op", () => {
    const u = H.undo(H.create(), "x"); assert.strictEqual(u.snapshot, null)
})
console.log(n + " tests passed")
