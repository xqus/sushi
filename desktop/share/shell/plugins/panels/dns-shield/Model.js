// Pure helpers for the DNS shield widget: no QML, no I/O, testable with node.
// Input is the JSON object printed by `sushi-dns-status` (see system/dns-filter/bin).

// Nerd Font (Material Design) glyphs, verified in JetBrainsMono Nerd Font:
// md-shield_check F0565, md-shield_half F1360, md-shield_alert F0ECC, md-shield_off F099E.
function glyph(codePoint) {
  var n = codePoint - 0x10000
  return String.fromCharCode(0xD800 + (n >> 10), 0xDC00 + (n & 0x3FF))
}

var GLYPHS = {
  protected: glyph(0xF0565),
  paused: glyph(0xF1360),
  degraded: glyph(0xF0ECC),
  off: glyph(0xF099E),
  refresh: glyph(0xF0450),
  check: glyph(0xF012C),
  pause: glyph(0xF03E4),
  play: glyph(0xF040A),
  openUi: glyph(0xF03CC)
}

var EMPTY = {
  state: "off", resolving: false, service_active: false, protection_enabled: false,
  pause_remaining_s: 0, queries_today: 0, blocked_today: 0, blocked_percent: 0,
  upstream: { unbound: null, filter: false }, lists: [], lists_oldest_age_h: null,
  leak: null, fail_open: false, profile: "custom", list_interval_h: null,
  hourly: { queries: [], blocked: [] }, top_blocked: [], top_lists: [], recent_blocks: [], reason: ""
}

function num(v) {
  var n = Number(v)
  return isFinite(n) ? n : 0
}

// Parse the helper's output; anything unusable yields the "off" skeleton so the
// bar never shows stale or half-built data.
function parseStatus(raw) {
  var obj = null
  try { obj = JSON.parse(String(raw || "")) } catch (e) { obj = null }
  var out = {}
  for (var k in EMPTY) out[k] = EMPTY[k]
  if (!obj || typeof obj !== "object") {
    out.reason = "no status"
    return out
  }
  for (var key in obj) out[key] = obj[key]
  out.queries_today = num(out.queries_today)
  out.blocked_today = num(out.blocked_today)
  out.pause_remaining_s = num(out.pause_remaining_s)
  out.blocked_percent = num(out.blocked_percent)
  if (!(out.lists instanceof Array)) out.lists = []
  if (!(out.top_blocked instanceof Array)) out.top_blocked = []
  if (!(out.top_lists instanceof Array)) out.top_lists = []
  if (!(out.recent_blocks instanceof Array)) out.recent_blocks = []
  if (!out.hourly || typeof out.hourly !== "object") out.hourly = { queries: [], blocked: [] }
  if (!out.upstream || typeof out.upstream !== "object") out.upstream = { unbound: null, filter: false }
  return out
}

// False on a machine without the DNS filter (no helper output, or no credentials file):
// the widget then hides itself instead of showing a permanent "off".
function available(st) {
  var r = String(st.reason || "")
  return !(st.state === "off" && (r === "no status" || r === "no credentials" || r === "jq missing"))
}

function percent(blocked, total) {
  var t = num(total)
  if (t <= 0) return 0
  return Math.round(num(blocked) * 1000 / t) / 10
}

function formatNumber(n) {
  var s = String(Math.round(num(n)))
  var neg = s.charAt(0) === "-"
  if (neg) s = s.slice(1)
  var out = ""
  while (s.length > 3) {
    out = " " + s.slice(-3) + out
    s = s.slice(0, -3)
  }
  return (neg ? "-" : "") + s + out
}

function formatPercent(p) {
  var v = Math.round(num(p) * 10) / 10
  return (v % 1 === 0 ? v.toFixed(0) : v.toFixed(1)) + "%"
}

// "4m", "59m", "1h 05m" for a countdown in seconds.
function formatRemaining(seconds) {
  var s = Math.max(0, Math.round(num(seconds)))
  if (s < 60) return s + "s"
  var m = Math.ceil(s / 60)
  if (m < 60) return m + "m"
  var h = Math.floor(m / 60)
  var r = m % 60
  return h + "h " + (r < 10 ? "0" : "") + r + "m"
}

// Minutes left, rounded up, for the small badge next to the bar icon.
function pausedBadge(seconds) {
  var s = Math.max(0, num(seconds))
  if (s <= 0) return ""
  return String(Math.ceil(s / 60))
}

// Why the state is not "protected", most important first. Returns [{code, text}].
function issues(st) {
  var out = []
  if (st.state === "off" && st.reason && !st.service_active) {
    out.push({ code: "unreachable", text: st.resolving ? "AdGuard Home is unreachable; names still resolve, unfiltered" : "AdGuard Home is unreachable and names do not resolve" })
    return out
  }
  if (st.fail_open) out.push({ code: "fail-open", text: "resolver failed over to the fail-open servers (unfiltered)" })
  if (st.upstream && st.upstream.unbound === false) out.push({ code: "upstream", text: "unbound is not answering; using the DoT fallback" })
  if (st.leak) out.push({ code: "leak", text: "a network link bypasses the filter" })
  if (st.lists_oldest_age_h !== null && st.lists_oldest_age_h !== undefined && num(st.lists_oldest_age_h) > 72)
    out.push({ code: "stale", text: "filter lists are older than 3 days" })
  return out
}

// Display state for the bar: kind is protected | paused | degraded | off.
// colorRole maps to a theme colour in Panel.qml: success | warning | caution | urgent.
function barState(st) {
  var s = st.state
  var unreachable = s === "off" && !!st.reason && !st.service_active
  var kind
  if (unreachable) kind = "degraded"
  else if (s === "paused") kind = "paused"
  else if (s === "degraded") kind = "degraded"
  else if (s === "protected") kind = "protected"
  else kind = "off"
  var role = { protected: "success", paused: "warning", degraded: "caution", off: "urgent" }[kind]
  return {
    kind: kind,
    colorRole: role,
    glyph: GLYPHS[kind],
    badge: kind === "paused" ? pausedBadge(st.pause_remaining_s) : "",
    unreachable: unreachable
  }
}

function title(st) {
  switch (barState(st).kind) {
    case "protected": return "Protected"
    case "paused": return "Paused"
    case "degraded": return "Degraded"
    default: return "Protection off"
  }
}

function tooltip(st) {
  var base = "blocked " + formatNumber(st.blocked_today) + " / total " + formatNumber(st.queries_today) +
    " (" + formatPercent(percent(st.blocked_today, st.queries_today)) + ")"
  var b = barState(st)
  if (b.kind === "paused") return "DNS shield paused, " + formatRemaining(st.pause_remaining_s) + " left; " + base
  if (b.kind === "off") return "DNS shield off; " + base
  if (b.kind === "degraded") {
    var list = issues(st)
    return "DNS shield degraded" + (list.length ? ": " + list[0].text : "") + "; " + base
  }
  return base
}

// One line describing the resolution path.
function upstreamLine(st) {
  if (st.state === "off" && st.reason && !st.service_active)
    return st.resolving ? "filter down → resolved fail-open (unfiltered)" : "filter down, resolver not answering"
  if (st.fail_open) return "resolved fail-open: unfiltered servers in use"
  if (!st.protection_enabled) return "filter paused → unbound (recursive)"
  if (st.upstream && st.upstream.unbound === false) return "filter → DoT fallback (unbound not answering)"
  return "filter → unbound (recursive, DNSSEC); fail-open ready"
}

// 24 bars, oldest first, last = the current hour. total/blocked are normalised to
// the tallest total so the blocked part reads as a share of the same column.
// Missing history is padded with zeros at the front.
function hourBars(hourly, nowHour) {
  var q = (hourly && hourly.queries) || []
  var b = (hourly && hourly.blocked) || []
  var n = 24
  var maxQ = 1
  for (var i = 0; i < q.length; i++) maxQ = Math.max(maxQ, num(q[i]))
  var bars = []
  for (var j = 0; j < n; j++) {
    var qi = j - (n - q.length)
    var total = qi >= 0 && qi < q.length ? num(q[qi]) : 0
    var bi = j - (n - b.length)
    var blocked = bi >= 0 && bi < b.length ? Math.min(num(b[bi]), total) : 0
    var hour = typeof nowHour === "number" ? (((nowHour - (n - 1 - j)) % 24) + 24) % 24 : -1
    bars.push({ hour: hour, total: total, blocked: blocked, totalFrac: total / maxQ, blockedFrac: blocked / maxQ })
  }
  return bars
}

// "just now", "3m", "2h" from an RFC3339 timestamp.
function ageText(iso, nowMs) {
  var t = Date.parse(String(iso || ""))
  if (!isFinite(t)) return ""
  var d = Math.max(0, ((typeof nowMs === "number" ? nowMs : Date.now()) - t) / 1000)
  if (d < 45) return "now"
  if (d < 3600) return Math.round(d / 60) + "m"
  if (d < 86400) return Math.round(d / 3600) + "h"
  return Math.round(d / 86400) + "d"
}

// Age of a filter list in whole hours (from the helper) as "5h" / "2d".
function listAge(ageH) {
  if (ageH === null || ageH === undefined) return "never"
  var h = num(ageH)
  if (h < 1) return "<1h"
  if (h < 48) return h + "h"
  return Math.floor(h / 24) + "d"
}

function formatRules(n) {
  var v = num(n)
  if (v >= 1000000) return (Math.round(v / 100000) / 10) + "M"
  if (v >= 1000) return Math.round(v / 1000) + "k"
  return String(v)
}

// True when the blocked counter rose between two polls (drives the pulse). A drop
// (stats reset at midnight, restart) is not a rise.
function counterRose(prev, next) {
  return prev !== null && prev !== undefined && num(next) > num(prev)
}

// Hostname only; anything else is refused before it reaches `sushi-dns-allow`.
function isDomain(s) {
  var d = String(s || "").toLowerCase().replace(/\.$/, "")
  return d.length <= 253 && /^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9-]{2,63}$/.test(d)
}

// Poll interval: 60 s idle (setting), 10 s while the panel is open.
function pollMs(openPanel, idleSec) {
  var idle = Math.min(3600, Math.max(10, Math.round(num(idleSec) || 60)))
  return (openPanel ? Math.min(10, idle) : idle) * 1000
}

if (typeof module !== "undefined") {
  module.exports = {
    GLYPHS: GLYPHS, parseStatus: parseStatus, available: available, percent: percent, formatNumber: formatNumber,
    formatPercent: formatPercent, formatRemaining: formatRemaining, pausedBadge: pausedBadge,
    issues: issues, barState: barState, title: title, tooltip: tooltip, upstreamLine: upstreamLine,
    hourBars: hourBars, ageText: ageText, listAge: listAge, formatRules: formatRules,
    counterRose: counterRose, isDomain: isDomain, pollMs: pollMs
  }
}
