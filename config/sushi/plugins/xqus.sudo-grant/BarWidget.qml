import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "xqus.sudo-grant"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool granted: false

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  Component.onCompleted: refresh()

  // Grants expire on their own, so poll lightly to keep the state honest.
  Timer {
    interval: 10000
    running: true
    repeat: true
    onTriggered: root.refresh()
  }

  // Re-check shortly after the grant terminal closes.
  Timer {
    id: recheck
    interval: 1500
    repeat: true
    property int ticks: 0
    onTriggered: {
      root.refresh()
      if (++ticks >= 40) { stop(); ticks = 0 }
    }
  }

  Process {
    id: statusProc
    command: ["omarchy-sudo-passwordless", "--active"]
    onExited: function(exitCode, exitStatus) {
      root.granted = exitCode === 0 && exitStatus === 0
      if (root.granted && recheck.running) { recheck.stop(); recheck.ticks = 0 }
    }
  }

  Process {
    id: disableProc
    command: ["omarchy-sudo-passwordless", "--disable"]
    onExited: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰟵"
    active: root.granted
    tooltipText: root.granted ? strings.t("tooltip.on") : strings.t("tooltip.off")
    onPressed: function(mouseButton) {
      if (root.granted) {
        if (!disableProc.running) disableProc.running = true
      } else {
        root.bar.run("omarchy-launch-floating-terminal-with-presentation omarchy-sudo-passwordless")
        recheck.ticks = 0
        recheck.start()
      }
    }
  }
}
