import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Read-aloud (spicy-say, Kokoro) in the bar, plus a caption while it speaks.
// spicy-say keeps $XDG_RUNTIME_DIR/spicytts-live.json current ({playing, index, count, sentence, startMs, durationMs});
// a paused read sets paused/index/count there. Clicks go to spicy-control.
// Word timing is estimated: the sentence's spoken length spread over its words by character count.
BarWidget {
  id: root
  moduleName: "georgeamccarthy.spicytts"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  property bool playing: false
  property bool loading: false   // asked to read, no audio yet (startup, model load, first sentence)
  property bool paused: false
  property int index: 0
  property int count: 0
  property string sentence: ""
  property real startMs: 0
  property real durationMs: 0
  property real nowMs: 0
  // Window being read from, relative to its monitor: {x, y, w, h, radius}; written by spicy-read.
  property var target: null
  readonly property bool glowing: (root.loading || root.playing) && root.target !== null
  // Looping animations stop when Omarchy's animations are off (Style.duration returns 0).
  readonly property bool animated: Style.duration(100) > 0
  property int pausedIndex: 0
  property int pausedCount: 0

  // Words of the current sentence and where each ends, as a fraction of the sentence's characters.
  readonly property var words: root.sentence.split(/\s+/).filter(function(w) { return w.length > 0 })
  readonly property var wordEnds: {
    var total = 0, ends = []
    for (var i = 0; i < root.words.length; i++) total += root.words[i].length + 1
    var acc = 0
    for (var j = 0; j < root.words.length; j++) { acc += root.words[j].length + 1; ends.push(acc / Math.max(total, 1)) }
    return ends
  }
  readonly property int currentWord: {
    if (root.durationMs <= 0) return 0
    var f = (root.nowMs - root.startMs) / root.durationMs
    for (var i = 0; i < root.wordEnds.length; i++) if (f < root.wordEnds[i]) return i
    return Math.max(0, root.wordEnds.length - 1)
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: liveFile
    path: root.runtimeDir + "/spicytts-live.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      var d = {}
      try { d = JSON.parse(text()) } catch (e) { return }   // caught mid-write: the next change reloads it
      root.playing = !!d.playing
      root.loading = !root.playing && !!d.loading
      root.paused = !root.playing && !!d.paused
      if (root.paused) { root.pausedIndex = Number(d.index) || 0; root.pausedCount = Number(d.count) || 0 }
      if (!root.playing) return
      root.index = Number(d.index) || 0
      root.count = Number(d.count) || 0
      root.sentence = String(d.sentence || "").slice(0, 2000)
      root.startMs = Number(d.startMs) || Date.now()
      root.durationMs = Number(d.durationMs) || 0
      root.nowMs = Date.now()
    }
    // The runtime dir is emptied on reboot: create the file, so the watch has something to watch.
    onLoadFailed: { root.playing = false; root.loading = false; setText('{"playing": false}') }
  }

  FileView {
    id: targetFile
    path: root.runtimeDir + "/spicytts-target.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        var d = JSON.parse(text())
        var ok = ["x", "y", "w", "h"].every(function(k) { return typeof d[k] === "number" && isFinite(d[k]) })
        root.target = ok && d.w > 0 && d.h > 0 ? { x: d.x, y: d.y, w: d.w, h: d.h, radius: Math.max(0, Number(d.radius) || 0) } : null
      } catch (e) { root.target = null }
    }
    onLoadFailed: { root.target = null; setText("{}") }
  }

  // Moves the word highlight; runs only while speaking.
  Timer {
    interval: 50
    repeat: true
    running: root.playing
    onTriggered: root.nowMs = Date.now()
  }

  // Loading: the icon breathes (opacity) instead of swapping to a spinner glyph, which wobbled off-centre.
  QtObject { id: pulse; property real level: 1 }
  SequentialAnimation {
    running: root.loading && root.animated
    loops: Animation.Infinite
    onRunningChanged: if (!running) pulse.level = 1
    NumberAnimation { target: pulse; property: "level"; to: 0.35; duration: Style.duration(550); easing.type: Easing.InOutSine }
    NumberAnimation { target: pulse; property: "level"; to: 1; duration: Style.duration(550); easing.type: Easing.InOutSine }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // text-to-speech: pulses while loading, lit while reading; idle and paused look the same (tooltip tells them apart)
    text: String.fromCodePoint(0xF050A)
    slotSize: Style.bar.statusSlot
    active: root.playing || root.loading
    opacity: root.loading ? pulse.level : 1
    useActiveColor: true
    tooltipText: root.loading ? strings.t("tooltip.loading") : root.playing ? strings.t("tooltip.reading").arg(root.index + 1).arg(root.count)
      : root.paused ? strings.t("tooltip.paused").arg(root.pausedIndex + 1).arg(Math.max(root.pausedCount, root.pausedIndex + 1))
      : strings.t("tooltip.idle")
    onPressed: function(mouseButton) {
      if (!root.bar) return
      if (mouseButton === Qt.RightButton) root.bar.run("spicy-control stop")
      else if (root.playing || root.paused || root.loading) root.bar.run("spicy-control toggle")
    }
  }

  // Overlay: an edge glow around the window being read (a light running round it while loading, breathing
  // while reading) and the caption. Click-through, no keyboard focus.
  OverlayWindow {
    shown: root.glowing || (root.playing && root.sentence !== "")
    shownKeyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "georgeamccarthy-spicytts"
    mask: Region {}

    Item {
      id: glow
      readonly property color tint: Commons.Color.accent
      readonly property real r: root.target ? root.target.radius : 0
      property real breath: 1
      // Drawn just inside the window's edges, so it shows on fullscreen and edge-to-edge windows too.
      visible: root.glowing
      x: root.target ? root.target.x : 0
      y: root.target ? root.target.y : 0
      width: root.target ? root.target.w : 0
      height: root.target ? root.target.h : 0
      opacity: root.glowing ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(root.glowing ? 180 : 120); easing.type: Easing.OutCubic } }

      // Soft glow: bright at the window edge, fading inward.
      Repeater {
        model: [0.85, 0.55, 0.34, 0.2, 0.1, 0.04]
        Rectangle {
          required property real modelData
          required property int index
          anchors.fill: parent
          anchors.margins: index * Style.space(3)
          color: "transparent"
          radius: Math.max(0, glow.r - index * Style.space(3))
          border.width: Style.space(3)
          border.color: Qt.rgba(glow.tint.r, glow.tint.g, glow.tint.b, modelData * glow.breath)
        }
      }

      // Breathing while reading.
      SequentialAnimation {
        running: root.playing && glow.visible && root.animated
        loops: Animation.Infinite
        onRunningChanged: if (!running) glow.breath = 1
        NumberAnimation { target: glow; property: "breath"; to: 0.4; duration: Style.duration(1400); easing.type: Easing.InOutSine }
        NumberAnimation { target: glow; property: "breath"; to: 1; duration: Style.duration(1400); easing.type: Easing.InOutSine }
      }

      // Loading: a bright streak running round the window edge (one dash of a dashed outline, offset over time).
      Shape {
        id: streak
        anchors.fill: parent
        visible: root.loading
        preferredRendererType: Shape.CurveRenderer
        readonly property real stroke: Style.space(4)
        readonly property real inset: stroke / 2
        readonly property real perimeter: 2 * (width + height - 4 * inset)
        readonly property real dash: perimeter * 0.15
        property real travel: 0
        NumberAnimation on travel {
          running: streak.visible && root.animated
          from: 0; to: streak.perimeter / streak.stroke
          duration: Style.duration(1800); loops: Animation.Infinite
        }
        ShapePath {
          strokeColor: Qt.lighter(glow.tint, 1.5)
          strokeWidth: streak.stroke
          fillColor: "transparent"
          capStyle: ShapePath.RoundCap
          strokeStyle: ShapePath.DashLine
          dashPattern: [streak.dash / streak.stroke, (streak.perimeter - streak.dash) / streak.stroke]
          dashOffset: -streak.travel
          PathRectangle {
            x: streak.inset; y: streak.inset
            width: streak.width - 2 * streak.inset; height: streak.height - 2 * streak.inset
            radius: glow.r
          }
        }
      }
    }

    Rectangle {
      id: card
      visible: root.playing && root.sentence !== ""
      readonly property int pad: Style.space(16)
      width: Math.min(Style.space(760), Math.ceil(sentenceMetrics.advanceWidth) + root.words.length * Style.space(7) + 2 * pad)
      height: wordFlow.implicitHeight + 2 * pad
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(67)
      radius: Style.cornerRadius
      color: Qt.rgba(Commons.Color.background.r, Commons.Color.background.g, Commons.Color.background.b, 0.95)
      border.color: Commons.Color.popups.border
      border.width: Math.max(1, Style.space(2))

      TextMetrics {
        id: sentenceMetrics
        font.family: Style.font.family
        font.pixelSize: Math.round(Style.font.display * 0.85)
        text: root.sentence
      }

      Flow {
        id: wordFlow
        x: card.pad
        y: card.pad
        width: card.width - 2 * card.pad
        spacing: Style.space(7)
        Repeater {
          model: root.words
          Text {
            required property string modelData
            required property int index
            textFormat: Text.PlainText
            text: modelData
            font.family: Style.font.family
            font.pixelSize: Math.round(Style.font.display * 0.85)
            color: index === root.currentWord ? Commons.Color.accent
              : index < root.currentWord ? Commons.Color.popups.text
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.5)
          }
        }
      }
    }
  }
}
