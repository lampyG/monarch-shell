const assert = require("assert"), M = require("./load")("core/Monitors.js")
const inst = [{ id: "a", screen: "DP-1" }, { id: "b", screen: "HDMI-A-1" }, { id: "c", screen: "GONE-1" }]
const ids = l => l.map(i => i.id)
assert.deepStrictEqual(M.names([{ name: "DP-1" }, null, { name: "" }, { name: "HDMI-A-1" }]), ["DP-1", "HDMI-A-1"])
assert.deepStrictEqual(ids(M.orphans(inst, ["DP-1", "HDMI-A-1"])), ["c"])
assert.deepStrictEqual(ids(M.visibleFor(inst, "DP-1", ["DP-1", "HDMI-A-1"])), ["a", "c"])   // primary adopts orphans
assert.deepStrictEqual(ids(M.visibleFor(inst, "HDMI-A-1", ["DP-1", "HDMI-A-1"])), ["b"])
assert.deepStrictEqual(ids(M.visibleFor(inst, "DP-1", ["DP-1"])), ["a", "b", "c"])          // second monitor unplugged
assert.deepStrictEqual(M.visibleFor(inst, "DP-1", []), [])                                   // no monitors
assert.deepStrictEqual(M.visibleFor(null, "DP-1", ["DP-1"]), [])
// every instance is visible on exactly one monitor
for (const conn of [["DP-1"], ["HDMI-A-1", "DP-1"], ["DP-1", "HDMI-A-1", "X"]]) {
    const seen = conn.flatMap(n => ids(M.visibleFor(inst, n, conn)))
    assert.deepStrictEqual(seen.sort(), ["a", "b", "c"])
}
assert.deepStrictEqual(M.clampPosition(0.9, 0.9, 200, 100, 1000, 500), { x: 0.8, y: 0.8 })
assert.deepStrictEqual(M.clampPosition(-1, 2, 200, 100, 1000, 500), { x: 0, y: 0.8 })
assert.deepStrictEqual(M.clampPosition(0.5, 0.5, 2000, 900, 1000, 500), { x: 0, y: 0 })     // bigger than screen
assert.deepStrictEqual(M.clampPosition(NaN, 0.2, 10, 10, 1000, 500), { x: 0, y: 0.2 })
assert.deepStrictEqual(M.clampPosition(0.5, 0.5, 10, 10, 0, 0), { x: 0, y: 0 })
console.log("monitors ok")
