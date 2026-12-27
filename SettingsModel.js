.pragma library

// Tabs that can be hidden; Home and Settings always stay.
var OPTIONAL_TABS = ["apps", "notifications", "calendar", "stats", "wallpaper"]

function defaults() {
  return { units: "c", weatherIdle: true, agentDot: true, pomoAutoFocus: true, sound: true, hidden: [],
    quiet: { on: false, from: "22:00", to: "07:00" } }
}

// "HH:MM" as minutes after midnight, or -1.
function minutes(text) {
  var m = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(String(text))
  return m ? Number(m[1]) * 60 + Number(m[2]) : -1
}

function clock(total) {
  var t = ((Math.round(total) % 1440) + 1440) % 1440
  var pad = function(n) { return (n < 10 ? "0" : "") + n }
  return pad(Math.floor(t / 60)) + ":" + pad(t % 60)
}

// A time moved by some minutes, round the clock.
function shiftTime(text, by) { return clock((minutes(text) < 0 ? 0 : minutes(text)) + by) }

// Is `date` inside quiet hours? The window may run past midnight; equal times mean never.
function inQuiet(quiet, date) {
  if (!quiet || !quiet.on) return false
  var from = minutes(quiet.from), to = minutes(quiet.to), now = date.getHours() * 60 + date.getMinutes()
  if (from < 0 || to < 0 || from === to) return false
  return from < to ? now >= from && now < to : now >= from || now < to
}

function parse(text) {
  var v
  try { v = JSON.parse(text) } catch (e) { return defaults() }
  if (!v || typeof v !== "object") return defaults()
  return {
    units: v.units === "f" ? "f" : "c",
    weatherIdle: v.weatherIdle !== false,
    agentDot: v.agentDot !== false,
    pomoAutoFocus: v.pomoAutoFocus !== false,
    sound: v.sound !== false,
    quiet: {
      on: !!(v.quiet && v.quiet.on === true),
      from: v.quiet && minutes(v.quiet.from) >= 0 ? clock(minutes(v.quiet.from)) : "22:00",
      to: v.quiet && minutes(v.quiet.to) >= 0 ? clock(minutes(v.quiet.to)) : "07:00"
    },
    hidden: Array.isArray(v.hidden) ? v.hidden.filter(function(t, i, all) { return OPTIONAL_TABS.indexOf(t) >= 0 && all.indexOf(t) === i }) : []
  }
}

function set(settings, key, value) {
  var next = Object.assign({}, settings)
  next[key] = value
  return parse(JSON.stringify(next))
}

function toggleTab(settings, tab) {
  if (OPTIONAL_TABS.indexOf(tab) < 0) return settings
  var hidden = settings.hidden.indexOf(tab) >= 0
    ? settings.hidden.filter(function(t) { return t !== tab })
    : settings.hidden.concat([tab])
  return set(settings, "hidden", hidden)
}

function shown(tabs, settings) {
  return tabs.filter(function(t) { return settings.hidden.indexOf(t.id) < 0 })
}
