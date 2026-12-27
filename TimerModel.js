.pragma library

// A timer is { total, endsAt, remaining }, all in milliseconds.
// Running: endsAt > 0. Paused: endsAt == 0, remaining > 0. Done: both 0, total > 0.
var MAX = 24 * 60 * 60 * 1000

function idle() { return { total: 0, endsAt: 0, remaining: 0 } }

function start(minutes, now) {
  var ms = Math.round(Number(minutes) * 60000)
  if (!(ms > 0) || ms > MAX) return idle()
  return { total: ms, endsAt: now + ms, remaining: 0 }
}

function phase(t) {
  if (t.endsAt > 0) return "running"
  if (t.remaining > 0) return "paused"
  return t.total > 0 ? "done" : "idle"
}

function left(t, now) {
  return t.endsAt > 0 ? Math.max(0, t.endsAt - now) : t.remaining
}

function toggle(t, now) {
  if (phase(t) === "running") {
    var ms = left(t, now)
    return { total: t.total, endsAt: 0, remaining: ms }
  }
  if (phase(t) === "paused") return { total: t.total, endsAt: now + t.remaining, remaining: 0 }
  return t
}

function add(t, minutes, now) {
  var ms = minutes * 60000
  var p = phase(t)
  if ((p !== "running" && p !== "paused") || t.total + ms > MAX) return t
  return {
    total: t.total + ms,
    endsAt: p === "running" ? t.endsAt + ms : 0,
    remaining: p === "paused" ? t.remaining + ms : 0
  }
}

function tick(t, now) {
  return phase(t) === "running" && now >= t.endsAt ? { total: t.total, endsAt: 0, remaining: 0 } : t
}

function parse(text) {
  try {
    var v = JSON.parse(text)
    var ok = [v.total, v.endsAt, v.remaining].every(function(n) { return typeof n === "number" && n >= 0 && isFinite(n) })
    return ok && v.total <= MAX ? { total: v.total, endsAt: v.endsAt, remaining: v.remaining } : idle()
  } catch (e) {
    return idle()
  }
}

function clock(ms) {
  var s = Math.ceil(ms / 1000)
  var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
  var pad = function(n) { return n < 10 ? "0" + n : String(n) }
  return h > 0 ? h + ":" + pad(m) + ":" + pad(sec) : m + ":" + pad(sec)
}

// Pomodoro rounds: focus, a short break, and after every Nth focus a long break, round after round.
// { on, kind: "focus" | "break" | "long", round, focus, rest, longRest, every }, minutes.
function pomoIdle() { return { on: false, kind: "focus", round: 0, focus: 25, rest: 5, longRest: 15, every: 4 } }

function pomoStart(focus, rest, longRest) {
  var ok = function(n, fallback) { return n >= 1 && n <= 240 ? Math.round(n) : fallback }
  return { on: true, kind: "focus", round: 1, focus: ok(focus, 25), rest: ok(rest, 5), longRest: ok(longRest, 15), every: 4 }
}

function pomoMinutes(p) { return p.kind === "focus" ? p.focus : p.kind === "long" ? p.longRest : p.rest }

function pomoNext(p) {
  if (!p.on) return p
  var next = Object.assign({}, p)
  if (p.kind === "focus") next.kind = p.round % p.every === 0 ? "long" : "break"
  else { next.kind = "focus"; next.round = p.round + 1 }
  return next
}

// Which focus of the cycle this is, 1 to every.
function pomoPosition(p) { return ((p.round - 1) % p.every) + 1 }

function pomoParse(text) {
  try {
    var v = JSON.parse(text)
    var nums = [v.round, v.focus, v.rest, v.longRest, v.every].every(function(n) { return typeof n === "number" && isFinite(n) && n >= 1 })
    return v.on === true && nums && ["focus", "break", "long"].indexOf(v.kind) >= 0
      ? { on: true, kind: v.kind, round: v.round, focus: v.focus, rest: v.rest, longRest: v.longRest, every: v.every }
      : pomoIdle()
  } catch (e) {
    return pomoIdle()
  }
}
