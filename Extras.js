.pragma library

function oneLine(text, max) {
  var s = String(text || "").replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim()
  return s.length > max ? s.slice(0, max - 1) + "…" : s
}

function rows(text) {
  try {
    var v = JSON.parse(text)
    return Array.isArray(v) ? v.slice(0, 50).filter(function(r) { return r && typeof r === "object" }) : []
  } catch (e) {
    return []
  }
}

function todos(text) {
  try {
    var v = JSON.parse(text)
    return Array.isArray(v) ? v.filter(function(t) { return typeof t === "string" }).slice(0, 50) : []
  } catch (e) {
    return []
  }
}
