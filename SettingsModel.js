.pragma library

// Tabs that can be hidden; Home and Settings always stay.
var OPTIONAL_TABS = ["apps", "notifications", "calendar", "stats", "wallpaper"]

function defaults() { return { units: "c", weatherIdle: true, agentDot: true, pomoAutoFocus: true, hidden: [] } }

function parse(text) {
  var v
  try { v = JSON.parse(text) } catch (e) { return defaults() }
  if (!v || typeof v !== "object") return defaults()
  return {
    units: v.units === "f" ? "f" : "c",
    weatherIdle: v.weatherIdle !== false,
    agentDot: v.agentDot !== false,
    pomoAutoFocus: v.pomoAutoFocus !== false,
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
