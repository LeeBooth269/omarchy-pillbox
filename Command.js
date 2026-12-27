.pragma library

// What a line typed into the panel means:
//   timer 10 · focus 25 · pomo (or pomo 50/10/20: focus/break/long break) · yt lo-fi · gh rust · g weather · w amazon.co.uk · todo milk
//   Dentist at 3pm tomorrow  -> an event
//   anything else            -> a to-do
var SITES = {
  yt: "https://www.youtube.com/results?search_query=",
  gh: "https://github.com/search?q=",
  g: "https://www.google.com/search?q="
}
var WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
var MONTHS = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

function parse(line, now) {
  var text = String(line || "").replace(/\s+/g, " ").trim()
  if (!text) return { kind: "none" }
  var m = text.match(/^(timer|focus) (\d{1,4})$/i)
  if (m) return { kind: m[1].toLowerCase(), minutes: Number(m[2]) }
  m = text.match(/^(?:pomo|pomodoro)(?: (\d{1,3})(?:\/(\d{1,3}))?(?:\/(\d{1,3}))?)?$/i)
  if (m) return { kind: "pomodoro", focus: Number(m[1] || 0), rest: Number(m[2] || 0), longRest: Number(m[3] || 0) }
  m = text.match(/^(yt|gh|g) (.+)$/i)
  if (m) return { kind: "open", url: SITES[m[1].toLowerCase()] + encodeURIComponent(m[2]) }
  m = text.match(/^w (\S+)$/i)
  if (m && site(m[1])) return { kind: "open", url: site(m[1]) }
  m = text.match(/^todo (.+)$/i)
  if (m) return { kind: "todo", text: m[1] }
  return event(text, now) || { kind: "todo", text: text }
}

// "amazon.co.uk" or "https://example.com/x" -> a web address; anything else -> null.
function site(word) {
  var url = /^https?:\/\//i.test(word) ? word : /^[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}([\/?#].*)?$|^localhost(:\d+)?([\/?#].*)?$/i.test(word) ? "https://" + word : ""
  return /^https?:\/\/[^\s\/?#]+/i.test(url) ? url : null
}

function event(text, now) {
  var rest = text, m
  var today = new Date(now)
  function take(re) {
    var found = rest.match(re)
    if (found) rest = rest.replace(re, " ")
    return found
  }

  if ((m = take(/\bin (\d{1,3}) ?(minutes?|mins?|hours?|hrs?)\b/i))) {
    var unit = /^h/i.test(m[2]) ? 3600000 : 60000
    return result(rest, now + Number(m[1]) * unit, false)
  }

  var day = null
  if (take(/\btomorrow\b/i)) day = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1)
  else if (take(/\btoday\b/i)) day = new Date(today.getFullYear(), today.getMonth(), today.getDate())
  else if ((m = take(new RegExp("\\b(?:on |next )?(" + WEEKDAYS.join("|") + ")\\b", "i")))) {
    var ahead = (WEEKDAYS.indexOf(m[1].toLowerCase()) - today.getDay() + 7) % 7 || 7
    day = new Date(today.getFullYear(), today.getMonth(), today.getDate() + ahead)
  } else if ((m = take(new RegExp("\\b(?:on )?(\\d{1,2})(?:st|nd|rd|th)? (" + MONTHS.join("|") + ")[a-z]*\\b", "i")))) {
    var month = MONTHS.indexOf(m[2].toLowerCase())
    day = new Date(today.getFullYear(), month, Number(m[1]))
    if (day.getMonth() !== month) return null
    if (day < new Date(today.getFullYear(), today.getMonth(), today.getDate())) day.setFullYear(day.getFullYear() + 1)
  }

  var hour = null, minute = 0
  if ((m = take(/\b(?:at )?(\d{1,2})(?:[:.](\d{2}))? ?(am|pm)\b/i))) {
    if (Number(m[1]) < 1 || Number(m[1]) > 12) return null
    hour = Number(m[1]) % 12 + (m[3].toLowerCase() === "pm" ? 12 : 0)
    minute = Number(m[2] || 0)
  } else if ((m = take(/\b(?:at )?([01]?\d|2[0-3]):([0-5]\d)\b/))) {
    hour = Number(m[1])
    minute = Number(m[2])
  } else if ((m = take(/\bat ([01]?\d|2[0-3])\b/i))) {
    hour = Number(m[1])
  }
  if (minute > 59 || (hour === null && !day)) return null

  if (hour === null) return result(rest, day.getTime(), true)
  var when = day || new Date(today.getFullYear(), today.getMonth(), today.getDate())
  when.setHours(hour, minute, 0, 0)
  if (!day && when.getTime() <= now) when.setDate(when.getDate() + 1)
  return result(rest, when.getTime(), false)
}

function result(rest, ms, allDay) {
  var title = rest.replace(/\s+/g, " ").trim()
  return title ? { kind: "event", title: title.slice(0, 120), start: Math.round(ms / 1000), allDay: allDay } : null
}

// Saved events that are not over yet, soonest first.
function upcoming(events, now) {
  return events.filter(function(e) {
    return e && typeof e.title === "string" && typeof e.start === "number"
      && e.start * 1000 + (e.allDay ? 86400000 : 60000) > now
  }).sort(function(a, b) { return a.start - b.start }).slice(0, 50)
}

function list(text) {
  try {
    var v = JSON.parse(text)
    return Array.isArray(v) ? v : []
  } catch (e) {
    return []
  }
}
