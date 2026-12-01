import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Example: the starter for a jake.sidebar widget. It shows memory in use as a
// caption, a figure with its unit and a bar, and a switch. Copy this folder,
// rename the id (here, in manifest.json and in moduleName / ipcTarget below),
// then check it against docs/DESIGN.md §7.
//
// The rules it already follows:
//   - colours come from the token block below and nowhere else
//   - the pieces (Caption, FigureRow, SwitchRow) look like the sidebar's own
//   - it reads only while its section is on screen (sidebarShown)
//   - settings you want kept go in manifest.json's "schema"; the sidebar's
//     editor draws them with its own SwitchRow / Segmented / StepRow / field
Panel {
  id: root
  moduleName: "jake.example"
  ipcTarget: "jake.example"
  // jake.sidebar: show this panel's content without the popup's padding
  readonly property bool tightInSidebar: true
  // jake.sidebar sets these: whether the section is on screen, and whether it
  // draws the title itself (then sidebarTitle and sidebarNote go there)
  property var sidebarShown: undefined
  property bool sidebarTitled: false
  readonly property bool embedded: sidebarShown !== undefined
  readonly property bool live: (embedded ? sidebarShown === true : opened) && !paused
  readonly property string sidebarTitle: "Memory"
  readonly property string sidebarNote: totalKb > 0 ? "of " + Math.round(totalKb / 1048576) + " G" : ""

  // ---- tokens: the only colours in this file. Never write a colour below. ----
  readonly property color fg: Commons.Color.bar.text
  readonly property color dim: Qt.rgba(fg.r, fg.g, fg.b, 0.55)
  readonly property color faint: Qt.rgba(fg.r, fg.g, fg.b, 0.12)
  readonly property color bg: Commons.Color.bar.background
  readonly property color urgent: Commons.Color.bar.active
  // a surface: 0.05 rest · 0.06 hover · 0.12 selected · 0.16 track, nothing else
  function tint(a) { return Qt.rgba(fg.r, fg.g, fg.b, a) }
  readonly property string fontFamily: Style.font.family

  // ---- settings (from manifest.json's schema) ----
  readonly property bool showBar: root.setting("showBar", true) !== false
  readonly property int every: Math.max(1, Math.min(10, Number(root.setting("every", 2)) || 2))

  // ---- data: read while live ----
  property bool paused: false
  property real totalKb: 0
  property real usedKb: 0
  readonly property real used: totalKb > 0 ? usedKb / totalKb : 0
  Process {
    id: memProc
    command: ["cat", "/proc/meminfo"]
    stdout: StdioCollector {
      onStreamFinished: {
        var total = Number((/MemTotal:\s+(\d+)/.exec(text) || [])[1] || 0)
        var avail = Number((/MemAvailable:\s+(\d+)/.exec(text) || [])[1] || 0)
        if (total > 0) { root.totalKb = total; root.usedKb = total - avail }
      }
    }
  }
  Timer {
    interval: root.every * 1000
    repeat: true
    triggeredOnStart: true
    running: root.live
    onTriggered: if (!memProc.running) memProc.running = true
  }

  // ---- pieces: the sidebar's look, built from the tokens ----
  // a group name: 9 px, uppercase, tracked, dim; a note on the right
  component Caption: RowLayout {
    id: cap
    property string text: ""
    property string note: ""
    Layout.fillWidth: true
    spacing: 8
    Text { textFormat: Text.PlainText; text: cap.text.toUpperCase(); color: root.dim; font.family: root.fontFamily; font.pixelSize: 9; font.letterSpacing: 1 }
    Item { Layout.fillWidth: true }
    Text { visible: cap.note !== ""; textFormat: Text.PlainText; text: cap.note; color: root.dim; font.family: root.fontFamily; font.pixelSize: 10; elide: Text.ElideRight }
  }
  // a figure (22, bold) with its unit in dim, and an optional 4 px bar
  component FigureRow: RowLayout {
    id: fig
    property string value: ""
    property string unit: ""
    property real bar: -1          // 0..1; below 0 hides the bar
    Layout.fillWidth: true
    spacing: 4
    Text { textFormat: Text.PlainText; text: fig.value; color: root.fg; font.family: root.fontFamily; font.pixelSize: 22; font.bold: true }
    Text { Layout.alignment: Qt.AlignBaseline; textFormat: Text.PlainText; text: fig.unit; color: root.dim; font.family: root.fontFamily; font.pixelSize: 10 }
    Item {
      visible: fig.bar >= 0
      Layout.fillWidth: true
      Layout.leftMargin: 8
      implicitHeight: 4
      Rectangle { anchors.fill: parent; radius: 2; color: root.tint(0.16) }
      Rectangle { width: parent.width * Math.max(0, Math.min(1, fig.bar)); height: parent.height; radius: 2; color: root.fg }
    }
  }
  // on/off: label, then a 30×16 pill (0.16 off, fg on), 12 px knob, 120 ms
  component SwitchRow: Item {
    id: sw
    property string label: ""
    property bool on: false
    signal toggled(bool value)
    Layout.fillWidth: true
    implicitHeight: 28
    opacity: enabled ? 1 : 0.35
    Rectangle { x: -6; width: parent.width + 12; height: parent.height; radius: 6; color: swMouse.containsMouse ? root.tint(0.06) : "transparent" }
    Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 38; elide: Text.ElideRight; textFormat: Text.PlainText; text: sw.label; color: root.fg; font.family: root.fontFamily; font.pixelSize: 11 }
    Rectangle {
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      width: 30; height: 16; radius: 8
      color: sw.on ? root.fg : root.tint(0.16)
      Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Rectangle {
        width: 12; height: 12; radius: 6
        anchors.verticalCenter: parent.verticalCenter
        x: sw.on ? parent.width - width - 2 : 2
        color: sw.on ? root.bg : (swMouse.containsMouse ? root.fg : root.dim)
        Behavior on x { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      }
    }
    MouseArea { id: swMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled(!sw.on) }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰍛"
    onPressed: function(b) { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(280))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(600))

    content: PanelKeyCatcher {
      anchors.fill: parent
      implicitHeight: body.implicitHeight
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      ColumnLayout {
        id: body
        width: parent.width
        spacing: 8
        // the sidebar draws this itself when the section's Title is on
        Caption { visible: !root.sidebarTitled; text: root.sidebarTitle; note: root.sidebarNote }
        FigureRow { value: String(Math.round(root.used * 100)); unit: "%"; bar: root.showBar ? root.used : -1 }
        Text {
          Layout.fillWidth: true; wrapMode: Text.WordWrap; textFormat: Text.PlainText
          text: root.paused ? "Paused" : "Updated every " + root.every + " s"
          color: root.dim; font.family: root.fontFamily; font.pixelSize: 10
        }
        SwitchRow { label: "Paused"; on: root.paused; onToggled: function(v) { root.paused = v } }
      }
    }
  }
}
