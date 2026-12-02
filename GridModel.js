.pragma library
// The sidebar's grid: pure helpers, no QML imports, so this file can be tested
// with plain node (see test/grid.test.js).
//
// The main column is `cols` columns wide (2 by default, 1–4 in Edit sidebar ›
// Sidebar › Grid) with row units of `unit` px (20 by default; or the column's
// height split into a set number of rows). A section's place is saved in its
// own settings: `col`, `colSpan` and, when set by dragging, `rowSpan`.
// Sections keep their order down the column from `order`.
//
// A section `n` rows tall takes n row units, its 14 px gutter included: it's
// drawn n * unit - GAP tall, so cells line up across columns, e.g. a 3-row
// section beside a 2-row and a 1-row one.

var ROW = 20
var GAP = 14
var MAX_COLS = 4

function clampInt(v, lo, hi, dflt) {
  var n = Math.round(Number(v))
  if (!isFinite(n) || v === undefined || v === null || v === "") return dflt
  return Math.max(lo, Math.min(hi, n))
}

function colsOf(grid) { return clampInt(grid && grid.cols, 1, MAX_COLS, 2) }
function rowsOf(grid) { return clampInt(grid && grid.rows, 0, 400, 0) }

// the row unit: 20 px, or the grid's height split into `rows` rows
function unitFor(rows, gridH) {
  if (rows > 0 && gridH > 0) return Math.max(8, (gridH + GAP) / rows)
  return ROW
}
// how many rows of `unit` fit in the grid's height
function rowsIn(gridH, unit) { return Math.max(1, Math.floor((Math.max(0, gridH) + GAP) / unit)) }

// a section's place from its settings: { col, span, rowSpan } (rowSpan 0 = fit content)
function place(sec, cols) {
  sec = sec || {}
  var span = clampInt(sec.colSpan, 1, cols, cols)
  var col = clampInt(sec.col, 0, cols - span, 0)
  return { col: col, span: span, rowSpan: clampInt(sec.rowSpan, 0, 400, 0) }
}

// rows a section needs for content this tall (0: nothing to show)
function fitRows(contentH, unit) {
  if (!(contentH > 0)) return 0
  return Math.max(1, Math.ceil((contentH + GAP) / unit - 1e-6))
}
function heightOf(rows, unit) { return Math.max(0, Math.round(rows * unit) - GAP) }

function colWidth(width, cols) { return Math.max(0, (width - (cols - 1) * GAP) / cols) }
function colX(col, width, cols) { return col * (colWidth(width, cols) + GAP) }
function spanWidth(span, width, cols) { return span * colWidth(width, cols) + (span - 1) * GAP }

function occupancy(pos) {
  var taken = {}
  for (var id in pos) {
    var p = pos[id]
    for (var r = p.r; r < p.r + p.n; r++) for (var c = p.c; c < p.c + p.s; c++) taken[r + ":" + c] = true
  }
  return taken
}
function fits(taken, r, c, s, n) {
  for (var y = r; y < r + n; y++) for (var x = c; x < c + s; x++) if (taken[y + ":" + x]) return false
  return true
}

// Lay out sections in order: items = [{ id, col, span, rows }] (rows > 0).
// Each goes in its own column(s), in the first rows that are free, never before
// the section ahead of it in reading order (so the order still reads top to
// bottom, left to right). Returns { pos: { id: { r, c, s, n } }, rows }.
function pack(items, cols) {
  var pos = {}, taken = {}, prevR = 0, prevC = -1, total = 0
  for (var i = 0; i < items.length; i++) {
    var it = items[i]
    if (!(it.rows > 0)) continue
    var s = Math.max(1, Math.min(cols, it.span)), c = Math.max(0, Math.min(cols - s, it.col))
    var r = prevR
    if (c <= prevC) r++
    while (!fits(taken, r, c, s, it.rows)) r++
    pos[it.id] = { r: r, c: c, s: s, n: it.rows }
    for (var y = r; y < r + it.rows; y++) for (var x = c; x < c + s; x++) taken[y + ":" + x] = true
    prevR = r; prevC = c
    total = Math.max(total, r + it.rows)
  }
  return { pos: pos, rows: total }
}

// The first free spot (reading order) `span` columns wide and `n` rows tall
// inside a packed layout, or null.
function findGap(layout, cols, span, n) {
  var taken = occupancy(layout.pos)
  for (var r = 0; r + n <= layout.rows; r++)
    for (var c = 0; c + span <= cols; c++)
      if (fits(taken, r, c, span, n)) return { r: r, c: c }
  return null
}

// Where in `ids` (a segment's sections, in order) a section starting at (r, c)
// goes so that pack() keeps it there: after the last one that starts before it.
function indexFor(ids, pos, r, c) {
  var at = 0
  for (var i = 0; i < ids.length; i++) {
    var p = pos[ids[i]]
    if (p && (p.r < r || (p.r === r && p.c < c))) at = i + 1
  }
  return at
}

// Moving a section: `target` is { swap: id } to trade places with a section
// of the same width, or { before: id } / { after: id } with the column it
// lands in. Returns { order, cols: { id: col } } (only the columns that change).
function moveTo(order, dragId, dragCol, target, targetCol) {
  var out = order.filter(function(x) { return x !== dragId })
  var cols = {}
  if (target.swap) {
    var a = order.indexOf(dragId), b = order.indexOf(target.swap)
    out = order.slice()
    out[a] = target.swap; out[b] = dragId
    cols[dragId] = targetCol
    cols[target.swap] = dragCol
    return { order: out, cols: cols }
  }
  var ref = target.before || target.after
  var at = ref ? out.indexOf(ref) : -1
  if (at < 0) at = out.length
  else if (target.after) at++
  out.splice(at, 0, dragId)
  cols[dragId] = targetCol
  return { order: out, cols: cols }
}

// A new column count: sections that spanned every column still do; the rest
// keep their width, at most the new count. One write, so Undo takes it back.
function withCols(settings, newCols, ids) {
  var next = JSON.parse(JSON.stringify(settings || {}))
  var old = colsOf(next.grid)
  newCols = clampInt(newCols, 1, MAX_COLS, 2)
  ids.forEach(function(id) {
    var s = next[id]
    if (!s || typeof s !== "object" || s.colSpan === undefined) return
    var span = clampInt(s.colSpan, 1, old, old)
    s.colSpan = span >= old ? newCols : Math.min(span, newCols)
    if (s.col !== undefined) s.col = Math.max(0, Math.min(newCols - s.colSpan, clampInt(s.col, 0, MAX_COLS - 1, 0)))
  })
  next.grid = Object.assign({}, next.grid || {}, { cols: newCols })
  return next
}

// Settings saved before the grid (no `grid` key): every section spans both
// columns (a "span" of half or less becomes one column, side by side with the
// next); a "fixed" or "max" height becomes a rowSpan that's at least as tall;
// "auto" stays content-fit. The old height keys go.
function migrate(v, ids) {
  if (!v || typeof v !== "object" || (v.grid && typeof v.grid === "object")) return v
  var order = Array.isArray(v.order) ? v.order.filter(function(id) { return ids.indexOf(id) !== -1 }) : []
  ids.forEach(function(id) { if (order.indexOf(id) === -1) order.push(id) })
  var nextCol = 0
  order.forEach(function(id) {
    var s = v[id]
    if (!s || typeof s !== "object") { nextCol = 0; return }
    var half = typeof s.span === "number" && s.span <= 6 && id !== "apps" && id !== "bottom"
    s.colSpan = half ? 1 : 2
    if (half) { s.col = nextCol; nextCol = (nextCol + 1) % 2 } else nextCol = 0
    var mode = s.height
    var px = Number(s.heightPx) || Number(s.maxH) || 0
    if (mode !== "fixed" && mode !== "max" && mode !== "auto") mode = Number(s.maxH) > 0 ? "max" : "auto"
    if ((mode === "fixed" || mode === "max") && px > 0 && id !== "apps" && id !== "bottom")
      s.rowSpan = Math.max(1, Math.ceil((px + GAP) / ROW))
    delete s.height; delete s.heightPx; delete s.maxH; delete s.span
  })
  v.grid = { cols: 2 }
  return v
}
