import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Steam: one of four views, picked with the "view" option (add the widget once
// per view in jake.sidebar):
//   friends   friends online, in a game first, and what they're playing
//   wishlist  wishlist games on sale now, biggest discount first
//   recent    games played in the last 2 weeks; click one to launch it
//   playtime  today's and the last 7 days' play time on this machine
// The Web API key and SteamID64 are shared by every Steam section. Data comes
// from steam.sh and is fetched only while the section is on screen; the last
// result stays shown in between. In the stock bar it opens from the icon.
Panel {
  id: root
  moduleName: "jake.steam"
  ipcTarget: "jake.steam"
  // jake.sidebar: show this panel's content without the popup's padding
  readonly property bool tightInSidebar: true
  // jake.sidebar sets these: whether the section is on screen, and whether it
  // draws the title (then sidebarTitle and sidebarNote go there)
  property var sidebarShown: undefined
  property bool sidebarTitled: false
  readonly property bool embedded: sidebarShown !== undefined
  readonly property bool live: embedded ? sidebarShown === true : opened

  // ---- settings ----
  readonly property string view: {
    var v = String(root.setting("view", "friends"))
    return ["friends", "wishlist", "recent", "playtime"].indexOf(v) !== -1 ? v : "friends"
  }
  readonly property int maxRows: Math.max(1, Math.min(20, Number(root.setting("maxRows", 6)) || 6))
  readonly property string apiKey: String(root.setting("apiKey", "")).trim()
  readonly property string steamId: String(root.setting("steamId", "")).trim()

  readonly property string sidebarTitle: ({ friends: "Friends", wishlist: "On sale", recent: "Recent", playtime: "Playtime" })[root.view]
  readonly property string sidebarNote: {
    if (root.view === "playtime") return root.play && root.play.game ? root.play.game : ""
    if (root.problem !== "" || !root.result) return ""
    if (root.offline) return "Offline · " + root.ago(root.result.at)
    if (root.view === "friends") return (root.result.online || []).length + " online"
    if (root.view === "wishlist") return (root.result.sale || []).length + " of " + (root.result.total || 0)
    return "2 weeks"
  }

  // ---- look: the sidebar's tokens ----
  readonly property color fg: Commons.Color.bar.text
  readonly property color dim: Qt.rgba(fg.r, fg.g, fg.b, 0.55)
  readonly property color faint: Qt.rgba(fg.r, fg.g, fg.b, 0.12)
  readonly property color tint: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
  readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.06)
  readonly property color urgent: Commons.Color.bar.active
  readonly property string fontFamily: Style.font.family

  // ---- data ----
  readonly property string script: Qt.resolvedUrl("steam.sh").toString().replace("file://", "")
  property var result: null        // the last good result for this view
  property string problem: ""      // a setting or privacy problem, in words
  property bool offline: false     // the last try couldn't reach Steam
  property real lastTry: 0         // ms
  property real now: Date.now()
  readonly property int every: ({ friends: 60, recent: 600, wishlist: 3600, playtime: 60 })[root.view] * 1000
  // after a failed try, sooner than a whole hour
  readonly property int retry: Math.min(root.every, 120000)

  function ago(at) {
    var m = Math.max(0, Math.round((root.now / 1000 - Number(at || 0)) / 60))
    return m < 1 ? "just now" : m < 60 ? m + " min ago" : m < 1440 ? Math.round(m / 60) + " h ago" : Math.round(m / 1440) + " d ago"
  }
  function hhmm(secs) {
    var m = Math.floor(Number(secs || 0) / 60)
    return Math.floor(m / 60) + ":" + ("0" + (m % 60)).slice(-2)
  }
  function launch(url) { Quickshell.execDetached(["steam", url]) }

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
  // start over: the view or the account changed
  function reset() {
    fetchProc.running = false
    root.result = null
    root.problem = ""
    root.offline = false
    root.lastTry = 0
    if (root.view !== "playtime") { cacheProc.running = false; cacheProc.running = true }
  }
  onViewChanged: settle.restart()
  onApiKeyChanged: settle.restart()
  onSteamIdChanged: settle.restart()
  // the key and ID are saved as they're typed: wait for a pause
  Timer { id: settle; interval: 800; onTriggered: root.reset() }
  Component.onCompleted: root.reset()

  readonly property var env: ({ STEAM_KEY: root.apiKey, STEAM_ID: root.steamId })
  // the last good result, shown straight away (and its age says when to fetch)
  Process {
    id: cacheProc
    command: ["bash", root.script, "cached", root.view]
    environment: root.env
    stdout: StdioCollector {
      onStreamFinished: {
        var j = root.parse(text)
        if (j.ok && !root.result) { root.result = j; root.lastTry = Number(j.at || 0) * 1000 }
      }
    }
  }
  Process {
    id: fetchProc
    command: ["bash", root.script, root.view]
    environment: root.env
    stdout: StdioCollector { onStreamFinished: root.take(root.parse(text)) }
  }
  // fetch while the section is on screen, when the last try is old enough
  Timer {
    id: poll
    interval: 5000
    repeat: true
    triggeredOnStart: true
    running: root.live && root.view !== "playtime" && !settle.running && !cacheProc.running
    onTriggered: {
      root.now = Date.now()
      var wait = root.offline || root.problem !== "" ? root.retry : root.every
      if (!fetchProc.running && root.now - root.lastTry >= wait) fetchProc.running = true
    }
  }

  // playtime is counted whether or not the section is on screen
  property var play: null
  Process {
    id: tickProc
    command: ["bash", root.script, "tick"]
    stdout: StdioCollector { onStreamFinished: { var j = root.parse(text); if (j.ok) root.play = j } }
  }
  Timer {
    interval: 60000
    repeat: true
    triggeredOnStart: true
    running: root.view === "playtime"
    onTriggered: if (!tickProc.running) tickProc.running = true
  }

  // ---- pieces ----
  component Dim: Text {
    textFormat: Text.PlainText
    color: root.dim; font.family: root.fontFamily; font.pixelSize: 10
  }
  // a clickable row: one line (22) or two (34), with the 0.06 hover
  component SRow: Item {
    id: r
    property bool two: false
    signal clicked()
    default property alias content: inner.data
    Layout.fillWidth: true
    implicitHeight: two ? 34 : 22
    Rectangle {
      x: -6; width: parent.width + 12; height: parent.height
      radius: 6
      color: rMouse.containsMouse ? root.hover : "transparent"
    }
    RowLayout { id: inner; anchors.fill: parent; spacing: 8 }
    MouseArea { id: rMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.clicked() }
  }
  // a figure with a dim unit after it
  component Fig: Row {
    property string value: ""
    property string unit: ""
    property int size: 11
    property bool bold: false
    property bool faded: false
    spacing: 4
    Text { id: figV; textFormat: Text.PlainText; text: parent.value; color: parent.faded ? root.dim : root.fg; font.family: root.fontFamily; font.pixelSize: parent.size; font.bold: parent.bold }
    Text { anchors.baseline: figV.baseline; visible: parent.unit !== ""; textFormat: Text.PlainText; text: parent.unit; color: root.dim; font.family: root.fontFamily; font.pixelSize: 10 }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰓓"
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
            textFormat: Text.PlainText
            text: root.sidebarTitle.toUpperCase()
            color: root.dim; font.family: root.fontFamily; font.pixelSize: 9; font.letterSpacing: 1
          }
          Item { Layout.fillWidth: true }
          Dim { Layout.maximumWidth: body.width * 0.7; elide: Text.ElideRight; text: root.sidebarNote }
        }

        // one dim line: what to fix, or why there's nothing to show
        Dim {
          readonly property string msg: {
            if (root.view === "playtime") return ""
            if (root.problem !== "") return root.problem
            if (!root.result) return root.offline ? "Can't reach Steam" : "Checking Steam…"
            if (root.view === "friends" && (root.result.online || []).length === 0) return "No friends online"
            if (root.view === "wishlist" && (root.result.sale || []).length === 0) return "Nothing on sale"
            if (root.view === "recent" && (root.result.games || []).length === 0) return "Nothing played in the last 2 weeks"
            return ""
          }
          visible: msg !== ""
          Layout.fillWidth: true
          Layout.topMargin: 3
          Layout.bottomMargin: 3
          wrapMode: Text.WordWrap
          text: msg
        }

        // ---- friends: in a game (two lines), then online / away ----
        Repeater {
          model: root.view === "friends" && root.problem === "" && root.result ? (root.result.online || []).slice(0, root.maxRows) : []
          SRow {
            id: fr
            required property var modelData
            readonly property bool inGame: modelData.status === "ingame"
            readonly property bool away: modelData.status === "away" || modelData.status === "snooze"
            two: inGame
            onClicked: root.launch("steam://url/SteamIDPage/" + modelData.id)
            // filled: in a game; dim: online; ring: away
            Rectangle {
              Layout.alignment: Qt.AlignVCenter
              implicitWidth: 5; implicitHeight: 5; radius: 2.5
              color: fr.inGame ? root.fg : fr.away ? "transparent" : root.dim
              border.width: fr.away ? 1 : 0
              border.color: root.dim
            }
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 1
              Text { Layout.fillWidth: true; elide: Text.ElideRight; textFormat: Text.PlainText; text: fr.modelData.name; color: root.fg; font.family: root.fontFamily; font.pixelSize: 11 }
              Dim { visible: fr.inGame; Layout.fillWidth: true; elide: Text.ElideRight; text: fr.modelData.game }
            }
            Dim { visible: !fr.inGame; text: fr.modelData.status }
          }
        }
        Dim {
          readonly property int more: root.view === "friends" && root.problem === "" && root.result ? (root.result.online || []).length - root.maxRows : 0
          visible: more > 0
          Layout.topMargin: 3
          text: "+" + more + " more"
        }

        // ---- wishlist: name, then the discount (the one accent) and the price ----
        Repeater {
          model: root.view === "wishlist" && root.problem === "" && root.result ? (root.result.sale || []).slice(0, root.maxRows) : []
          SRow {
            id: wr
            required property var modelData
            onClicked: root.launch("steam://store/" + modelData.appid)
            Text { Layout.fillWidth: true; elide: Text.ElideRight; textFormat: Text.PlainText; text: wr.modelData.name; color: root.fg; font.family: root.fontFamily; font.pixelSize: 11 }
            Text { textFormat: Text.PlainText; text: "−" + wr.modelData.pct + "%"; color: root.urgent; font.family: root.fontFamily; font.pixelSize: 11 }
            Text { textFormat: Text.PlainText; text: wr.modelData.price; color: root.fg; font.family: root.fontFamily; font.pixelSize: 11 }
          }
        }
        Dim {
          readonly property int more: root.view === "wishlist" && root.problem === "" && root.result ? (root.result.sale || []).length - root.maxRows : 0
          visible: more > 0
          Layout.topMargin: 3
          text: "+" + more + " more"
        }

        // ---- recent: name and hours in the last 2 weeks; click to play ----
        Repeater {
          model: root.view === "recent" && root.problem === "" && root.result ? (root.result.games || []).slice(0, root.maxRows) : []
          SRow {
            id: rr
            required property var modelData
            onClicked: root.launch("steam://rungameid/" + modelData.appid)
            Text { Layout.fillWidth: true; elide: Text.ElideRight; textFormat: Text.PlainText; text: rr.modelData.name; color: root.fg; font.family: root.fontFamily; font.pixelSize: 11 }
            Fig { value: (Number(rr.modelData.mins || 0) / 60).toFixed(1); unit: "h" }
          }
        }

        // ---- playtime: today as the figure, the week's total, a bar per day ----
        ColumnLayout {
          id: ptime
          visible: root.view === "playtime"
          Layout.fillWidth: true
          spacing: 0
          readonly property bool none: !root.play || !root.play.week
          RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Fig { value: root.hhmm(root.play ? root.play.today : 0); unit: "today"; size: 22; bold: true; faded: ptime.none }
            Item { Layout.fillWidth: true }
            Fig { value: root.hhmm(root.play ? root.play.week : 0); unit: "7 days"; faded: ptime.none }
          }
          Dim {
            visible: ptime.none
            Layout.fillWidth: true
            Layout.topMargin: 4
            wrapMode: Text.WordWrap
            text: "Counts while a Steam game is running"
          }
          RowLayout {
            id: bars
            visible: !ptime.none
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.preferredHeight: 44
            spacing: 6
            readonly property real peak: root.play ? Math.max(1, Math.max.apply(null, root.play.days.map(function(d) { return d.secs }))) : 1
            Repeater {
              model: root.play ? root.play.days : []
              ColumnLayout {
                id: day
                required property var modelData
                required property int index
                readonly property bool isToday: index === 6
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                spacing: 3
                Item { Layout.fillHeight: true }
                Rectangle {
                  Layout.fillWidth: true
                  // the bar area is what's left above the day letter
                  implicitHeight: Math.round((44 - 3 - dayLbl.implicitHeight) * day.modelData.secs / bars.peak)
                  radius: 2
                  color: day.isToday ? root.fg : root.tint
                }
                Text {
                  id: dayLbl
                  Layout.alignment: Qt.AlignHCenter
                  textFormat: Text.PlainText
                  text: String(day.modelData.day).charAt(0)
                  color: day.isToday ? root.fg : root.dim
                  font.family: root.fontFamily; font.pixelSize: 8
                }
              }
            }
          }
        }
      }
    }
  }
}
