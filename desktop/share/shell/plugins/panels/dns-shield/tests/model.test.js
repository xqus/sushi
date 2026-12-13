// node tests/model.test.js  (pure Model.js against the dns-filter fixtures)
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const M = require("../Model.js")
const FIX = path.join(__dirname, "../../../../../../../system/dns-filter/tests/fixtures/widget-status.json")
const raw = fs.readFileSync(FIX, "utf8")
const st = M.parseStatus(raw)
const clone = (o) => JSON.parse(JSON.stringify(o))

// glyphs are the verified code points
assert.strictEqual(M.GLYPHS.protected.codePointAt(0), 0xF0565)
assert.strictEqual(M.GLYPHS.off.codePointAt(0), 0xF099E)
assert.strictEqual(M.GLYPHS.degraded.codePointAt(0), 0xF0ECC)
assert.strictEqual(M.GLYPHS.paused.codePointAt(0), 0xF1360)
assert.strictEqual(M.GLYPHS.openUi.codePointAt(0), 0xF03CC)

// parse + junk
assert.strictEqual(M.parseStatus("").state, "off")
assert.strictEqual(M.parseStatus("not json").lists.length, 0)
assert.strictEqual(st.queries_today, 9876)

// hidden when the filter is not installed
assert.ok(!M.available(M.parseStatus("")))
assert.ok(!M.available(M.parseStatus('{"state":"off","reason":"no credentials"}')))
assert.ok(M.available(M.parseStatus('{"state":"off","reason":"api unreachable (unit: failed)"}')))

// protected
let b = M.barState(st)
assert.strictEqual(b.kind, "protected"); assert.strictEqual(b.colorRole, "success"); assert.strictEqual(b.badge, "")
assert.strictEqual(M.tooltip(st), "blocked 1 234 / total 9 876 (12.5%)")
assert.deepStrictEqual(M.issues(st), [])
assert.match(M.upstreamLine(st), /unbound/)

// paused: amber with minutes left
const p = clone(st); p.state = "paused"; p.protection_enabled = false; p.pause_remaining_s = 212
b = M.barState(p)
assert.strictEqual(b.kind, "paused"); assert.strictEqual(b.colorRole, "warning"); assert.strictEqual(b.badge, "4")
assert.match(M.tooltip(p), /paused, 4m left/)

// degraded: each cause
for (const [mut, code] of [
  [(d) => { d.state = "degraded"; d.fail_open = true }, "fail-open"],
  [(d) => { d.state = "degraded"; d.upstream.unbound = false }, "upstream"],
  [(d) => { d.state = "degraded"; d.leak = true }, "leak"],
  [(d) => { d.state = "degraded"; d.lists_oldest_age_h = 100 }, "stale"]]) {
  const d = clone(st); mut(d)
  assert.strictEqual(M.barState(d).kind, "degraded"); assert.strictEqual(M.barState(d).colorRole, "caution")
  assert.strictEqual(M.issues(d)[0].code, code)
}

// unreachable AdGuard but resolving -> degraded; protection switched off -> off (red)
const u = M.parseStatus('{"state":"off","service_active":false,"reason":"api unreachable","resolving":true}')
assert.strictEqual(M.barState(u).kind, "degraded"); assert.strictEqual(M.issues(u)[0].code, "unreachable")
assert.match(M.upstreamLine(u), /fail-open/)
const o = clone(st); o.state = "off"; o.protection_enabled = false
assert.strictEqual(M.barState(o).kind, "off"); assert.strictEqual(M.barState(o).colorRole, "urgent")

// numbers
assert.strictEqual(M.percent(1234, 9876), 12.5); assert.strictEqual(M.percent(1, 0), 0)
assert.strictEqual(M.formatPercent(12.5), "12.5%"); assert.strictEqual(M.formatPercent(10), "10%")
assert.strictEqual(M.formatRemaining(3900), "1h 05m"); assert.strictEqual(M.formatRemaining(20), "20s"); assert.strictEqual(M.formatRemaining(300), "5m")
assert.strictEqual(M.formatRules(233709), "234k"); assert.strictEqual(M.formatRules(1300000), "1.3M")
assert.strictEqual(M.listAge(0), "<1h"); assert.strictEqual(M.listAge(7), "7h"); assert.strictEqual(M.listAge(72), "3d"); assert.strictEqual(M.listAge(null), "never")

// hourly bars: 24, tallest column = 1, blocked never above total, hour labels wrap
const bars = M.hourBars(st.hourly, 9)
assert.strictEqual(bars.length, 24)
assert.strictEqual(Math.max(...bars.map((x) => x.totalFrac)), 1)
assert.ok(bars.every((x) => x.blocked <= x.total && x.blockedFrac <= x.totalFrac))
assert.strictEqual(bars[23].hour, 9); assert.strictEqual(bars[0].hour, 10)
assert.strictEqual(M.hourBars({ queries: [5], blocked: [1] }, 3)[23].total, 5)
assert.strictEqual(M.hourBars({}, 3)[0].totalFrac, 0)

// lists, blocks
assert.strictEqual(st.top_blocked.length <= 8, true)
assert.strictEqual(st.top_lists[0].name, "HaGeZi Pro")
assert.ok(!JSON.stringify(st).includes("client"), "no client addresses in the widget data")
assert.strictEqual(M.ageText("2026-12-13T09:14:02.5+01:00", Date.parse("2026-12-13T09:17:02+01:00")), "3m")
assert.strictEqual(M.ageText("junk"), "")

// pulse + validation + polling
assert.ok(M.counterRose(10, 11)); assert.ok(!M.counterRose(10, 10)); assert.ok(!M.counterRose(10, 3)); assert.ok(!M.counterRose(null, 3))
assert.ok(M.isDomain("ad.doubleclick.net")); assert.ok(M.isDomain("EXAMPLE.com.")); assert.ok(!M.isDomain("a;b.com")); assert.ok(!M.isDomain("localhost")); assert.ok(!M.isDomain("||x.com^"))
assert.strictEqual(M.pollMs(false, 60), 60000); assert.strictEqual(M.pollMs(true, 60), 10000); assert.strictEqual(M.pollMs(false, 1), 10000)
console.log("dns-shield Model.js: all tests passed")
