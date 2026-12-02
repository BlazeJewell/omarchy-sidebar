import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "PolkitModel.js" as PolkitModel

Item {
  id: root

  property string fontFamily: Style.font.menuFamily
  // Bound to the central [polkit] section in shell.toml via Commons.Color.qml.
  property color accent: Commons.Color.polkit.accent
  property color background: Commons.Color.polkit.background
  property color foreground: Commons.Color.polkit.text
  property color border: Commons.Color.polkit.border
  property color borderError: Commons.Color.polkit.borderError
  property var borderSpec: Border.surfaceSpec("polkit", errorFlash ? "border-error" : "border", errorFlash ? borderError : border, Math.max(1, Style.space(2)), "border-alpha")
  property color scrim: Commons.Color.polkit.scrim
  readonly property int cornerRadius: Style.cornerRadius
  property int contentMargin: Style.spacing.panelPadding
  property int fieldHeight: Math.max(Style.space(42), Style.spacing.controlHeight)

  property bool closing: false
  property bool submitted: false
  property string currentMessage: ""
  property string currentPrompt: ""
  property string currentSupplementary: ""
  property bool responseRequired: false
  property bool responseVisible: false
  property bool failed: false
  property bool errorFlash: false
  // jake.sidebar: the red from a wrong password stays until you type again
  // (errorFlash itself is only the short shake / read-only window).
  property bool errorShown: false
  // pam_fprintd appears in the polkit PAM stack (a sensor is enrolled).
  property bool fingerprintConfigured: false
  // Lid shut right now — the reader is physically unreachable, so we fall back
  // to the password even when a sensor is enrolled. Refreshed per request.
  property bool laptopClosed: false
  property int shakeOffset: 0

  readonly property bool dialogVisible: polkitAgent.isActive || closing
  // jake.sidebar: true while the card should be in view (it slides out on close).
  readonly property bool polkitVisible: polkitAgent.isActive && !closing
  // We show one method at a time. Fingerprint owns the dialog while PAM is
  // waiting on the reader (lid open, sensor enrolled); the moment PAM asks for
  // a password — including immediately when the lid is shut and the clamshell
  // gate skips pam_fprintd — we switch to the password field instead.
  readonly property bool fingerprintMode: fingerprintConfigured && !laptopClosed && dialogVisible && !responseRequired && !submitted && !errorFlash
  readonly property int cardHeight: panel.height > 0 ? Math.min(fieldHeight + contentMargin * 2, panel.height - Style.gapsOut * 2) : fieldHeight + contentMargin * 2
  // Password mode is a wide field; fingerprint mode collapses to a square that
  // just frames the centered sensor icon.
  readonly property int cardWidth: fingerprintMode ? cardHeight : Math.min(Style.space(312), Math.max(Style.space(260), panel.width - Style.gapsOut * 2))

  function authorizationLabel(message) {
    return message ? PolkitModel.authorizationLabel(message, I18n.t) : I18n.t("polkit.authenticationNeeded")
  }

  function loadPamConfig(raw) {
    fingerprintConfigured = PolkitModel.fingerprintConfiguredFromPamConfig(raw)
  }

  function refreshLidState() {
    if (!laptopClosedProc.running) laptopClosedProc.running = true
  }

  function resetSnapshot() {
    currentMessage = ""
    currentPrompt = ""
    currentSupplementary = ""
    responseRequired = false
    responseVisible = false
    failed = false
    errorFlash = false
    errorShown = false
    submitted = false
    passwordInput.text = ""
  }

  function syncFromFlow() {
    var flow = polkitAgent.flow
    if (!flow) return

    currentMessage = String(flow.message || "")
    currentPrompt = String(flow.inputPrompt || "")
    currentSupplementary = String(flow.supplementaryMessage || "")
    responseRequired = !!flow.isResponseRequired
    responseVisible = !!flow.responseVisible
    failed = !!flow.failed

    if (responseRequired) submitted = false
  }

  function beginFlow() {
    closeTimer.stop()
    closing = false
    submitted = false
    errorShown = false
    passwordInput.text = ""
    refreshLidState()
    syncFromFlow()
    Qt.callLater(refocus)
    playAttention()
  }

  function refocus() {
    if (!dialogVisible) return
    // In fingerprint mode there is no field to type into — park focus on the
    // key catcher so Escape still cancels; otherwise focus the password field.
    if (fingerprintMode) keyCatcher.forceActiveFocus()
    else passwordInput.forceActiveFocus()
  }

  function submitResponse() {
    var flow = polkitAgent.flow
    if (!flow || !flow.isResponseRequired) return
    submitted = true
    errorFlash = false
    errorShown = false
    flow.submit(passwordInput.text)
    passwordInput.text = ""
    keyCatcher.forceActiveFocus()
  }

  function cancelRequest() {
    var flow = polkitAgent.flow
    passwordInput.text = ""
    submitted = false
    closing = true
    closeTimer.restart()
    if (flow) flow.cancelAuthenticationRequest()
  }

  function triggerFailureFeedback() {
    submitted = false
    errorFlash = true
    errorShown = true
    passwordInput.text = ""
    errorTimer.restart()
    shakeAnimation.restart()
    Qt.callLater(refocus)
  }

  Timer {
    id: closeTimer
    interval: 300
    repeat: false
    onTriggered: {
      closing = false
      resetSnapshot()
    }
  }

  Timer {
    id: errorTimer
    interval: 1200
    repeat: false
    onTriggered: root.errorFlash = false
  }

  SequentialAnimation {
    id: shakeAnimation
    NumberAnimation { target: root; property: "shakeOffset"; to: -8; duration: Style.duration(35); easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "shakeOffset"; to: 8; duration: Style.duration(50); easing.type: Easing.InOutQuad }
    NumberAnimation { target: root; property: "shakeOffset"; to: 0; duration: Style.duration(55); easing.type: Easing.OutQuad }
  }

  // jake.sidebar: a short accent glow as the card arrives (3 × 0.9 s), then it
  // stays still. Skipped entirely when animations are off.
  property real glowStrength: 0
  function playAttention() {
    glowAnimation.stop()
    glowStrength = 0
    if (Style.duration(450) > 0) glowAnimation.start()
  }
  SequentialAnimation {
    id: glowAnimation
    loops: 3
    NumberAnimation { target: root; property: "glowStrength"; to: 1; duration: Style.duration(450); easing.type: Easing.InOutSine }
    NumberAnimation { target: root; property: "glowStrength"; to: 0; duration: Style.duration(450); easing.type: Easing.InOutSine }
  }
  FileView {
    path: "/etc/pam.d/polkit-1"
    watchChanges: true
    printErrors: false
    onLoaded: root.loadPamConfig(text())
    onLoadFailed: root.fingerprintConfigured = false
    onFileChanged: reload()
  }

  Process {
    id: laptopClosedProc
    command: ["bash", "-c", "omarchy-hw-laptop-closed && echo closed || echo open"]
    stdout: StdioCollector { id: laptopClosedOut; waitForEnd: true }
    onExited: root.laptopClosed = String(laptopClosedOut.text || "").trim() === "closed"
  }

  PolkitAgent {
    id: polkitAgent
    path: "/org/omarchy/PolkitAgent"

    onAuthenticationRequestStarted: root.beginFlow()
    onIsActiveChanged: {
      if (isActive) root.syncFromFlow()
      else if (!root.closing) root.resetSnapshot()
    }
    onIsRegisteredChanged: {
      if (isRegistered) console.log("omarchy polkit agent registered")
      else console.warn("omarchy polkit agent is not registered; another agent may be running")
    }
  }

  Connections {
    target: polkitAgent.flow

    function onIsResponseRequiredChanged() {
      root.syncFromFlow()
      if (!polkitAgent.flow || !polkitAgent.flow.isResponseRequired) passwordInput.text = ""
      Qt.callLater(root.refocus)
    }

    function onInputPromptChanged() { root.syncFromFlow() }
    function onResponseVisibleChanged() { root.syncFromFlow() }
    function onSupplementaryMessageChanged() { root.syncFromFlow() }
    function onFailedChanged() { root.syncFromFlow() }

    function onAuthenticationFailed() {
      root.syncFromFlow()
      root.triggerFailureFeedback()
    }

    function onAuthenticationSucceeded() {
      root.closing = true
      closeTimer.restart()
    }

    function onAuthenticationRequestCancelled() {
      root.closing = true
      closeTimer.restart()
    }
  }

  // jake.sidebar: the prompt is a card at the top of the sidebar, not a dialog
  // in the middle of a fully dimmed screen. It gets an accent-tinted fill, a 2px
  // accent border and a glow so it's hard to miss, and the screen gets a light
  // dim that clicks still pass through. With no sidebar on the left it sits in
  // the middle of the screen with the same look.
  property var shell: null
  readonly property var barRef: shell && shell.bar ? shell.bar : null
  readonly property int panelInset: 10
  readonly property int panelWidth: Math.round(Number(barRef && barRef.barSize) || 0)
  readonly property bool inPanel: barRef !== null && String(barRef.position || "") === "left" && panelWidth > 0 && !barRef.barHidden
  readonly property color panelText: Commons.Color.bar.text
  readonly property color errorText: Commons.Color.polkit.textError
  // The theme colour the card is drawn in right now: accent, or red after a
  // wrong password.
  readonly property color cardTone: errorShown ? errorText : accent
  // Opaque panel fill washed with that tone, so it stands out from the sidebar.
  readonly property color panelFill: Qt.rgba(Commons.Color.bar.background.r, Commons.Color.bar.background.g, Commons.Color.bar.background.b, 1)
  readonly property color cardFill: Qt.tint(panelFill, Util.alpha(cardTone, 0.14))
  readonly property int cardBorder: Math.max(2, Style.space(2))

  PanelWindow {
    id: panel
    // Right-to-left languages read this window mirrored.
    Binding { target: panel.contentItem; property: "LayoutMirroring.enabled"; value: Commons.I18n.rightToLeft }
    Binding { target: panel.contentItem; property: "LayoutMirroring.childrenInherit"; value: true }

    visible: root.dialogVisible
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "omarchy-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    // Only the card takes the pointer; the rest of the screen stays usable.
    mask: Region { item: card }

    // A light dim over the whole screen (far short of Omarchy's scrim). It is
    // outside the mask, so clicks still reach the windows underneath.
    Rectangle {
      anchors.fill: parent
      color: Qt.rgba(root.scrim.r, root.scrim.g, root.scrim.b, 0.18)
      opacity: 1 - card.slide
    }

    // The attention glow: an accent halo behind the card, faded in and out by
    // root.glowStrength. The card is opaque, so only the halo shows.
    Rectangle {
      anchors.fill: card
      radius: card.radius
      color: root.cardTone
      visible: opacity > 0
      opacity: root.glowStrength * (1 - card.slide)
      layer.enabled: visible
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: root.cardTone
        shadowBlur: 1.0
        blurMax: 32
        shadowScale: 1.04
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 0
      }
    }

    Rectangle {
      id: card
      readonly property int w: root.inPanel ? root.panelWidth - root.panelInset * 2 : Style.space(300)
      width: w
      height: col.implicitHeight + root.contentMargin * 2
      x: (root.inPanel ? root.panelInset : (panel.width - w) / 2) + root.shakeOffset - slide * (w + root.panelInset * 2)
      y: root.inPanel ? root.panelInset : Math.round((panel.height - height) / 2)
      radius: Style.cornerRadius
      color: root.cardFill
      border.width: root.cardBorder
      border.color: root.cardTone

      // Slides in from the left edge like the notifications.
      property real slide: root.polkitVisible ? 0 : 1
      Behavior on slide { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }

      MouseArea { anchors.fill: parent; onClicked: root.refocus() }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            root.cancelRequest()
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.responseRequired) root.submitResponse()
            event.accepted = true
          }
        }
      }

      Column {
        id: col
        x: root.contentMargin
        y: root.contentMargin
        width: card.width - root.contentMargin * 2
        spacing: Style.space(10)

        // The title is a size up from the body text and shrinks (never wraps)
        // if a translation would overflow the column.
        Row {
          width: parent.width
          spacing: Style.space(8)
          Text {
            id: titleIcon
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            color: root.cardTone
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
          }
          Text {
            id: titleText
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - titleIcon.width - parent.spacing
            textFormat: Text.PlainText
            text: I18n.t("polkit.authenticationNeeded")
            color: root.panelText
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
            font.bold: true
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Style.font.bodySmall
            maximumLineCount: 1
            elide: Text.ElideRight
          }
        }

        // What wants the password, in full: the panel is narrow, so it wraps
        // rather than being cut short.
        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: root.authorizationLabel(root.currentMessage)
          color: root.panelText
          opacity: 0.7
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.Wrap
          maximumLineCount: 4
          elide: Text.ElideRight
        }

        // Fingerprint: the sensor icon and nothing to type.
        Row {
          visible: root.fingerprintMode
          spacing: Style.space(10)
          Text {
            text: "󰈷"
            color: root.cardTone
            font.family: root.fontFamily
            font.pixelSize: Style.font.iconLarge
          }
          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: root.errorShown ? I18n.t("polkit.wrong") : I18n.t("polkit.touchSensor", "Touch the sensor")
            color: root.errorShown ? root.errorText : root.panelText
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
        }

        Rectangle {
          visible: !root.fingerprintMode
          width: parent.width
          height: Math.max(Style.space(36), Style.spacing.controlHeight)
          radius: Math.min(5, Style.cornerRadius)
          color: "transparent"
          border.width: root.cardBorder
          border.color: root.errorShown ? root.errorText
            : passwordInput.activeFocus ? root.accent
            : Qt.rgba(root.panelText.r, root.panelText.g, root.panelText.b, 0.25)

          TextInput {
            id: passwordInput
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            verticalAlignment: TextInput.AlignVCenter
            activeFocusOnPress: true
            clip: true
            selectionColor: Util.alpha(root.accent, 0.45)
            selectedTextColor: root.panelText
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
            echoMode: root.responseVisible ? TextInput.Normal : TextInput.Password
            passwordCharacter: "•"
            color: root.errorFlash ? root.errorText : root.panelText
            cursorVisible: activeFocus && !root.submitted && !root.errorFlash
            readOnly: root.submitted || root.errorFlash
            enabled: root.dialogVisible
            onAccepted: root.submitResponse()
            // The first keystroke after a wrong password clears the red.
            onTextChanged: if (text.length > 0) root.errorShown = false
            Keys.onPressed: function(event) {
              if (event.key === Qt.Key_Escape) {
                root.cancelRequest()
                event.accepted = true
              }
            }
          }

          Text {
            textFormat: Text.PlainText
            anchors.fill: passwordInput
            verticalAlignment: Text.AlignVCenter
            text: root.errorShown ? I18n.t("polkit.wrong") : (root.submitted ? I18n.t("polkit.checking") : I18n.t("polkit.enterPassword"))
            color: root.errorShown ? root.errorText : root.panelText
            opacity: root.errorShown ? 1 : 0.4
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
            elide: Text.ElideRight
            visible: passwordInput.text.length === 0
          }

          MouseArea {
            anchors.fill: parent
            onClicked: passwordInput.forceActiveFocus()
          }
        }

        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: "Enter ↵  ·  Esc cancels"
          color: root.panelText
          opacity: 0.4
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
