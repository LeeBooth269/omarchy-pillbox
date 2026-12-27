// Run with: node tests/i18n.test.js
// Every language has exactly the English keys, with the same %1 %2 placeholders.
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const dir = path.join(__dirname, "../i18n")
const load = (f) => JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"))
const en = load("en.json")
const slots = (s) => (String(s).match(/%\d/g) || []).sort().join("")
const langs = fs.readdirSync(dir).filter((f) => f.endsWith(".json") && f !== "en.json")
assert.ok(langs.length >= 4, "translations are present")
for (const f of langs) {
  const t = load(f)
  assert.deepEqual(Object.keys(t).sort(), Object.keys(en).sort(), f + " has the English keys")
  for (const k of Object.keys(en)) assert.equal(slots(t[k]), slots(en[k]), f + ": " + k)
}
// Every string the code asks for exists in English.
const used = new Set()
for (const f of fs.readdirSync(path.join(__dirname, ".."))) {
  if (!/\.(qml|js)$/.test(f)) continue
  const src = fs.readFileSync(path.join(__dirname, "..", f), "utf8")
  for (const m of src.matchAll(/strings\.tn?\(\s*"([A-Za-z]+)"/g)) used.add(m[1])
}
for (const k of used) assert.ok(k in en, "missing in en.json: " + k)
console.log("ok")
