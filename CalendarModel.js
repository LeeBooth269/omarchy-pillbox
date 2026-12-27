.pragma library

function key(date) {
  var pad = function(n) { return (n < 10 ? "0" : "") + n }
  return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}

// Six weeks, Monday first, covering `month` (0 to 11).
function grid(year, month) {
  var lead = (new Date(year, month, 1).getDay() + 6) % 7
  var cells = []
  for (var i = 0; i < 42; i++) {
    var d = new Date(year, month, 1 - lead + i)
    cells.push({ day: d.getDate(), inMonth: d.getMonth() === month, key: key(d) })
  }
  return cells
}

// The grid as [from, to) in unix seconds, for asking a calendar what is in it.
function range(year, month) {
  var lead = (new Date(year, month, 1).getDay() + 6) % 7
  return [Math.round(new Date(year, month, 1 - lead).getTime() / 1000), Math.round(new Date(year, month, 1 - lead + 42).getTime() / 1000)]
}

// { "2026-12-27": [event, ...] }, each day soonest first. An event is { title, start (unix seconds), allDay }.
function byDay(events) {
  var out = {}
  events.forEach(function(e) {
    if (!e || typeof e.title !== "string" || typeof e.start !== "number") return
    var k = key(new Date(e.start * 1000))
    ;(out[k] = out[k] || []).push(e)
  })
  Object.keys(out).forEach(function(k) { out[k].sort(function(a, b) { return a.start - b.start }) })
  return out
}

function shiftMonth(year, month, by) {
  var d = new Date(year, month + by, 1)
  return { year: d.getFullYear(), month: d.getMonth() }
}

function parseEvents(text) {
  try {
    var v = JSON.parse(text)
    return Array.isArray(v) ? v : []
  } catch (e) {
    return []
  }
}
