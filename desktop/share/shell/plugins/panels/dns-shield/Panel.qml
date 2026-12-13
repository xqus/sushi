import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// DNS shield: bar icon + popout for the system DNS filter (AdGuard Home -> unbound).
// All data comes from Service.qml, which only runs the sushi-dns-* helper scripts.
Panel {
  id: root
  moduleName: "sushi.dns-shield"
  ipcTarget: "sushi.dns-shield"
  manageIpc: false

  // Items inside the panel's lazily built content, null until it first opens.
  readonly property Item panelFlick: panel.loadedContent ? panel.loadedContent.panelFlick : null

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property var st: shield.status
  readonly property var shieldState: Model.barState(st)
  readonly property var issueList: Model.issues(st)
  readonly property var bars: Model.hourBars(st.hourly, new Date().getHours())
  readonly property bool paused: shieldState.kind === "paused"
  property bool confirmStrict: false

  // Theme colours only: green (success) = protected, yellow (warning) = paused,
  // warning blended toward urgent = degraded, urgent = off.
  readonly property color stateColor: {
    var role = shieldState.colorRole
    if (role === "success") return Commons.Color.success
    if (role === "warning") return Commons.Color.warning
    if (role === "caution") return Qt.tint(Commons.Color.warning, Util.alpha(Commons.Color.urgent, 0.55))
    return Commons.Color.urgent
  }

  function tr(key, fallback) { return Commons.I18n.t("dnsShield." + key, fallback) }

  visible: shield.loaded && Model.available(st)
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight

  function refresh() { shield.refresh() }

  onOpenedChanged: {
    shield.panelOpen = opened
    if (opened) {
      confirmStrict = false
      shield.refresh()
      if (panelFlick) panelFlick.contentY = 0
      Qt.callLater(function() { if (panel.loadedContent) panel.loadedContent.forceActiveFocus() })
    }
  }

  Service {
    id: shield
    settings: root.settings
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function refresh(): string { shield.refresh(); return "ok" }
    function status(): string { return Model.tooltip(shield.status) }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.shieldState.glyph
    foreground: root.stateColor
    labelText: root.paused ? root.shieldState.badge + "m"
      : (shield.showPercent && !vertical ? Model.formatPercent(Model.percent(root.st.blocked_today, root.st.queries_today)) : "")
    tooltipText: Model.tooltip(root.st)

    // Short pulse when the blocked counter rises.
    SequentialAnimation {
      id: pulse
      NumberAnimation { target: button; property: "scale"; to: 1.28; duration: Style.duration(110); easing.type: Easing.OutQuad }
      NumberAnimation { target: button; property: "scale"; to: 1.0; duration: Style.duration(240); easing.type: Easing.InOutQuad }
    }
    Connections {
      target: shield
      function onPulseTickChanged() { pulse.restart() }
    }

    onPressed: function(b) {
      if (b === Qt.RightButton) shield.refresh()
      else if (b === Qt.MiddleButton) { if (root.paused || !root.st.protection_enabled) shield.setProtection(true); else shield.pauseFor(300) }
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(680))

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias panelFlick: panelFlick
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      blocked: root.confirmStrict
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) {
        if (t === "o" || t === "O") shield.setProtection(!root.st.protection_enabled)
        else if (t === "p") shield.pauseFor(300)
        else if (t === "P") shield.pauseFor(3600)
        else if (t === "u" || t === "U") shield.updateLists()
        else if (t === "r" || t === "R") shield.refresh()
        else if (t === "b" || t === "B") shield.setProfile("balanced")
        else if (t === "s" || t === "S") root.confirmStrict = true
        else if (t === "w" || t === "W") shield.openUi()
      }

      // Keys while the Strict confirmation is up (the catcher forwards them when blocked).
      Item {
        id: confirmKeys
        focus: root.confirmStrict
        Keys.onPressed: function(event) {
          if (strictConfirm.handleKey(event)) event.accepted = true
        }
      }
      Connections {
        target: root
        function onConfirmStrictChanged() {
          if (root.confirmStrict) { strictConfirm.selectedIndex = 0; confirmKeys.forceActiveFocus() }
          else keyCatcher.forceActiveFocus()
        }
      }

      Flickable {
        id: panelFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
          id: column
          width: panelFlick.width
          spacing: Style.space(12)

          // Header: state, and the protection switch.
          PanelHero {
            id: hero
            width: parent.width
            title: root.tr("title", "DNS shield")
            meta: {
              var k = root.shieldState.kind
              if (k === "protected") return root.tr("statusProtected", "Protected") + " · " + root.st.profile
              if (k === "paused") return root.tr("statusPaused", "Paused") + " · " + Model.formatRemaining(root.st.pause_remaining_s) + " " + root.tr("left", "left")
              if (k === "degraded") return root.tr("statusDegraded", "Degraded")
              return root.tr("statusOff", "Protection off")
            }
            foreground: root.foreground
            fontFamily: root.fontFamily
            iconComponent: Component {
              Text {
                text: root.shieldState.glyph
                color: root.stateColor
                font.family: root.fontFamily
                font.pixelSize: Style.font.display
                textFormat: Text.PlainText
              }
            }
            trailingControl: Component {
              ToggleSwitch {
                id: powerSwitch
                checked: root.st.protection_enabled
                busy: shield.busy
                foreground: hero.foreground
                onToggled: shield.setProtection(!root.st.protection_enabled)
                PanelToolTip {
                  visible: powerSwitch.containsMouse
                  text: root.st.protection_enabled ? root.tr("turnOff", "Turn protection off (o)") : root.tr("turnOn", "Turn protection on (o)")
                  fontFamily: hero.fontFamily
                }
              }
            }
          }

          Text {
            visible: shield.actionStatus !== "" || shield.lastError !== ""
            width: parent.width
            textFormat: Text.PlainText
            text: shield.lastError !== "" ? shield.lastError : shield.actionStatus
            color: shield.lastError !== "" ? Commons.Color.urgent : root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            wrapMode: Text.WordWrap
          }

          Repeater {
            model: root.issueList
            Text {
              required property var modelData
              width: column.width
              textFormat: Text.PlainText
              text: Model.GLYPHS.degraded + "  " + modelData.text
              color: root.stateColor
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              wrapMode: Text.WordWrap
            }
          }

          // Big counters.
          Row {
            width: parent.width
            spacing: Style.space(8)
            Repeater {
              model: [
                { value: Model.formatNumber(root.st.blocked_today), label: root.tr("blockedToday", "blocked today"), accent: true },
                { value: Model.formatNumber(root.st.queries_today), label: root.tr("totalQueries", "total queries"), accent: false },
                { value: Model.formatPercent(Model.percent(root.st.blocked_today, root.st.queries_today)), label: root.tr("percentBlocked", "blocked"), accent: false }
              ]
              Column {
                required property var modelData
                width: (column.width - Style.space(16)) / 3
                spacing: Style.space(2)
                Text {
                  width: parent.width
                  text: modelData.value
                  textFormat: Text.PlainText
                  color: modelData.accent ? root.stateColor : root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.display
                  font.bold: true
                  fontSizeMode: Text.HorizontalFit
                  minimumPixelSize: Style.font.title
                  horizontalAlignment: Text.AlignLeft
                }
                Text {
                  width: parent.width
                  text: modelData.label
                  textFormat: Text.PlainText
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                }
              }
            }
          }

          // Last 24 hours: grey = all queries, coloured = blocked.
          Column {
            width: parent.width
            spacing: Style.space(4)
            Item {
              id: chart
              width: parent.width
              height: Style.space(56)
              readonly property real gap: Style.space(2)
              readonly property real barWidth: (width - gap * 23) / 24
              Repeater {
                model: root.bars
                Item {
                  required property var modelData
                  required property int index
                  x: index * (chart.barWidth + chart.gap)
                  width: chart.barWidth
                  height: chart.height
                  Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(modelData.total > 0 ? 2 : 0, modelData.totalFrac * parent.height)
                    radius: Math.min(2, width / 2)
                    color: Util.alpha(root.foreground, 0.22)
                  }
                  Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(modelData.blocked > 0 ? 2 : 0, modelData.blockedFrac * parent.height)
                    radius: Math.min(2, width / 2)
                    color: root.stateColor
                  }
                  MouseArea {
                    id: barHover
                    anchors.fill: parent
                    hoverEnabled: true
                    PanelToolTip {
                      visible: barHover.containsMouse
                      text: (modelData.hour >= 0 ? (modelData.hour < 10 ? "0" : "") + modelData.hour + ":00  " : "")
                        + Model.formatNumber(modelData.blocked) + " / " + Model.formatNumber(modelData.total)
                      fontFamily: root.fontFamily
                    }
                  }
                }
              }
            }
            Item {
              width: parent.width
              height: axisLeft.implicitHeight
              Text { id: axisLeft; text: root.tr("hours24", "24 h ago"); textFormat: Text.PlainText; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
              Text { anchors.right: parent.right; text: root.tr("now", "now"); textFormat: Text.PlainText; color: root.dim; font.family: root.fontFamily; font.pixelSize: Style.font.caption }
            }
          }

          // Controls.
          // AdGuard Home web UI (opens in the default browser; the helper owns the URL).
          Row {
            width: parent.width
            spacing: Style.space(8)
            Button {
              id: uiButton
              anchors.verticalCenter: parent.verticalCenter
              text: root.tr("openUi", "Open AdGuard UI")
              iconText: Model.GLYPHS.openUi
              tooltipText: root.tr("openUiTip", "Open the AdGuard Home web interface (w). Login: ~/.config/sushi/dns-filter.env")
              enabled: !!root.st.service_active
              bordered: true
              fontSize: Style.font.bodySmall
              foreground: root.foreground
              fontFamily: root.fontFamily
              horizontalPadding: Style.spacing.controlPaddingX
              verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
              onClicked: shield.openUi()
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - uiButton.width - parent.spacing
              text: root.tr("openUiLogin", "Login: ~/.config/sushi/dns-filter.env") + " · w"
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              wrapMode: Text.WordWrap
            }
          }

          PanelSeparator { foreground: root.foreground }

          Row {
            id: pauseRow
            width: parent.width
            spacing: Style.space(6)
            readonly property real cell: (width - spacing * 2) / 3
            Button {
              width: pauseRow.cell
              text: root.paused || !root.st.protection_enabled ? root.tr("resume", "Resume") : root.tr("pause5", "Pause 5 min")
              iconText: root.paused || !root.st.protection_enabled ? Model.GLYPHS.play : Model.GLYPHS.pause
              tooltipText: root.tr("pauseTip", "Pause filtering for 5 minutes (p)")
              bordered: true
              fontSize: Style.font.bodySmall
              foreground: root.foreground
              fontFamily: root.fontFamily
              horizontalPadding: Style.spacing.controlPaddingX
              verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
              onClicked: root.paused || !root.st.protection_enabled ? shield.setProtection(true) : shield.pauseFor(300)
            }
            Button {
              width: pauseRow.cell
              text: root.tr("pause1h", "Pause 1 h")
              iconText: Model.GLYPHS.pause
              tooltipText: root.tr("pause1hTip", "Pause filtering for one hour (shift+p)")
              bordered: true
              fontSize: Style.font.bodySmall
              foreground: root.foreground
              fontFamily: root.fontFamily
              horizontalPadding: Style.spacing.controlPaddingX
              verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
              onClicked: shield.pauseFor(3600)
            }
            Button {
              width: pauseRow.cell
              text: root.st.protection_enabled ? root.tr("turnOffShort", "Turn off") : root.tr("turnOnShort", "Turn on")
              tooltipText: root.tr("toggleTip", "Switch protection until you turn it back on (o)")
              bordered: true
              fontSize: Style.font.bodySmall
              foreground: root.foreground
              fontFamily: root.fontFamily
              horizontalPadding: Style.spacing.controlPaddingX
              verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
              onClicked: shield.setProtection(!root.st.protection_enabled)
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(6)
            PanelSectionHeader {
              text: root.tr("profile", "Profile")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }
            Row {
              id: profileRow
              width: parent.width
              spacing: Style.space(6)
              readonly property real cell: (width - spacing) / 2
              Repeater {
                model: [
                  { id: "balanced", label: root.tr("balanced", "Balanced"), tip: root.tr("balancedTip", "Pro + threat feeds, fewest surprises (b)") },
                  { id: "strict", label: root.tr("strict", "Strict"), tip: root.tr("strictTip", "Pro++, full threat feeds, more blocking and breakage (s)") }
                ]
                Button {
                  required property var modelData
                  width: profileRow.cell
                  text: modelData.label
                  tooltipText: modelData.tip
                  bordered: true
                  active: root.st.profile === modelData.id
                  fontSize: Style.font.bodySmall
                  foreground: root.foreground
                  fontFamily: root.fontFamily
                  horizontalPadding: Style.spacing.controlPaddingX
                  verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
                  onClicked: {
                    if (modelData.id === "strict" && root.st.profile !== "strict") root.confirmStrict = true
                    else if (modelData.id !== root.st.profile) shield.setProfile(modelData.id)
                  }
                }
              }
            }
          }

          // Top blocked domains.
          PanelSeparator { foreground: root.foreground }
          Column {
            width: parent.width
            spacing: Style.space(4)
            PanelSectionHeader {
              text: root.tr("topBlocked", "Top blocked domains")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }
            Text {
              visible: root.st.top_blocked.length === 0
              text: root.tr("nothingYet", "Nothing yet")
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }
            Repeater {
              model: root.st.top_blocked
              Item {
                required property var modelData
                required property int index
                width: column.width
                height: Style.space(20)
                Rectangle {
                  anchors.verticalCenter: parent.verticalCenter
                  height: parent.height - 2
                  width: parent.width * (root.st.top_blocked.length > 0 && root.st.top_blocked[0].count > 0 ? modelData.count / root.st.top_blocked[0].count : 0)
                  radius: Style.cornerRadius > 0 ? 2 : 0
                  color: Util.alpha(root.stateColor, 0.16)
                }
                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(4)
                  anchors.right: countText.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData.domain
                  textFormat: Text.PlainText
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideMiddle
                }
                Text {
                  id: countText
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(4)
                  anchors.verticalCenter: parent.verticalCenter
                  text: Model.formatNumber(modelData.count)
                  textFormat: Text.PlainText
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }
              }
            }
          }

          // Top categories (the lists that blocked recent queries).
          Column {
            width: parent.width
            spacing: Style.space(4)
            visible: root.st.top_lists.length > 0
            PanelSectionHeader {
              text: root.tr("topLists", "Blocked by list (recent)")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }
            Repeater {
              model: root.st.top_lists
              Item {
                required property var modelData
                width: column.width
                height: Style.space(18)
                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(4)
                  anchors.right: listCount.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData.name
                  textFormat: Text.PlainText
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideRight
                }
                Text {
                  id: listCount
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(4)
                  anchors.verticalCenter: parent.verticalCenter
                  text: Model.formatNumber(modelData.count)
                  textFormat: Text.PlainText
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }
              }
            }
          }

          // Recent blocks with Allow.
          PanelSeparator { foreground: root.foreground }
          Column {
            width: parent.width
            spacing: Style.space(4)
            PanelSectionHeader {
              text: root.tr("recentBlocks", "Recent blocks")
              foreground: root.foreground
              fontFamily: root.fontFamily
            }
            Text {
              visible: root.st.recent_blocks.length === 0
              text: root.tr("nothingYet", "Nothing yet")
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }
            Repeater {
              model: root.st.recent_blocks
              Item {
                id: blockRow
                required property var modelData
                width: column.width
                height: Style.space(34)
                Column {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(4)
                  anchors.right: allowButton.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  Text {
                    width: parent.width
                    text: blockRow.modelData.domain
                    textFormat: Text.PlainText
                    color: root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    elide: Text.ElideMiddle
                  }
                  Text {
                    width: parent.width
                    text: blockRow.modelData.list + " · " + Model.ageText(blockRow.modelData.time)
                    textFormat: Text.PlainText
                    color: root.dim
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                    elide: Text.ElideRight
                  }
                }
                Button {
                  id: allowButton
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.tr("allow", "Allow")
                  tooltipText: root.tr("allowTip", "Add an allow rule for this domain")
                  bordered: true
                  fontSize: Style.font.caption
                  foreground: root.foreground
                  fontFamily: root.fontFamily
                  horizontalPadding: Style.spacing.controlPaddingX
                  verticalPadding: Style.spacing.controlPaddingY
                  onClicked: shield.allowDomain(blockRow.modelData.domain)
                }
              }
            }
          }

          // Lists.
          PanelSeparator { foreground: root.foreground }
          Column {
            width: parent.width
            spacing: Style.space(4)
            Item {
              width: parent.width
              height: updateButton.implicitHeight
              PanelSectionHeader {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.tr("lists", "Filter lists")
                foreground: root.foreground
                fontFamily: root.fontFamily
              }
              Button {
                id: updateButton
                anchors.right: parent.right
                text: root.tr("updateNow", "Update now")
                iconText: Model.GLYPHS.refresh
                iconSpinning: shield.busy && shield.actionStatus.indexOf("Updating") === 0
                tooltipText: root.tr("updateTip", "Download the lists again (u)")
                bordered: true
                fontSize: Style.font.caption
                foreground: root.foreground
                fontFamily: root.fontFamily
                horizontalPadding: Style.spacing.controlPaddingX
                verticalPadding: Style.spacing.controlPaddingY
                onClicked: shield.updateLists()
              }
            }
            Repeater {
              model: root.st.lists
              Item {
                required property var modelData
                width: column.width
                height: Style.space(18)
                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(4)
                  anchors.right: ruleText.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData.name
                  textFormat: Text.PlainText
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideRight
                }
                Text {
                  id: ruleText
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(4)
                  anchors.verticalCenter: parent.verticalCenter
                  text: Model.formatRules(modelData.rules) + " · " + Model.listAge(modelData.age_h)
                  textFormat: Text.PlainText
                  color: modelData.age_h !== null && modelData.age_h > 72 ? root.stateColor : root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.bodySmall
                }
              }
            }
            Text {
              visible: root.st.list_interval_h !== null && root.st.list_interval_h !== undefined
              width: parent.width
              text: root.tr("autoUpdate", "Updates automatically every %1 h").arg(root.st.list_interval_h)
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          // Upstream / resolver path.
          PanelSeparator { foreground: root.foreground }
          Text {
            width: parent.width
            text: Model.upstreamLine(root.st)
            textFormat: Text.PlainText
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }
        }
      }

      ConfirmDialog {
        id: strictConfirm
        anchors.fill: parent
        opened: root.confirmStrict
        z: 10
        message: root.tr("strictConfirm", "Switch to the Strict profile? It blocks far more, loads about 1.3M rules and may break sites.")
        confirmText: root.tr("strictConfirmYes", "Switch to Strict")
        background: Commons.Color.popups.background
        foreground: root.foreground
        fontFamily: root.fontFamily
        onCanceled: root.confirmStrict = false
        onConfirmed: { root.confirmStrict = false; shield.setProfile("strict") }
      }
    }
  }
}
