import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "TimerModel.js" as Model
import "StatsModel.js" as Stats
import "SettingsModel.js" as Settings
import "."

BarWidget {
  id: root
  moduleName: "leebooth269.pillbox"

  readonly property var service: Shared.service
  readonly property var sampler: service ? service.sampler : null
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
    : timing ? (service.session.on && service.session.kind !== "focus" ? "\u{F0176}" : "󰔛") : playing ? "󰐊" : eventSoon ? "󰃭" : player ? "󰏤" : "\u{F0402}"
  readonly property string label: notice ? notice.text
    : phase === "done" ? strings.t("done")
    : timing ? (service.sessionLabel ? service.sessionLabel + "  " : "") + Model.clock(service.timeLeft)
    : playing || (player && !eventSoon) ? title + (artist ? "  ·  " + artist : "")
    : eventSoon ? when(event) + "  " + event.title
    : service && service.session.on ? strings.t("sessionReady").arg(service.sessionLabel)
    : sampler && sampler.weather && service.settings.weatherIdle ? Stats.temp(sampler.weather.temp, service.settings.units) + "°" : ""

  function when(e) {
    var d = new Date(e.start * 1000)
    var locale = Qt.locale(Commons.I18n.formatLocale)
    var today = d.toDateString() === new Date().toDateString()
    if (e.allDay) return today ? strings.t("today") : d.toLocaleDateString(locale, "ddd d MMM")
    return d.toLocaleString(locale, today ? "HH:mm" : "ddd d MMM HH:mm")
  }

  property bool popupOpen: false
  function close() { popupOpen = false }
  // The highlighted item of the open tab, moved with Up and Down; Enter opens it.
  property int sel: -1
  onTabChanged: sel = -1
  onPopupOpenChanged: { sel = -1; if (popupOpen && service) service.toggles.refresh() }
  readonly property int homeCount: service ? service.files.length + (String(service.shot) !== "" ? 1 : 0) : 0
  readonly property int count: tab === "apps" ? appsTab.count : tab === "wallpaper" ? wallpaperTab.count : tab === "home" ? homeCount : tab === "notifications" ? notifTab.count : 0
  function move(by) {
    if (count <= 0) return
    panel.forceActiveFocus()
    sel = sel < 0 ? (by > 0 ? 0 : count - 1) : Math.max(0, Math.min(count - 1, sel + by))
  }
  function choose() {
    if (sel < 0) return
    if (tab === "apps") appsTab.choose()
    else if (tab === "wallpaper") wallpaperTab.choose()
    else if (tab === "notifications") notifTab.choose()
    else if (tab === "home") {
      var files = service.files
      if (sel < files.length) Quickshell.execDetached(["xdg-open", files[sel]])
      else service.openShot()
    }
  }
  function activate(toApp) {
    if (toApp && tab === "notifications") notifTab.openApp()
    else choose()
  }
  function step(by) {
    var at = 0
    for (var i = 0; i < tabs.length; i++) if (tabs[i].id === tab) at = i
    tab = tabs[(at + by + tabs.length) % tabs.length].id
  }

  // Home, apps, stats or wallpaper.
  property string tab: "home"
  readonly property var allTabs: [
    { id: "home", glyph: "\u{F0402}", name: "tabHome" },
    { id: "apps", glyph: "\u{F0570}", name: "tabApps" },
    { id: "notifications", glyph: "\u{F009C}", name: "tabNotifications" },
    { id: "calendar", glyph: "\u{F00ED}", name: "tabCalendar" },
    { id: "stats", glyph: "\u{F0128}", name: "tabStats" },
    { id: "wallpaper", glyph: "\u{F0E09}", name: "tabWallpaper" },
    { id: "settings", glyph: "\u{F0493}", name: "tabSettings" }
  ]
  readonly property var tabs: service ? Settings.shown(allTabs, service.settings) : allTabs

  // The sampler rests while no pill is on a bar.
  property var watching: null
  function watch() {
    if (watching === sampler) return
    if (watching) watching.watchers--
    watching = sampler
    if (watching) watching.watchers++
  }
  onSamplerChanged: watch()
  Component.onCompleted: watch()
  Component.onDestruction: if (watching) watching.watchers--

  // Remember where the pill is, for pictures flying into it.
  onNoticeChanged: {
    if (!notice || notice.kind !== "shot") return
    var at = pill.mapToItem(null, pill.width / 2, pill.height / 2)
    Shared.pillX = at.x
    Shared.pillY = at.y
  }

  // Only the bar on the focused monitor answers.
  Connections {
    target: root.service
    function onPanelRequested(tab) {
      var screen = root.QsWindow.window ? root.QsWindow.window.screen : null
      var focused = Hyprland.focusedMonitor
      if (screen && focused && screen.name !== focused.name) return
      if (root.popupOpen && root.tab === tab) root.popupOpen = false
      else { root.tab = tab; root.popupOpen = true }
    }
  }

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
      Text {
        id: agentDot
        textFormat: Text.PlainText
        anchors.verticalCenter: parent.verticalCenter
        readonly property bool waiting: !!root.service && root.service.agentState.waiting > 0
        visible: !!root.service && root.service.settings.agentDot && !root.vertical && (waiting || root.service.agentState.working > 0)
        text: "\u{F06A9}"
        color: !root.bar ? "transparent" : waiting ? root.bar.urgent : Commons.Color.accent
        font.family: root.bar ? root.bar.fontFamily : ""
        font.pixelSize: Style.font.body
        SequentialAnimation on opacity {
          running: agentDot.visible && !Commons.Style.reduceMotion
          loops: Animation.Infinite
          NumberAnimation { to: 0.35; duration: agentDot.waiting ? 450 : 900 }
          NumberAnimation { to: 1; duration: agentDot.waiting ? 450 : 900 }
        }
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
    enabled: !!root.service
    onDropped: function(drop) {
      if (!drop.hasUrls) return
      root.service.addFiles(drop.urls)
      drop.accept(Qt.CopyAction)
      root.tab = "home"
      root.popupOpen = true
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: function(mouse) {
      if (mouse.button === Qt.LeftButton && root.notice && root.notice.kind === "shot") { root.service.dismissNotice(); root.tab = "home"; root.popupOpen = true }
      else if (mouse.button === Qt.LeftButton) { root.tab = "home"; root.popupOpen = !root.popupOpen }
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
    focusTarget: Shared.wantInput && root.tab === "home" ? todoInput : panel
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(panel.implicitHeight)

    Column {
      id: panel
      width: parent.width
      spacing: Style.space(10)
      focus: true
      Keys.onEscapePressed: root.close()
      Keys.onLeftPressed: root.step(-1)
      Keys.onRightPressed: root.step(1)
      Keys.onUpPressed: root.move(-1)
      Keys.onDownPressed: root.move(1)
      Keys.onReturnPressed: function(event) { root.activate(event.modifiers & Qt.ShiftModifier) }
      Keys.onEnterPressed: function(event) { root.activate(event.modifiers & Qt.ShiftModifier) }
      Keys.onPressed: function(event) {
        if (root.tab !== "calendar") return
        if (event.key === Qt.Key_PageUp) { calendarTab.shift(-1); event.accepted = true }
        else if (event.key === Qt.Key_PageDown) { calendarTab.shift(1); event.accepted = true }
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(4)
        Repeater {
          model: root.tabs
          Button {
            required property var modelData
            iconText: modelData.glyph
            text: root.tab === modelData.id ? strings.t(modelData.name) : ""
            foreground: Commons.Color.popups.text
            opacity: root.tab === modelData.id ? 1 : 0.5
            onClicked: root.tab = modelData.id
          }
        }
      }

      AppsTab {
        id: appsTab
        selected: root.sel
        width: parent.width
        visible: root.tab === "apps"
        apps: root.service ? root.service.apps : null
        active: popup.visible && visible
        onCloseRequested: root.close()
      }
      CalendarTab {
        id: calendarTab
        width: parent.width
        visible: root.tab === "calendar"
        service: root.service
        active: popup.visible && visible
      }
      SettingsTab {
        width: parent.width
        visible: root.tab === "settings"
        service: root.service
      }
      NotificationsTab {
        id: notifTab
        selected: root.sel
        onCloseRequested: root.close()
        width: parent.width
        visible: root.tab === "notifications"
        service: root.service
        apps: root.service ? root.service.apps : null
        active: popup.visible && visible
      }
      StatsTab {
        width: parent.width
        visible: root.tab === "stats"
        sampler: root.sampler
        units: root.service ? root.service.settings.units : "c"
        active: popup.visible && visible
      }
      WallpaperTab {
        id: wallpaperTab
        selected: root.sel
        width: parent.width
        visible: root.tab === "wallpaper"
        service: root.service
        active: popup.visible && visible
      }

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)
      visible: root.tab === "home"

      // Quick switches, lit while on.
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(4)
        visible: !!root.service
        Repeater {
          model: root.service ? [
            { glyph: "\u{F009B}", name: "toggleDnd", on: root.service.toggles.dnd, act: "toggleDnd" },
            { glyph: "\u{F0594}", name: "toggleNight", on: root.service.toggles.night, act: "toggleNight" },
            { glyph: "\u{F0176}", name: "toggleAwake", on: root.service.toggles.awake, act: "toggleAwake" },
            { glyph: "\u{F044A}", name: "toggleRecord", on: root.service.toggles.recording, act: "toggleRecording" }
          ] : []
          Button {
            required property var modelData
            iconText: modelData.glyph
            text: strings.t(modelData.name)
            foreground: modelData.on ? Commons.Color.accent : Commons.Color.popups.text
            opacity: modelData.on ? 1 : 0.6
            onClicked: root.service.toggles[modelData.act]()
          }
        }
      }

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

      Row {
        width: parent.width
        spacing: Style.space(6)
        readonly property var audio: root.service && root.service.sink ? root.service.sink.audio : null
        visible: !!audio
        Button {
          id: muteButton
          iconText: parent.audio && parent.audio.muted ? "\u{F075F}" : "\u{F057E}"
          foreground: Commons.Color.popups.text
          onClicked: parent.audio.muted = !parent.audio.muted
        }
        PanelSlider {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - muteButton.width - parent.spacing
          bar: root.bar
          maximum: 1
          value: parent.audio ? parent.audio.volume : 0
          onReleased: function(v) { if (parent.audio) parent.audio.volume = v }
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

      Text {
        textFormat: Text.PlainText
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !!root.service && root.service.session.on
        text: root.service ? root.service.sessionLabel + "  ·  " + strings.t("roundN").arg(root.service.session.round) : ""
        color: Commons.Color.popups.text
        opacity: 0.7
        font.family: Style.font.family
        font.pixelSize: Style.font.body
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

      Button {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !root.timing && !!root.service && root.service.session.on
        text: strings.t("startFocus")
        foreground: Commons.Color.accent
        onClicked: root.service.runPhase()
      }
      Button {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !root.timing
        text: strings.t("startPomodoro")
        foreground: Commons.Color.popups.text
        onClicked: root.service.startPomodoro(0, 0, 0)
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
          visible: !!root.service && root.service.session.on
          text: strings.t("skip")
          foreground: Commons.Color.popups.text
          onClicked: root.service.skip()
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
          required property int index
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

            Rectangle {
              z: -1
              anchors.fill: parent
              anchors.margins: -Style.space(3)
              radius: Style.space(4)
              color: Commons.Color.popups.text
              opacity: 0.2
              visible: root.sel === fileRow.index
            }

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

        Rectangle {
          anchors.fill: parent
          color: "transparent"
          border.width: root.sel === (root.service ? root.service.files.length : 0) ? 2 : 0
          border.color: Commons.Color.accent
        }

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
}
