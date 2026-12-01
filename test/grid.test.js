// node test/grid.test.js — checks the grid helpers in GridModel.js
const fs = require("fs")
const path = require("path")
const vm = require("vm")
const assert = require("assert")

const src = fs.readFileSync(path.join(__dirname, "..", "GridModel.js"), "utf8").replace(/^\.pragma library/, "")
const G = {}
vm.runInNewContext(src + "\nObject.assign(G, { ROW, GAP, colsOf, rowsOf, unitFor, rowsIn, place, fitRows, heightOf, colWidth, colX, spanWidth, pack, findGap, indexFor, moveTo, withCols, migrate })", { G })

let n = 0
function test(name, fn) { fn(); n++; console.log("ok", name) }
// pack() hands back objects from another context: compare as plain JSON
const eq = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b)

test("defaults: 2 columns, 20 px rows", () => {
  assert.strictEqual(G.colsOf(undefined), 2)
  assert.strictEqual(G.colsOf({ cols: 9 }), 4)
  assert.strictEqual(G.rowsOf({}), 0)
  assert.strictEqual(G.unitFor(0, 600), 20)
})

test("rows split the grid's height", () => {
  // 18 rows over 382 px: (382 + 14) / 18 = 22
  assert.strictEqual(G.unitFor(18, 382), 22)
  assert.strictEqual(G.rowsIn(382, 22), 18)
})

test("place clamps to the grid", () => {
  eq(G.place({}, 2), { col: 0, span: 2, rowSpan: 0 })
  eq(G.place({ col: 1, colSpan: 1 }, 2), { col: 1, span: 1, rowSpan: 0 })
  eq(G.place({ col: 1, colSpan: 2 }, 2), { col: 0, span: 2, rowSpan: 0 })
  eq(G.place({ col: 3, colSpan: 1, rowSpan: 4 }, 2), { col: 1, span: 1, rowSpan: 4 })
})

test("fit content rounds up to whole rows, gutter included", () => {
  assert.strictEqual(G.fitRows(0, 20), 0)
  assert.strictEqual(G.fitRows(6, 20), 1)
  assert.strictEqual(G.fitRows(26, 20), 2)
  assert.strictEqual(G.fitRows(27, 20), 3)
  assert.strictEqual(G.heightOf(3, 20), 46)
  // never more than 19 px taller than the content
  for (let h = 1; h < 400; h++) {
    const extra = G.heightOf(G.fitRows(h, 20), 20) - h
    assert.ok(extra >= 0 && extra < 20, "h=" + h + " extra=" + extra)
  }
})

test("half width is half minus the gutter", () => {
  assert.strictEqual(G.colWidth(248, 2), 117)
  assert.strictEqual(G.colX(1, 248, 2), 131)
  assert.strictEqual(G.spanWidth(2, 248, 2), 248)
})

test("two half sections share a row; a full one goes under both", () => {
  const l = G.pack([
    { id: "clock", col: 0, span: 1, rows: 3 },
    { id: "meter", col: 1, span: 1, rows: 2 },
    { id: "system", col: 0, span: 2, rows: 4 },
  ], 2)
  eq(l.pos.clock, { r: 0, c: 0, s: 1, n: 3 })
  eq(l.pos.meter, { r: 0, c: 1, s: 1, n: 2 })
  eq(l.pos.system, { r: 3, c: 0, s: 2, n: 4 })
  assert.strictEqual(l.rows, 7)
})

test("a half section stacks under the one in its column", () => {
  const l = G.pack([
    { id: "a", col: 0, span: 1, rows: 6 },
    { id: "b", col: 1, span: 1, rows: 2 },
    { id: "c", col: 1, span: 1, rows: 2 },
  ], 2)
  eq(l.pos.c, { r: 2, c: 1, s: 1, n: 2 })
  assert.strictEqual(l.rows, 6)
})

test("order still reads top to bottom: no going back beside an earlier section", () => {
  const l = G.pack([
    { id: "a", col: 1, span: 1, rows: 2 },
    { id: "b", col: 0, span: 1, rows: 2 },
  ], 2)
  // b comes after a, so it starts on a later row, never beside a on its left
  eq(l.pos.b, { r: 1, c: 0, s: 1, n: 2 })
})

test("nothing overlaps", () => {
  const items = []
  for (let i = 0; i < 40; i++) items.push({ id: "s" + i, col: (i * 7) % 3, span: 1 + (i % 3), rows: 1 + (i % 5) })
  const l = G.pack(items, 3)
  const seen = {}
  for (const id in l.pos) {
    const p = l.pos[id]
    for (let r = p.r; r < p.r + p.n; r++) for (let c = p.c; c < p.c + p.s; c++) {
      assert.ok(!seen[r + ":" + c], "overlap at " + r + ":" + c)
      seen[r + ":" + c] = id
    }
  }
})

test("a new section finds the gap beside the clock", () => {
  const ids = ["clock", "system", "apps"]
  const l = G.pack([
    { id: "clock", col: 0, span: 1, rows: 2 },
    { id: "system", col: 0, span: 2, rows: 3 },
  ], 2)
  const gap = G.findGap(l, 2, 1, 2)
  eq(gap, { r: 0, c: 1 })
  assert.strictEqual(G.indexFor(ids, l.pos, gap.r, gap.c), 1)
  // and pack() keeps it there
  const l2 = G.pack([
    { id: "clock", col: 0, span: 1, rows: 2 },
    { id: "meter", col: 1, span: 1, rows: 2 },
    { id: "system", col: 0, span: 2, rows: 3 },
  ], 2)
  eq(l2.pos.meter, { r: 0, c: 1, s: 1, n: 2 })
  eq(l2.pos.system, l.pos.system)
  // too tall for the gap: none
  assert.strictEqual(G.findGap(l, 2, 1, 3), null)
})

test("moving: swap two sections of the same width", () => {
  const order = ["clock", "meter", "system", "weather", "agents"]
  const m = G.moveTo(order, "weather", 0, { swap: "meter" }, 1)
  eq(m.order, ["clock", "weather", "system", "meter", "agents"])
  eq(m.cols, { weather: 1, meter: 0 })
})

test("moving: before / after another section", () => {
  const order = ["a", "b", "c", "d"]
  eq(G.moveTo(order, "d", 0, { before: "b" }, 1).order, ["a", "d", "b", "c"])
  eq(G.moveTo(order, "a", 0, { after: "c" }, 0).order, ["b", "c", "a", "d"])
  eq(G.moveTo(order, "a", 0, { after: "c" }, 1).cols, { a: 1 })
})

test("more columns: full-width sections stay full width", () => {
  const next = G.withCols({ clock: { colSpan: 1, col: 1 }, system: { colSpan: 2 }, grid: { cols: 2 } }, 3, ["clock", "system"])
  eq(next.system, { colSpan: 3 })
  eq(next.clock, { colSpan: 1, col: 1 })
  eq(next.grid, { cols: 3 })
  const back = G.withCols(next, 1, ["clock", "system"])
  eq(back.clock, { colSpan: 1, col: 0 })
  eq(back.system, { colSpan: 1 })
})

test("migration: old height keys become rowSpans; looks the same", () => {
  const ids = ["clock", "system", "apps", "bottom", "w:omarchy.agents"]
  const v = G.migrate({
    order: ["clock", "system", "apps", "w:omarchy.agents", "bottom"],
    clock: { h24: false },
    system: { height: "fixed", heightPx: 120 },
    apps: { height: "max", heightPx: 300 },
    "w:omarchy.agents": { maxH: 200, fit: "squeeze", title: false },
  }, ids)
  eq(v.grid, { cols: 2 })
  eq(v.clock, { h24: false, colSpan: 2 })
  eq(v.system, { colSpan: 2, rowSpan: 7 })            // 7 * 20 - 14 = 126 px (was 120)
  eq(v.apps, { colSpan: 2 })                          // the app list always takes what's left
  eq(v["w:omarchy.agents"], { fit: "squeeze", title: false, colSpan: 2, rowSpan: 11 })   // 206 px (was 200)
  // drawn at most 19 px taller than before
  for (const px of [40, 120, 200, 333]) {
    const h = G.heightOf(Math.ceil((px + G.GAP) / G.ROW), G.ROW)
    assert.ok(h >= px && h - px < 20, px + " -> " + h)
  }
  // already migrated: left alone
  const again = JSON.stringify(v)
  assert.strictEqual(JSON.stringify(G.migrate(v, ids)), again)
})

test("migration: old part-width spans sit side by side", () => {
  const v = G.migrate({ order: ["clock", "status", "system"], clock: { span: 6 }, status: { span: 6 }, system: { span: 12 } }, ["clock", "status", "system"])
  eq(v.clock, { colSpan: 1, col: 0 })
  eq(v.status, { colSpan: 1, col: 1 })
  eq(v.system, { colSpan: 2 })
})

console.log(n + " tests passed")
