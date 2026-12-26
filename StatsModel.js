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
