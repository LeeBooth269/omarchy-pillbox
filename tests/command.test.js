// Run with: node tests/command.test.js
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../Command.js"), "utf8").replace(".pragma library", "")
const C = new Function(src + "; return { parse, upcoming, list }")()

const now = new Date(2026, 11, 26, 13, 0).getTime() // a Saturday
const at = (line) => {
  const e = C.parse(line, now)
  const d = new Date(e.start * 1000)
  return [e.title, d.getMonth() + 1, d.getDate(), d.getHours(), d.getMinutes(), e.allDay]
}
assert.deepEqual(C.parse("timer 10", now), { kind: "timer", minutes: 10 })
assert.equal(C.parse("focus 25", now).kind, "focus")
assert.equal(C.parse("yt lo-fi beats", now).url, "https://www.youtube.com/results?search_query=lo-fi%20beats")
assert.deepEqual(C.parse("w amazon.co.uk", now), { kind: "open", url: "https://amazon.co.uk" })
assert.equal(C.parse("w http://localhost:3000/x", now).url, "http://localhost:3000/x")
assert.equal(C.parse("w localhost:8080", now).url, "https://localhost:8080")
assert.equal(C.parse("w milk", now).kind, "todo")
assert.equal(C.parse("w javascript:alert(1)", now).kind, "todo")
assert.deepEqual(at("Dentist at 3pm tomorrow"), ["Dentist", 12, 27, 15, 0, false])
assert.deepEqual(at("Lunch friday 12:30"), ["Lunch", 1, 1, 12, 30, false])
assert.deepEqual(at("Standup at 9"), ["Standup", 12, 27, 9, 0, false])
assert.deepEqual(at("Call mum in 2 hours"), ["Call mum", 12, 26, 15, 0, false])
assert.deepEqual(at("Party 5 Jan"), ["Party", 1, 5, 0, 0, true])
assert.equal(C.parse("Buy milk", now).kind, "todo")
assert.equal(C.parse("Read chapter 12", now).kind, "todo")
assert.equal(C.parse("todo call at 3pm", now).kind, "todo")
assert.equal(C.parse("tomorrow", now).kind, "todo")
assert.equal(C.upcoming([{ title: "old", start: 1 }, null], now).length, 0)
console.log("ok")
