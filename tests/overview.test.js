const assert = require("assert"), O = require("./load")("core/OverviewLayout.js")
assert.strictEqual(O.nextFreeId([1, 2, 4, -98]), 3)
assert.strictEqual(O.nextFreeId([]), 1)
assert.strictEqual(O.columns(1000, 300, 20, 9), 3)
assert.strictEqual(O.columns(100, 300, 20, 9), 1)
assert.strictEqual(O.columns(1000, 300, 20, 2), 2)
const mon = { x: 1920, y: 0, w: 1920, h: 1080 }
assert.deepStrictEqual(O.fraction([1920, 0], [960, 540], mon), { x: 0, y: 0, w: 0.5, h: 0.5 })
assert.strictEqual(O.fraction([0, 0], [100, 100], mon), null)               // other monitor
assert.deepStrictEqual(O.fraction([1800, 0], [240, 100], mon).x, 0)         // clamped
assert.deepStrictEqual(O.logicalSize({ x: 0, y: 0, width: 3840, height: 2160, scale: 2, transform: 0 }), { x: 0, y: 0, w: 1920, h: 1080 })
assert.deepStrictEqual(O.logicalSize({ x: 0, y: 0, width: 1080, height: 1920, scale: 1, transform: 1 }), { x: 0, y: 0, w: 1920, h: 1080 })
assert.strictEqual(O.logicalSize(null), null)
assert.strictEqual(O.step(2, 1, 3), 0)
assert.strictEqual(O.step(0, -1, 3), 2)
assert.strictEqual(O.step(-1, 1, 3), 0)
assert.strictEqual(O.grid(0, 1, 0, 3, 5), 1)
assert.strictEqual(O.grid(2, 1, 0, 3, 5), 2)
assert.strictEqual(O.grid(1, 0, 1, 3, 5), 4)
assert.strictEqual(O.grid(2, 0, 1, 3, 5), 2)                                // no cell below
console.log("overview ok")
