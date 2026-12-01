import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Discord: who's in one server's voice channels, from the server's public
// widget data (no login or token). Add it once per server in jake.sidebar; each
// section has its own server ID. Each voice channel with someone in it is one
// block: the channel's name (dim), then its members on one wrapping line joined
// by "·", with a dim mic or headphones mark after anyone muted or deafened.
// Clicking a block opens the channel in Discord. Data comes from discord.sh and
// is fetched only while the section is on screen; the last result stays shown
// in between. In the stock bar it opens from the icon.
Panel {
  id: root
  moduleName: "jake.discord"
  ipcTarget: "jake.discord"
  // jake.sidebar: show this panel's content without the popup's padding
  readonly property bool tightInSidebar: true
  // jake.sidebar sets these: whether the section is on screen, and whether it
  // draws the title (then sidebarTitle and sidebarNote go there)
  property var sidebarShown: undefined
  property bool sidebarTitled: false
  readonly property bool embedded: sidebarShown !== undefined
  readonly property bool live: embedded ? sidebarShown === true : opened

  // ---- settings ----
  readonly property string serverId: String(root.setting("serverId", "")).trim()
  readonly property int maxRows: Math.max(1, Math.min(20, Number(root.setting("maxRows", 6)) || 6))

  readonly property string sidebarTitle: root.problem === "" && root.result ? String(root.result.name || "Discord") : "Discord"
  readonly property string sidebarNote: {
    if (root.problem !== "" || !root.result) return ""
    if (root.offline) return "Offline · " + root.ago(root.result.at)
    return (root.result.inVoice || 0) + " in voice"
  }

  // ---- look: the sidebar's tokens ----
  readonly property color fg: Commons.Color.bar.text
  readonly property color dim: Qt.rgba(fg.r, fg.g, fg.b, 0.55)
  readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.06)
  readonly property string fontFamily: Style.font.family
  // Nerd Font marks: mic off, headphones off
  readonly property var marks: ({ muted: String.fromCodePoint(0xF036D), deafened: String.fromCodePoint(0xF07CE) })

  // ---- data ----
  readonly property string script: Qt.resolvedUrl("discord.sh").toString().replace("file://", "")
  property var result: null        // the last good result for this server
  property string problem: ""      // a setting or server problem, in words
  property bool offline: false     // the last try couldn't reach Discord
  property real lastTry: 0         // ms
  property real now: Date.now()
  readonly property int every: 30000

  function ago(at) {
    var m = Math.max(0, Math.round((root.now / 1000 - Number(at || 0)) / 60))
    return m < 1 ? "just now" : m < 60 ? m + " min ago" : m < 1440 ? Math.round(m / 60) + " h ago" : Math.round(m / 1440) + " d ago"
  }
  function openChannel(channelId) {
    Quickshell.execDetached(["xdg-open", "discord://-/channels/" + root.serverId + "/" + channelId])
  }

  function parse(text) {
    var j
    try { j = JSON.parse(String(text).trim().split("\n").pop()) } catch (e) { j = { ok: false, offline: true } }
    return j
  }
  function take(j) {
    root.lastTry = Date.now()
    if (j.ok) { root.result = j; root.problem = ""; root.offline = false }
    else if (j.error) { root.problem = String(j.error); root.offline = false }
    else root.offline = true
  }
  // start over: the server changed
  function reset() {
    fetchProc.running = false
    root.result = null
    root.problem = ""
    root.offline = false
    root.lastTry = 0
    cacheProc.running = false
    cacheProc.running = true
  }
  onServerIdChanged: settle.restart()
  // the ID is saved as it's typed: wait for a pause
  Timer { id: settle; interval: 800; onTriggered: root.reset() }
  Component.onCompleted: root.reset()

  // the last good result, shown straight away (and its age says when to fetch)
  Process {
    id: cacheProc
    command: ["bash", root.script, "cached", root.serverId]
    stdout: StdioCollector {
      onStreamFinished: {
        var j = root.parse(text)
        if (j.ok && !root.result) { root.result = j; root.lastTry = Number(j.at || 0) * 1000 }
      }
    }
  }
  Process {
    id: fetchProc
    command: ["bash", root.script, "fetch", root.serverId]
    stdout: StdioCollector { onStreamFinished: root.take(root.parse(text)) }
  }
  // fetch while the section is on screen, every 30 s
  Timer {
    interval: 5000
    repeat: true
    triggeredOnStart: true
    running: root.live && !settle.running && !cacheProc.running
    onTriggered: {
      root.now = Date.now()
      if (!fetchProc.running && root.now - root.lastTry >= root.every) fetchProc.running = true
    }
  }

  // ---- rows: each channel and each person is one row, up to maxRows ----
  // A channel is shown with at least one of its people or not at all; the
  // people that don't fit (and the channels after) count towards "+N more".
  readonly property var shown: {
    var chans = root.problem === "" && root.result ? (root.result.channels || []) : []
    var left = root.maxRows, blocks = [], more = 0
    for (var i = 0; i < chans.length; i++) {
      var ms = chans[i].members || []
      var fit = left >= 2 ? Math.min(ms.length, left - 1) : 0
      if (fit > 0) {
        blocks.push({ id: chans[i].id, name: chans[i].name, members: ms.slice(0, fit) })
        left -= fit + 1
      }
      more += (fit > 0 ? 0 : 1) + ms.length - fit
    }
    return { blocks: blocks, more: more }
  }

  function esc(s) {
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/ /g, "&nbsp;")
  }
  // the people line: names bright, separators and marks dim; a name and its
  // mark stay together when the line wraps
  function people(members) {
    var d = String(root.dim)
    return members.map(function(m) {
      var mk = root.marks[m.mark]
      return root.esc(m.name) + (mk ? "&nbsp;<font color=\"" + d + "\">" + mk + "</font>" : "")
    }).join(" <font color=\"" + d + "\">·</font> ")
  }

  // ---- pieces ----
  component Dim: Text {
    textFormat: Text.PlainText
    color: root.dim; font.family: root.fontFamily; font.pixelSize: 10
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰙯"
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
        spacing: 0

        // the caption and note, unless the sidebar draws them in its title
        RowLayout {
          visible: !root.sidebarTitled && (!root.embedded || root.sidebarNote !== "")
          Layout.fillWidth: true
          Layout.bottomMargin: 4
          spacing: 8
          Text {
            visible: !root.embedded
            Layout.fillWidth: true
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.sidebarTitle.toUpperCase()
            color: root.dim; font.family: root.fontFamily; font.pixelSize: 9; font.letterSpacing: 1
          }
          Item { visible: root.embedded; Layout.fillWidth: true }
          Dim { text: root.sidebarNote }
        }

        // one dim line: what to fix, or why there's nothing to show
        Dim {
          readonly property string msg: {
            if (root.problem !== "") return root.problem
            if (!root.result) return root.offline ? "Can't reach Discord" : "Checking Discord…"
            if ((root.result.channels || []).length === 0) return "Nobody in voice"
            return ""
          }
          visible: msg !== ""
          Layout.fillWidth: true
          Layout.topMargin: 3
          Layout.bottomMargin: 3
          wrapMode: Text.WordWrap
          text: msg
        }

        // ---- a block per channel: its name, then who's in it ----
        Repeater {
          model: root.shown.blocks
          Item {
            id: blk
            required property var modelData
            required property int index
            Layout.fillWidth: true
            Layout.topMargin: index > 0 ? 2 : 0
            implicitHeight: col.implicitHeight + 7
            Rectangle {
              x: -6; width: parent.width + 12; height: parent.height
              radius: 6
              color: bMouse.containsMouse ? root.hover : "transparent"
            }
            ColumnLayout {
              id: col
              y: 3
              width: parent.width
              spacing: 0
              RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Dim { Layout.fillWidth: true; elide: Text.ElideRight; text: blk.modelData.name }
                // leaves the panel for Discord (LinkRow)
                Dim { visible: bMouse.containsMouse; text: "›" }
              }
              Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                lineHeightMode: Text.FixedHeight
                lineHeight: 16
                text: root.people(blk.modelData.members)
                color: root.fg; font.family: root.fontFamily; font.pixelSize: 11
              }
            }
            MouseArea {
              id: bMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.openChannel(blk.modelData.id)
            }
          }
        }
        Dim {
          visible: root.shown.more > 0
          Layout.topMargin: 3
          text: "+" + root.shown.more + " more"
        }
      }
    }
  }
}
