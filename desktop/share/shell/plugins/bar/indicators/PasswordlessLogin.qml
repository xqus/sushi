import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarIndicator {
  id: root

  property bool granted: false
  property bool refreshPending: false

  active: granted
  activeText: ""
  activeTooltipText: I18n.t("bar.disablePasswordlessLogin")
  useActiveColor: true
  activeColor: Commons.Color.urgent
  revealWhenInactive: false

  function refresh() {
    if (!root.bar) return
    if (statusProc.running) {
      root.refreshPending = true
      return
    }
    root.refreshPending = false
    statusProc.running = true
  }

  onBarChanged: refresh()
  Component.onCompleted: refresh()

  // No polling: sushi-setup-security-passwordless-login refreshes
  // sushi.indicators on enable and disable.
  Connections {
    target: root.indicatorHost
    ignoreUnknownSignals: true
    function onRefreshRequested() { root.refresh() }
  }

  Process {
    id: statusProc
    command: ["sushi-setup-security-passwordless-login", "--active"]
    onExited: function(exitCode, exitStatus) {
      root.granted = exitCode === 0 && exitStatus === 0
      if (root.refreshPending) Qt.callLater(root.refresh)
    }
  }

  onPressed: function() {
    if (!root.bar || !root.granted) return
    root.bar.run("sushi-launch-floating-terminal-with-presentation sushi-setup-security-passwordless-login --disable")
  }
}
