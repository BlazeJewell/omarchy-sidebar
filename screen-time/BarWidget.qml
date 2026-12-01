import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Screen time: a ring of 24 segments that fills as today's screen time nears
// the daily goal, today's total in the middle and the system's uptime under it.
// Past the goal the ring stays full in the accent colour. Hover or click the
// ring for the goal and the percentage reached. Screen time is counted by
// screen-time.sh once a minute whether or not the section is on screen (only
// while unlocked with a screen on). In the sidebar this panel is a section; in
// the stock bar it opens from the icon.
Panel {
  id: root
  moduleName: "jake.screen-time"
  ipcTarget: "jake.screen-time"
  // jake.sidebar: show this panel's content without the popup's padding
  readonly property bool tightInSidebar: true
  // jake.sidebar sets this when it shows the panel as a section
  property var sidebarShown: undefined
  readonly property bool embedded: sidebarShown !== undefined
  readonly property string sidebarTitle: "Screen time"

  // ---- settings ----
  readonly property int goal: Math.max(1, Math.min(16, Math.round(Number(root.setting("goal", 4)) || 4)))
  readonly property bool showUptime: root.setting("showUptime", true) !== false
  readonly property int ringSize: Math.max(60, Math.min(200, Math.round(Number(root.setting("size", 100)) || 100)))

  // ---- look: the sidebar's tokens ----
  readonly property color fg: Commons.Color.bar.text
  readonly property color dim: Qt.rgba(fg.r, fg.g, fg.b, 0.55)
  readonly property color faint: Qt.rgba(fg.r, fg.g, fg.b, 0.12)
  readonly property color tint: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
  readonly property color urgent: Commons.Color.bar.active
  readonly property color bg: Commons.Color.bar.background
  readonly property string fontFamily: Style.font.family

  // ---- data ----
  readonly property string script: Qt.resolvedUrl("screen-time.sh").toString().replace("file://", "")
  property real today: 0     // seconds of screen time today
  property real uptime: 0    // seconds since boot
  readonly property real fill: root.today / (root.goal * 3600)
  readonly property bool over: root.fill >= 1
  readonly property int percent: Math.round(root.fill * 100)

  // "2h 10m", or "42m" under an hour, as [value, unit] pairs
  function parts(secs) {
    var m = Math.floor(Math.max(0, Number(secs || 0)) / 60)
    var h = Math.floor(m / 60)
    return h > 0 ? [[h, "h"], [m % 60, "m"]] : [[m, "m"]]
  }
  function dur(secs) { return root.parts(secs).map(function(p) { return p[0] + p[1] }).join(" ") }
  // "3d 4h", or "5h 18m" under a day
  function upText(secs) {
    var m = Math.floor(Math.max(0, Number(secs || 0)) / 60)
    var d = Math.floor(m / 1440)
    return d > 0 ? d + "d " + Math.floor((m % 1440) / 60) + "h" : Math.floor(m / 60) + "h " + (m % 60) + "m"
  }

  function take(text) {
    var j
    try { j = JSON.parse(String(text).trim().split("\n").pop()) } catch (e) { return }
    if (!j || !j.ok) return
    root.today = Number(j.today || 0)
    root.uptime = Number(j.uptime || 0)
  }

  // counted once a minute whether or not the section is on screen; each tick
  // also brings the uptime and a new day's 0
  Process {
    id: tickProc
    command: ["bash", root.script, "tick"]
    stdout: StdioCollector { onStreamFinished: root.take(text) }
  }
  Timer {
    interval: 60000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: if (!tickProc.running) tickProc.running = true
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰔛"
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(240))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(400))

    content: PanelKeyCatcher {
      anchors.fill: parent
      implicitHeight: body.implicitHeight
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      ColumnLayout {
        id: body
        width: parent.width
        spacing: 0

        // the caption, in the stock bar's popup (the sidebar draws its own title)
        Text {
          visible: !root.embedded
          Layout.bottomMargin: 4
          textFormat: Text.PlainText
          text: root.sidebarTitle.toUpperCase()
          color: root.dim; font.family: root.fontFamily; font.pixelSize: 9; font.letterSpacing: 1
        }

        // ---- the ring ----
        Item {
          id: ring
          Layout.alignment: Qt.AlignHCenter
          Layout.topMargin: 4
          implicitWidth: root.ringSize
          implicitHeight: root.ringSize
          property bool pinned: false
          readonly property bool tipShown: pinned || ringMouse.containsMouse

          Canvas {
            id: segs
            anchors.fill: parent
            readonly property int count: 24
            readonly property int lit: root.over ? count : Math.floor(Math.max(0, root.fill) * count + 0.0001)
            onLitChanged: requestPaint()
            onWidthChanged: requestPaint()
            Connections {
              target: root
              function onFgChanged() { segs.requestPaint() }
              function onUrgentChanged() { segs.requestPaint() }
              function onOverChanged() { segs.requestPaint() }
            }
            onPaint: {
              var c = getContext("2d")
              c.reset()
              var s = width
              var w = s * 0.08
              var r = s / 2 - w / 2 - s * 0.02
              var slot = 2 * Math.PI / count
              var gap = slot * 0.19
              c.lineWidth = w
              c.lineCap = "butt"
              for (var i = 0; i < count; i++) {
                var a0 = -Math.PI / 2 + i * slot + gap / 2
                c.beginPath()
                c.arc(s / 2, s / 2, r, a0, a0 + slot - gap, false)
                c.strokeStyle = root.over ? root.urgent : i < lit ? root.fg : root.tint
                c.stroke()
              }
            }
          }

          // today's total: a bold figure with dim units, and "today" under it on a big ring
          Column {
            anchors.centerIn: parent
            spacing: 1
            readonly property real figSize: root.ringSize <= 100 ? 10 + (root.ringSize - 60) * 0.1 : 14 + (root.ringSize - 100) * 0.08
            Row {
              id: fig
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: Math.round(parent.figSize * 0.3)
              Repeater {
                model: root.parts(root.today)
                Row {
                  required property var modelData
                  Text {
                    id: figV
                    textFormat: Text.PlainText
                    text: String(modelData[0])
                    color: root.today < 60 ? root.dim : root.fg
                    font.family: root.fontFamily; font.pixelSize: Math.round(fig.parent.figSize); font.bold: true
                  }
                  Text {
                    anchors.baseline: figV.baseline
                    leftPadding: 1
                    textFormat: Text.PlainText
                    text: modelData[1]
                    color: root.dim
                    font.family: root.fontFamily; font.pixelSize: Math.round(fig.parent.figSize * 0.72)
                  }
                }
              }
            }
            Text {
              visible: root.ringSize >= 140
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.PlainText
              text: "today"
              color: root.dim; font.family: root.fontFamily; font.pixelSize: 9
            }
          }

          MouseArea {
            id: ringMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ring.pinned = !ring.pinned
          }

          // the goal and the percentage: over the uptime line, or over the ring's
          // bottom edge when there's no uptime line (so the section keeps its height)
          Rectangle {
            visible: ring.tipShown
            z: 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.showUptime ? parent.height + 8 + (upLine.implicitHeight - height) / 2 : parent.height - height
            width: tipText.implicitWidth + 16
            height: tipText.implicitHeight + 10
            radius: 6
            color: root.bg
            border.width: 1
            border.color: root.faint
            Text {
              id: tipText
              anchors.centerIn: parent
              textFormat: Text.StyledText
              text: root.dur(root.today) + " <font color='" + root.dim + "'>of</font> " + root.goal + "h <font color='" + root.dim + "'>·</font> " + root.percent + "%"
              color: root.fg; font.family: root.fontFamily; font.pixelSize: 10
            }
          }
        }

        // ---- uptime ----
        Row {
          id: upLine
          visible: root.showUptime
          opacity: ring.tipShown ? 0 : 1
          Layout.alignment: Qt.AlignHCenter
          Layout.topMargin: 8
          spacing: 4
          Text { textFormat: Text.PlainText; text: "up"; color: root.dim; font.family: root.fontFamily; font.pixelSize: 10 }
          Text { textFormat: Text.PlainText; text: root.upText(root.uptime); color: root.fg; font.family: root.fontFamily; font.pixelSize: 10 }
        }
      }
    }
  }
}
