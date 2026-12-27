.pragma library

// Omarchy keeps closed notifications in ~/.local/state/omarchy/notifications/history.json,
// newest first. Keep what the panel shows.
function history(text, now, limit) {
  var rows
  try { rows = JSON.parse(text) } catch (e) { return [] }
  if (!Array.isArray(rows)) return []
  return rows.filter(function(r) { return r && typeof r.summary === "string" && isFinite(Number(r.ts)) })
    .sort(function(a, b) { return Number(b.ts) - Number(a.ts) })
    .slice(0, limit || 30)
    .map(function(r) {
      return {
        icon: String(r.appIcon || ""), app: String(r.app || ""),
        summary: r.summary.slice(0, 160), body: String(r.body || "").replace(/<[^>]*>/g, "").slice(0, 600),
        ts: Number(r.ts) * 1000
      }
    })
}

function ago(ms, now) {
  var m = Math.max(0, Math.floor((now - ms) / 60000))
  return m < 1 ? "now" : m < 60 ? m + "m" : m < 1440 ? Math.floor(m / 60) + "h" : Math.floor(m / 1440) + "d"
}

// Output of the toggles probe: one name=value per line.
function toggles(text) {
  var out = { dnd: false, night: false, awake: false, recording: false }
  String(text).split("\n").forEach(function(line) {
    var m = line.match(/^(dnd|night|awake|recording)=(.*)$/)
    if (m) out[m[1]] = m[2].trim() === "on" || m[2].trim() === "true"
  })
  return out
}

// Claude Code hooks leave one file per session in the pill's agents folder: <session>.working or <session>.waiting.
// files: [{ name, modified (ms) }]. A session that has said nothing for a long while is gone.
function agents(files, now) {
  var out = { working: 0, waiting: 0 }
  files.forEach(function(f) {
    var m = String(f.name).match(/^[A-Za-z0-9_-]+\.(working|waiting)$/)
    if (!m) return
    var age = now - Number(f.modified)
    if (age > 6 * 3600000 || (m[1] === "working" && age > 30 * 60000)) return
    out[m[1]]++
  })
  return out
}

// Which open window a notification came from. The record carries no window, only an icon name and a
// summary like "Claude Code · Session title", so: a window whose title contains that session title
// (any app: the session may live in another one), else the first window of the icon's app, else -1.
function windowIndex(item, windows) {
  if (!item) return -1
  var parts = String(item.summary || "").split(" \u00b7 ")
  var title = parts.length > 1 ? parts.slice(1).join(" \u00b7 ").trim().toLowerCase() : ""
  if (title.length >= 3)
    for (var i = 0; i < windows.length; i++)
      if (String(windows[i].title || "").toLowerCase().indexOf(title) !== -1) return i
  if (item.icon)
    for (var j = 0; j < windows.length; j++) if (windows[j].appId === item.icon) return j
  return -1
}
