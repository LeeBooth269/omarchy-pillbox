import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "TimerModel.js" as Model
import "."

BarWidget {
  id: root
  moduleName: "lrdb.pill"

  readonly property var service: Shared.service
  // A further copy of this widget, set to "stats", "apps" or "wallpaper", is that island instead.
  readonly property string island: setting("show", "")
  readonly property bool statsMode: island !== ""
  readonly property var player: service ? service.player : null
  readonly property string phase: service ? service.phase : "idle"
  readonly property bool timing: phase !== "idle"
  readonly property bool playing: !!player && player.isPlaying

  readonly property string title: player ? (player.trackTitle || "") : ""
  readonly property string artist: player ? (player.trackArtist || "") : ""

  readonly property var notice: service ? service.notice : null
  readonly property var event: service ? service.event : null
  // The next event takes the pill in the hour before it.
  readonly property bool eventSoon: !!event && !event.allDay
    && event.start * 1000 - service.minute < 3600000 && event.start * 1000 >= service.minute - 60000

  readonly property string glyph: notice ? notice.glyph
    : phase === "done" ? "󰀠" : phase === "paused" ? "󰏤"
    : timing ? "󰔛" : playing ? "󰐊" : eventSoon ? "󰃭" : player ? "󰏤" : "\u{F0402}"
  readonly property string label: notice ? notice.text
    : phase === "done" ? strings.t("done")
    : timing ? Model.clock(service.timeLeft)
    : playing || (player && !eventSoon) ? title + (artist ? "  ·  " + artist : "")
    : eventSoon ? when(event) + "  " + event.title : ""

  function when(e) {
    var d = new Date(e.start * 1000)
    var locale = Qt.locale(Commons.I18n.formatLocale)
    var today = d.toDateString() === new Date().toDateString()
    if (e.allDay) return today ? strings.t("today") : d.toLocaleDateString(locale, "ddd d MMM")
    return d.toLocaleString(locale, today ? "HH:mm" : "ddd d MMM HH:mm")
  }

  property bool popupOpen: false
  function close() { popupOpen = false }

  // Remember where the pill is, for pictures flying into it.
  onNoticeChanged: {
    if (statsMode || !notice || notice.kind !== "shot") return
    var at = pill.mapToItem(null, pill.width / 2, pill.height / 2)
    Shared.pillX = at.x
    Shared.pillY = at.y
  }

  // Only the bar on the focused monitor answers.
  Connections {
    target: root.statsMode ? null : root.service
    function onPanelRequested() {
      var screen = root.QsWindow.window ? root.QsWindow.window.screen : null
      var focused = Hyprland.focusedMonitor
      if (!screen || !focused || screen.name === focused.name) root.popupOpen = !root.popupOpen
    }
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  implicitWidth: statsMode ? (stats.item ? stats.item.implicitWidth : 0) : vertical ? barSize : pill.width
  implicitHeight: statsMode ? (stats.item ? stats.item.implicitHeight : 0) : vertical ? pill.height : barSize

  Loader {
    id: stats
    anchors.fill: parent
    active: root.statsMode && !!root.bar
    sourceComponent: root.island === "apps" ? appsIsland : root.island === "wallpaper" ? wallpaperIsland : statsIslands
  }
  Component {
    id: statsIslands
    StatsIslands {
      bar: root.bar
      service: root.service
      sampler: root.service ? root.service.sampler : null
      vertical: root.vertical
      barSize: root.barSize
    }
  }
  Component { id: appsIsland; AppsIsland { bar: root.bar; vertical: root.vertical; barSize: root.barSize } }
  Component {
    id: wallpaperIsland
    WallpaperIsland { bar: root.bar; service: root.service; vertical: root.vertical; barSize: root.barSize }
  }

  Rectangle {
    id: pill
    visible: !root.statsMode
    anchors.centerIn: parent
    width: root.vertical ? root.barSize - Style.space(6) : row.width + Style.space(18)
    height: root.vertical ? width : root.barSize - Style.space(6)
    radius: height / 2
    color: root.bar ? Style.normalFillFor(root.phase === "done" ? root.bar.urgent : root.bar.barForeground, Commons.Color.accent) : "transparent"
    clip: true
    Behavior on width { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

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
        visible: text !== "" && !root.vertical
        text: !root.service ? "" : (root.service.micInUse ? "󰍬" : "") + (root.service.cameraInUse ? " 󰄀" : "")
        color: root.bar ? root.bar.urgent : "transparent"
        font.family: root.bar ? root.bar.fontFamily : ""
        font.pixelSize: Style.font.body
      }
      Row {
        anchors.verticalCenter: parent.verticalCenter
        height: Style.font.body
        spacing: 2
        visible: root.playing && !root.vertical && !root.notice && !root.timing
        Repeater {
          model: 5
          Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            radius: 1
            height: 3 + (root.service ? root.service.levels[index] : 0) * (Style.font.body - 3)
            color: root.bar ? root.bar.barForeground : "transparent"
          }
        }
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

  DropArea {
    anchors.fill: parent
    enabled: !root.statsMode && !!root.service
    onDropped: function(drop) {
      if (!drop.hasUrls) return
      root.service.addFiles(drop.urls)
      drop.accept(Qt.CopyAction)
      root.popupOpen = true
    }
  }

  MouseArea {
    anchors.fill: parent
    enabled: !root.statsMode
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: function(mouse) {
      if (mouse.button === Qt.LeftButton && root.notice && root.notice.kind === "shot") { root.service.dismissNotice(); root.popupOpen = true }
      else if (mouse.button === Qt.LeftButton) root.popupOpen = !root.popupOpen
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

  KeyboardPanel {
    id: popup
    focusTarget: Shared.wantInput ? todoInput : column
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
      focus: true
      Keys.onEscapePressed: root.close()

      transformOrigin: Item.Top
      scale: root.popupOpen ? 1 : 0.9
      Behavior on scale { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutBack; easing.overshoot: 2 } }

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

      PanelSeparator { visible: !!root.event; foreground: Commons.Color.popups.text }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.Wrap
        visible: !!root.event && (!root.service || root.service.myEvents.length === 0 || root.event === root.service.calendarEvent)
        text: root.event ? "󰃭  " + root.when(root.event) + "  ·  " + root.event.title : ""
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      // Events you typed in; the cross removes one.
      Repeater {
        model: root.service ? root.service.myEvents.slice(0, 5) : []
        Row {
          id: eventRow
          required property var modelData
          required property int index
          width: column.width
          spacing: Style.space(6)
          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - drop.width - parent.spacing
            elide: Text.ElideRight
            text: "󰃭  " + root.when(eventRow.modelData) + "  ·  " + eventRow.modelData.title
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
          Button {
            id: drop
            iconText: "󰅖"
            foreground: Commons.Color.popups.text
            onClicked: root.service.removeEvent(eventRow.index)
          }
        }
      }

      PanelSeparator { foreground: Commons.Color.popups.text }

      Repeater {
        model: root.service ? root.service.todos : []

        Row {
          id: todoRow
          required property string modelData
          required property int index
          width: column.width
          spacing: Style.space(6)

          Button {
            id: tick
            iconText: "󰄱"
            foreground: Commons.Color.popups.text
            onClicked: root.service.removeTodo(todoRow.index)
          }
          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - tick.width - parent.spacing
            wrapMode: Text.Wrap
            text: todoRow.modelData
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
        }
      }

      TextField {
        id: todoInput
        width: parent.width
        foreground: Commons.Color.popups.text
        placeholderText: strings.t("command")
        onAccepted: { root.service.run(text); text = "" }
        Keys.onEscapePressed: root.close()
      }

      // Parked files: drag one into another program, click to open.
      Repeater {
        model: root.service ? root.service.files : []
        Row {
          id: fileRow
          required property string modelData
          width: column.width
          spacing: Style.space(6)

          Text {
            id: fileName
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - unpark.width - parent.spacing
            elide: Text.ElideMiddle
            text: {
              var name = fileRow.modelData.split("/").pop()
              try { name = decodeURIComponent(name) } catch (e) {}
              return "󰈔  " + name
            }
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body

            Drag.active: fileDrag.drag.active
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction
            Drag.mimeData: ({ "text/uri-list": fileRow.modelData })

            MouseArea {
              id: fileDrag
              anchors.fill: parent
              cursorShape: Qt.OpenHandCursor
              drag.target: fileProxy
              onClicked: Quickshell.execDetached(["xdg-open", fileRow.modelData])
            }
            Item { id: fileProxy }
          }
          Button {
            id: unpark
            iconText: "󰅖"
            foreground: Commons.Color.popups.text
            onClicked: root.service.removeFile(fileRow.modelData)
          }
        }
      }

      // The newest screenshot: click to open, or drag it into another program.
      Image {
        id: thumb
        width: parent.width
        height: visible ? Style.space(120) : 0
        visible: !!root.service && String(root.service.shot) !== ""
        source: popup.visible && visible ? root.service.shot : ""
        sourceSize.height: Style.space(240)
        fillMode: Image.PreserveAspectFit
        asynchronous: true

        Drag.active: dragArea.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: ({ "text/uri-list": root.service ? String(root.service.shot) : "" })

        MouseArea {
          id: dragArea
          anchors.fill: parent
          cursorShape: Qt.OpenHandCursor
          drag.target: dragProxy
          onClicked: root.service.openShot()
        }
        Item { id: dragProxy }
      }
    }
  }
}
