// Run with: node tests/stats.test.js
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../StatsModel.js"), "utf8").replace(".pragma library", "")
const S = new Function(src + "; return { memory, cpuSample, cpuPercent, disk, github, addTime, total, top, parseLog, duration, agents, tokens, until, weather, weatherGlyph, warnings }")()

assert.deepEqual(S.memory("MemTotal: 100 kB\nMemAvailable: 40 kB\n"), { total: 102400, used: 61440 })
assert.equal(S.cpuPercent(S.cpuSample("cpu 0 0 0 0 0 0 0 0"), S.cpuSample("cpu 25 0 0 75 0 0 0 0")), 25)
assert.equal(S.disk("1B-blocks Used Avail\n 200 50 150\n").percent, 25)
assert.equal(S.disk("garbage"), null)
assert.equal(S.github('{"message":"Bad credentials"}'), null)
let log = {}
for (let d = 1; d <= 9; d++) log = S.addTime(log, "2026-12-0" + d, "foot", 5)
assert.equal(Object.keys(log).length, 7)
log = S.addTime(log, "2026-12-09", "foot", 5)
assert.equal(S.total(log["2026-12-09"]), 10)
assert.equal(S.top({ a: 1, b: 9 }, 1)[0].app, "b")
assert.deepEqual(S.parseLog("[1]"), {})
assert.equal(S.duration(3900), "1h 5m")

const now = Date.parse("2026-12-27T15:00:00Z")
const usage = [
  '{"name":"Claude","ready":true,"limitsStale":false,"todayTotalTokens":8626590,"limits":[{"title":"Session","percent":0.06,"resetsAt":"2026-12-27T17:00:00+00:00"},{"title":"Weekly","percent":0.5,"resetsAt":"2027-01-02T14:00:00+00:00"}]}',
  '{"name":"Codex","ready":true,"limits":[{"label":"720h window","percent":0.9,"resetsAt":"2026-12-27T14:00:00+00:00"}]}',
  '{"name":"Cursor","ready":false,"limits":[]}',
  '{"name":"Grok","ready":true,"limits":[]}',
  "not json"
].join("\n")
const ag = S.agents(usage, now)
assert.deepEqual(ag.map((a) => a.name), ["Claude", "Codex"])
assert.equal(ag[0].peak, 0.5)
assert.equal(ag[1].limits[0].percent, 0) // its window has already reset
assert.equal(ag[1].limits[0].title, "720h window")
assert.equal(S.agents("", now).length, 0)
assert.equal(S.tokens(8626590), "8.6M")
assert.equal(S.tokens(1500), "2k")
assert.equal(S.until(now + 125 * 60000, now), "2h 5m")
assert.equal(S.until(now + 5 * 86400000, now), "5d")
const w = S.weather(JSON.stringify({
  current_condition: [{ temp_C: "11", FeelsLikeC: "6", humidity: "86", windspeedKmph: "31", weatherCode: "176", weatherDesc: [{ value: "Patchy rain nearby" }] }],
  weather: [{ date: "2026-12-27", maxtempC: "11", mintempC: "7", hourly: [0, 1, 2, 3, { weatherCode: "122" }] }, { date: "2026-12-28", maxtempC: "10", mintempC: "8" }]
}))
assert.equal(w.temp, 11)
assert.equal(w.days[0].code, 122)
assert.equal(w.days[1].code, 176)
assert.equal(S.weather("<html>"), null)
assert.equal(S.weatherGlyph(113).length, 2)
assert.notEqual(S.weatherGlyph(113), S.weatherGlyph(296))
const hot = [{ name: "Claude", limits: [{ title: "Session", percent: 0.93, resetsAt: 5 }, { title: "Weekly", percent: 0.4, resetsAt: 9 }] }]
let w1 = S.warnings(hot, {})
assert.equal(w1.length, 1)
assert.equal(w1[0].percent, 93)
assert.equal(w1[0].level, 90)
const seen = { [w1[0].key]: true }
assert.equal(S.warnings(hot, seen).length, 0)
hot[0].limits[0].percent = 1
w1 = S.warnings(hot, seen)
assert.equal(w1.length, 1)
assert.equal(w1[0].level, 100)
hot[0].limits[0].resetsAt = 6 // a new window warns again
assert.equal(S.warnings(hot, seen).length, 1)
console.log("ok")
