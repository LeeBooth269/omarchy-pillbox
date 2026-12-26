// Run with: node tests/extras.test.js
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const src = fs.readFileSync(path.join(__dirname, "../Extras.js"), "utf8").replace(".pragma library", "")
const E = new Function(src + "; return { oneLine, rows, todos }")()

assert.equal(E.oneLine('<img src="x">hi\nthere', 80), "hi there")
assert.deepEqual(E.rows("nope"), [])
assert.deepEqual(E.todos('["a",1]'), ["a"])
console.log("ok")
