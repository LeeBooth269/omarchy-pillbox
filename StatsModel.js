.pragma library

function memory(text) {
  var total = /MemTotal:\s+(\d+)/.exec(text), free = /MemAvailable:\s+(\d+)/.exec(text)
  if (!total || !free) return null
  return { total: total[1] * 1024, used: (total[1] - free[1]) * 1024 }
}

// Totals from the first line of /proc/stat; idle includes waiting on disks.
function cpuSample(text) {
  var n = String(text).split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
  if (n.length < 5 || n.some(isNaN)) return null
  return { total: n.reduce(function(a, b) { return a + b }, 0), idle: n[3] + n[4] }
}

function cpuPercent(before, after) {
  if (!before || !after || after.total <= before.total) return 0
  var busy = 1 - (after.idle - before.idle) / (after.total - before.total)
  return Math.round(Math.max(0, Math.min(1, busy)) * 100)
}

// Output of: df -B1 --output=size,used,avail <path>
function disk(text) {
  var n = String(text).trim().split("\n").pop().trim().split(/\s+/).map(Number)
  if (n.length !== 3 || n.some(isNaN) || !(n[1] + n[2] > 0)) return null
  return { size: n[0], used: n[1], free: n[2], percent: Math.round(100 * n[1] / (n[1] + n[2])) }
}

function github(text) {
  try {
    var c = JSON.parse(text).data.viewer.contributionsCollection.contributionCalendar
    var days = []
    c.weeks.forEach(function(w) { w.contributionDays.forEach(function(d) {
      days.push({ date: String(d.date), count: Number(d.contributionCount) || 0 })
    }) })
    return days.length ? { total: Number(c.totalContributions) || 0, days: days.slice(-84) } : null
  } catch (e) {
    return null
  }
}

function day(date) {
  var pad = function(n) { return (n < 10 ? "0" : "") + n }
  return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
}

// Screen time is { "2026-12-26": { "foot": seconds } }, the last 7 days only.
function addTime(log, date, app, seconds) {
  var next = {}
  Object.keys(log).concat([date]).sort().filter(function(k, i, all) { return all.indexOf(k) === i }).slice(-7)
    .forEach(function(k) { next[k] = Object.assign({}, log[k]) })
  if (next[date]) next[date][app] = (next[date][app] || 0) + seconds
  return next
}

function total(apps) {
  return Object.keys(apps || {}).reduce(function(a, k) { return a + (Number(apps[k]) || 0) }, 0)
}

function top(apps, count) {
  return Object.keys(apps || {}).map(function(k) { return { app: k, seconds: apps[k] } })
    .sort(function(a, b) { return b.seconds - a.seconds }).slice(0, count)
}

function parseLog(text) {
  try {
    var v = JSON.parse(text)
    return v && typeof v === "object" && !Array.isArray(v) ? v : {}
  } catch (e) {
    return {}
  }
}

function duration(seconds) {
  var m = Math.floor(seconds / 60)
  return m < 60 ? m + "m" : Math.floor(m / 60) + "h " + (m % 60) + "m"
}

function gib(bytes) { return (bytes / 1073741824).toFixed(1) + " GiB" }

// Output of: jq -c '{name,ready,limits,limitsStale,todayTotalTokens}' <usage files>
// Omarchy keeps those files fresh; limits are fractions (0.9 = 90%).
// Only agents that report a limit are kept, busiest first.
function agents(text, now) {
  var out = []
  String(text).split("\n").forEach(function(line) {
    var a
    try { a = JSON.parse(line) } catch (e) { return }
    if (!a || !a.ready || !Array.isArray(a.limits)) return
    var limits = a.limits.filter(function(l) { return l && isFinite(Number(l.percent)) && Number(l.percent) >= 0 }).map(function(l) {
      var reset = Date.parse(l.resetsAt)
      var expired = isFinite(reset) && reset <= now
      return { title: String(l.title || l.label || ""), percent: expired ? 0 : Math.min(1, Number(l.percent)), resetsAt: isFinite(reset) ? reset : 0 }
    })
    if (limits.length) out.push({
      name: String(a.name || ""), stale: !!a.limitsStale, tokens: Number(a.todayTotalTokens) || 0, limits: limits,
      peak: Math.max.apply(null, limits.map(function(l) { return l.percent }))
    })
  })
  return out.sort(function(a, b) { return b.peak - a.peak })
}

function tokens(n) {
  return n >= 1e6 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? Math.round(n / 1e3) + "k" : String(n)
}

// "in 2h 5m", "in 3d"
function until(ms, now) {
  var m = Math.max(0, Math.round((ms - now) / 60000))
  return m < 60 ? m + "m" : m < 2880 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : Math.floor(m / 1440) + "d"
}

// Output of https://wttr.in/<place>?format=j1
function weather(text) {
  try {
    var j = JSON.parse(text), c = j.current_condition[0]
    var temp = Number(c.temp_C)
    if (!isFinite(temp)) return null
    return {
      temp: Math.round(temp), feels: Math.round(Number(c.FeelsLikeC)), humidity: Number(c.humidity), wind: Number(c.windspeedKmph),
      text: String((c.weatherDesc[0] || {}).value || ""), code: Number(c.weatherCode),
      days: j.weather.slice(0, 3).map(function(d) {
        var noon = d.hourly && d.hourly[4] ? Number(d.hourly[4].weatherCode) : Number(c.weatherCode)
        return { date: String(d.date), high: Math.round(Number(d.maxtempC)), low: Math.round(Number(d.mintempC)), code: noon }
      })
    }
  } catch (e) {
    return null
  }
}

// wttr.in condition codes -> Material Design icons.
function weatherGlyph(code) {
  var g = function(cp) { return String.fromCodePoint(cp) }
  if (code === 113) return g(0xF0599)
  if (code === 116) return g(0xF0595)
  if (code === 119 || code === 122) return g(0xF0590)
  if ([143, 248, 260].indexOf(code) >= 0) return g(0xF0591)
  if ([200, 386, 389, 392, 395].indexOf(code) >= 0) return g(0xF067E)
  if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371, 350, 374, 377].indexOf(code) >= 0) return g(0xF0598)
  if ([176, 263, 266, 293, 296, 299, 302, 305, 308, 353, 356, 359, 182, 185, 281, 284, 311, 314, 317, 320, 362, 365].indexOf(code) >= 0) return g(0xF0597)
  return g(0xF0590)
}

// Limits at 90% or more that have not been warned about yet. `warned` is a set of keys: one per
// agent, window, reset time and level, so each window is warned about once at 90% and once at 100%.
function warnings(agents, warned) {
  var out = []
  agents.forEach(function(a) {
    a.limits.forEach(function(l) {
      var level = l.percent >= 1 ? 100 : l.percent >= 0.9 ? 90 : 0
      var key = a.name + "|" + l.title + "|" + l.resetsAt + "|" + level
      if (level && !warned[key]) out.push({ key: key, name: a.name, title: l.title, level: level, percent: Math.round(l.percent * 100), resetsAt: l.resetsAt })
    })
  })
  return out
}

// Celsius from wttr.in, shown in the unit chosen in the settings.
function temp(celsius, units) { return units === "f" ? Math.round(celsius * 9 / 5 + 32) : Math.round(celsius) }
function speed(kmh, units) { return units === "f" ? Math.round(kmh * 0.621371) : Math.round(kmh) }
