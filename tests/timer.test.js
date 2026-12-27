// Run with: node tests/timer.test.js
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../TimerModel.js"), "utf8").replace(".pragma library", "")
const M = new Function(src + "; return { idle, start, phase, left, toggle, add, tick, parse, clock, pomoIdle, pomoStart, pomoMinutes, pomoNext, pomoPosition, pomoParse }")()

let t = M.start("5", 1000)
assert.equal(M.phase(t), "running")
t = M.toggle(t, 61000)
assert.equal(M.phase(t), "paused")
assert.equal(M.left(t, 999999), 240000)
t = M.toggle(M.add(t, 1, 0), 100000)
assert.equal(M.left(t, 100000), 300000)
assert.equal(M.phase(M.tick(t, t.endsAt)), "done")
for (const bad of ["", "abc", -1, 0, 1e9]) assert.equal(M.phase(M.start(bad, 0)), "idle")
for (const bad of ["", "null", "{}", '{"total":"1","endsAt":0,"remaining":0}']) assert.equal(M.phase(M.parse(bad)), "idle")
assert.equal(M.clock(299001), "5:00")
assert.equal(M.clock(3600000), "1:00:00")

// Pomodoro rounds: focus, break, focus, break, focus, break, focus, long break, then round 5.
let p = M.pomoStart(25, 5, 15)
const seq = []
for (let i = 0; i < 9; i++) { seq.push(p.kind + ":" + M.pomoMinutes(p) + ":" + M.pomoPosition(p)); p = M.pomoNext(p) }
assert.deepEqual(seq, ["focus:25:1", "break:5:1", "focus:25:2", "break:5:2", "focus:25:3", "break:5:3", "focus:25:4", "long:15:4", "focus:25:1"])
assert.equal(p.round, 5)
assert.equal(M.pomoStart(0, 0, 0).focus, 25)
assert.equal(M.pomoStart(50, 10, 999).longRest, 15)
assert.equal(M.pomoNext(M.pomoIdle()).on, false)
assert.deepEqual(M.pomoParse(JSON.stringify(M.pomoStart(30, 6, 20))), M.pomoStart(30, 6, 20))
assert.equal(M.pomoParse("junk").on, false)
assert.equal(M.pomoParse(JSON.stringify({ on: true, kind: "nap", round: 1, focus: 1, rest: 1, longRest: 1, every: 4 })).on, false)
console.log("ok")
