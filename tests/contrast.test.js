const assert = require("assert"), C = require("./load")("core/Contrast.js")
const W = { r: 1, g: 1, b: 1 }, B = { r: 0, g: 0, b: 0 }
assert.strictEqual(Math.round(C.ratio(W, B)), 21)
assert.strictEqual(C.ratio(W, W), 1)
assert.strictEqual(C.ratio(W, B), C.ratio(B, W))
// #777 on white is the classic 4.48:1 near-miss
const g = { r: 0x77 / 255, g: 0x77 / 255, b: 0x77 / 255 }
assert.ok(C.ratio(g, W) > 4.4 && C.ratio(g, W) < 4.6)
assert.deepStrictEqual(C.over({ r: 1, g: 1, b: 1, a: 0.5 }, B), { r: 0.5, g: 0.5, b: 0.5 })
assert.deepStrictEqual(C.over(W, B), W)
assert.strictEqual(C.grade(21), "AAA"); assert.strictEqual(C.grade(5), "AA"); assert.strictEqual(C.grade(3.2), "AA large"); assert.strictEqual(C.grade(2), "fail")
const a = C.audit([{ name: "text", fg: W, bg: B }, { name: "dim", fg: { r: .3, g: .3, b: .3 }, bg: B }, { name: "ui", fg: { r: .5, g: .5, b: .5 }, bg: B, min: 3 }])
assert.deepStrictEqual(a.map(x => x.ok), [true, false, true])
assert.strictEqual(a[0].ratio, 21)
console.log("contrast ok")
