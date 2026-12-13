import QtQuick
import Quickshell.Io
import qs.Commons
import "Model.js" as Model

// Polls `sushi-dns-status` (the only data source: it talks to AdGuard Home with the
// credentials in ~/.config/sushi/dns-filter.env, so none of that ever reaches QML)
// and runs the action helpers sushi-dns-{pause,profile,allow,update}. No daemon: one
// short-lived process per poll, every 60 s idle and every 10 s while the panel is open.
Item {
  id: root

  property var settings: ({})
  property bool panelOpen: false

  property var status: Model.parseStatus("")
  property bool loaded: false
  property string actionStatus: ""
  property string lastError: ""
  // Bumped each time the blocked counter rises between two polls; the bar icon pulses on it.
  property int pulseTick: 0

  readonly property bool busy: statusProcess.running || actionProcess.running
  readonly property int idleSec: intSetting("pollIntervalSec", 60, 10, 3600)
  readonly property bool showPercent: boolSetting("showPercent", false)

  property string _statusOutput: ""
  property var _lastBlocked: null
  property var _pendingAction: null

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }

  function intSetting(name, fallback, min, max) {
    var n = parseInt(String(setting(name, fallback)), 10)
    if (!isFinite(n)) n = fallback
    return Math.max(min, Math.min(max, n))
  }

  function boolSetting(name, fallback) {
    var v = setting(name, fallback)
    return v === true || v === "true" || v === 1
  }

  function refresh() {
    if (statusProcess.running) return
    statusProcess.command = ["sushi-dns-status"]
    statusProcess.running = true
  }

  function applyStatus(raw) {
    var next = Model.parseStatus(raw)
    if (Model.counterRose(_lastBlocked, next.blocked_today)) pulseTick += 1
    _lastBlocked = next.blocked_today
    // Re-publish only when something changed, so the panel's repeaters do not rebuild every poll.
    if (JSON.stringify(next) !== JSON.stringify(status)) status = next
    loaded = true
  }

  // Run one helper, then re-poll. Only one action at a time; a second click is ignored.
  function runAction(command, label) {
    if (actionProcess.running) return false
    actionStatus = label
    lastError = ""
    actionProcess.command = command
    actionProcess.running = true
    return true
  }

  function setProtection(on) { return runAction(["sushi-dns-pause", on ? "on" : "off"], on ? "Protection on" : "Protection off") }
  function pauseFor(seconds) { return runAction(["sushi-dns-pause", String(Math.round(seconds))], "Paused") }
  function setProfile(name) { return (name === "balanced" || name === "strict") && runAction(["sushi-dns-profile", name], "Profile: " + name) }
  function updateLists() { return runAction(["sushi-dns-update"], "Updating lists…") }
  function openUi() { return runAction(["sushi-dns-ui"], "Opening AdGuard…") }
  function allowDomain(domain) {
    if (!Model.isDomain(domain)) return false
    return runAction(["sushi-dns-allow", String(domain).toLowerCase().replace(/\.$/, "")], "Allowed " + domain)
  }

  Timer {
    id: pollTimer
    interval: Model.pollMs(root.panelOpen, root.idleSec)
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  // A poll that never exits (AdGuard hung mid-request) would otherwise block every later poll.
  Timer {
    id: pollWatchdog
    interval: 20000
    repeat: false
    running: statusProcess.running
    onTriggered: if (statusProcess.running) statusProcess.running = false
  }

  Timer {
    id: actionStatusTimer
    interval: 2500
    repeat: false
    onTriggered: root.actionStatus = ""
  }

  Process {
    id: statusProcess
    running: false
    command: []
    stdout: StdioCollector { id: statusStdout; waitForEnd: true; onStreamFinished: root._statusOutput = text }
    onExited: function(exitCode) {
      root.applyStatus(exitCode === 0 ? String(statusStdout.text || root._statusOutput || "") : "")
    }
  }

  Process {
    id: actionProcess
    running: false
    command: []
    stderr: StdioCollector { id: actionStderr; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.lastError = String(actionStderr.text || "").trim() || ("exit " + exitCode)
        root.actionStatus = ""
      } else {
        actionStatusTimer.restart()
      }
      root.refresh()
    }
  }
}
