// Run with: node tests/notif.test.js
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../NotifModel.js"), "utf8").replace(".pragma library", "")
const N = new Function(src + "; return { history, ago, toggles, windowIndex }")()

const rows = JSON.stringify([
  { summary: "old", body: "a", ts: 100 },
  { summary: "new", body: "<b>bold</b> text", appIcon: "foot", ts: 200 },
  { summary: 5, ts: 300 },
  null,
  { summary: "no time" }
])
const h = N.history(rows, 0)
assert.deepEqual(h.map((r) => r.summary), ["new", "old"])
assert.equal(h[0].body, "bold text")
assert.equal(h[0].ts, 200000)
assert.equal(h[0].icon, "foot")
assert.equal(N.history("nonsense", 0).length, 0)
assert.equal(N.history("{}", 0).length, 0)
assert.equal(N.history(JSON.stringify(Array.from({ length: 50 }, (_, i) => ({ summary: "s" + i, ts: i }))), 0, 5).length, 5)
assert.equal(N.ago(0, 30000), "now")
assert.equal(N.ago(0, 5 * 60000), "5m")
assert.equal(N.ago(0, 3 * 3600000), "3h")
assert.equal(N.ago(0, 2 * 86400000), "2d")
assert.deepEqual(N.toggles("dnd=on\nnight=false\nawake=true\nrecording=false\n"), { dnd: true, night: false, awake: true, recording: false })
assert.deepEqual(N.toggles("garbage"), { dnd: false, night: false, awake: false, recording: false })
{
  const wins = [{ appId: "com.mitchellh.ghostty", title: "~/work" }, { appId: "org.omarchy.agent", title: "\u25d1 Fix the Bar" }, { appId: "com.mitchellh.ghostty", title: "~/other" }]
  const claude = { icon: "com.mitchellh.ghostty", summary: "Claude Code \u00b7 Fix the bar" }
  assert.equal(N.windowIndex(claude, wins), 1, "title match wins, in any app")
  assert.equal(N.windowIndex({ icon: "com.mitchellh.ghostty", summary: "Claude Code \u00b7 Gone" }, wins), 0, "falls back to the app")
  assert.equal(N.windowIndex({ icon: "org.x", summary: "Hello" }, wins), -1)
  assert.equal(N.windowIndex({ icon: "", summary: "A \u00b7 B" }, wins), -1)
  assert.equal(N.windowIndex(null, wins), -1)
}
console.log("ok")
