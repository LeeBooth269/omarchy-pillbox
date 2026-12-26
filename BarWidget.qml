import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "TimerModel.js" as Model

BarWidget {
  id: root
  moduleName: "lrdb.pill"

  readonly property var service: bar && bar.shell ? bar.shell.serviceFor("lrdb.pill") : null
  readonly property var player: service ? service.player : null
  readonly property string phase: service ? service.phase : "idle"
  readonly property bool timing: phase !== "idle"
  readonly property bool playing: !!player && player.isPlaying

  readonly property string title: player ? (player.trackTitle || "") : ""
  readonly property string artist: player ? (player.trackArtist || "") : ""

  readonly property string glyph: phase === "done" ? "󰀠" : phase === "paused" ? "󰏤"
    : timing ? "󰔛" : playing ? "󰐊" : player ? "󰏤" : "󰝚"
  readonly property string label: phase === "done" ? strings.t("done")
    : timing ? Model.clock(service.timeLeft)
    : player ? title + (artist ? "  ·  " + artist : "") : ""

  property bool popupOpen: false
  function close() { popupOpen = false }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  implicitWidth: vertical ? barSize : pill.width
  implicitHeight: vertical ? pill.height : barSize

  Rectangle {
    id: pill
    anchors.centerIn: parent
    width: root.vertical ? root.barSize - Style.space(6) : row.width + Style.space(18)
    height: root.vertical ? width : root.barSize - Style.space(6)
    radius: height / 2
    color: root.bar ? Style.normalFillFor(root.phase === "done" ? root.bar.urgent : root.bar.barForeground, Commons.Color.accent) : "transparent"
    clip: true
    Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

    Row {
      id: row
      anchors.centerIn: parent
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        color: !root.bar ? "transparent" : root.phase === "done" ? root.bar.urgent : root.bar.barForeground
        font.family: root.bar ? root.bar.fontFamily : ""
        font.pixelSize: Style.font.body
      }
      Text {
        textFormat: Text.PlainText
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.vertical && text !== ""
        width: Math.min(implicitWidth, Style.space(200))
        elide: Text.ElideRight
        text: root.label
        color: !root.bar ? "transparent" : root.phase === "done" ? root.bar.urgent : root.bar.barForeground
        font.family: root.bar ? root.bar.fontFamily : ""
        font.pixelSize: Style.font.body
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: function(mouse) {
      if (mouse.button === Qt.LeftButton) root.popupOpen = !root.popupOpen
      else if (mouse.button === Qt.MiddleButton) { if (root.player && root.player.canGoNext) root.player.next() }
      else if (root.phase === "done") root.service.cancel()
      else if (root.timing) root.service.toggle()
      else if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
    }
  }

  // MPRIS does not announce the position; ask for it while the panel shows it.
  Timer {
    interval: 1000
    repeat: true
    running: root.popupOpen && root.playing
    onTriggered: root.player.positionChanged()
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      Row {
        width: parent.width
        spacing: Style.space(10)

        SizedImage {
          id: art
          width: Style.space(56)
          height: width
          crop: true
          cache: false
          url: popup.visible && root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
          visible: status === Image.Ready
        }

        Column {
          width: parent.width - (art.visible ? art.width + parent.spacing : 0)
          spacing: Style.space(4)

          Text {
            textFormat: Text.PlainText
            width: parent.width
            elide: Text.ElideRight
            text: root.title || strings.t("nothingPlaying")
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }
          Text {
            textFormat: Text.PlainText
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: root.artist
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
        }
      }

      PanelSlider {
        width: parent.width
        visible: !!root.player && root.player.lengthSupported && root.player.positionSupported && root.player.length > 0
        bar: root.bar
        maximum: root.player && root.player.length > 0 ? root.player.length : 1
        value: root.player ? root.player.position : 0
        onReleased: function(seconds) { if (root.player && root.player.canSeek) root.player.position = seconds }
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)
        visible: !!root.player
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: true

        Button {
          iconText: "󰒮"
          foreground: Commons.Color.popups.text
          enabled: !!root.player && root.player.canGoPrevious
          opacity: enabled ? 1 : 0.4
          onClicked: root.player.previous()
        }
        Button {
          iconText: root.playing ? "󰏤" : "󰐊"
          foreground: Commons.Color.popups.text
          enabled: !!root.player && root.player.canTogglePlaying
          opacity: enabled ? 1 : 0.4
          onClicked: root.player.togglePlaying()
        }
        Button {
          iconText: "󰒭"
          foreground: Commons.Color.popups.text
          enabled: !!root.player && root.player.canGoNext
          opacity: enabled ? 1 : 0.4
          onClicked: root.player.next()
        }
      }

      PanelSeparator { foreground: Commons.Color.popups.text }

      Text {
        textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.phase === "done" ? strings.t("done")
          : root.timing ? Model.clock(root.service.timeLeft) : strings.t("timer")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: root.timing && root.phase !== "done" ? Style.font.displayLarge : Style.font.subtitle
        font.bold: true
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)
        visible: !root.timing

        Repeater {
          model: [5, 10, 25, 45]
          Button {
            required property int modelData
            text: strings.t("minutes").arg(Commons.I18n.formatNumber(modelData))
            foreground: Commons.Color.popups.text
            onClicked: root.service.start(modelData)
          }
        }
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)
        visible: root.timing

        Button {
          visible: root.phase !== "done"
          text: strings.t(root.phase === "paused" ? "resume" : "pause")
          foreground: Commons.Color.popups.text
          onClicked: root.service.toggle()
        }
        Button {
          visible: root.phase !== "done"
          text: strings.t("addMinute")
          foreground: Commons.Color.popups.text
          onClicked: root.service.add(1)
        }
        Button {
          text: strings.t(root.phase === "done" ? "dismiss" : "cancel")
          foreground: Commons.Color.popups.text
          onClicked: root.service.cancel()
        }
      }
    }
  }
}
