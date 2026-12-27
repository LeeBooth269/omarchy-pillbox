import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "StatsModel.js" as Stats

// Memory, processor, disk, GitHub and screen time, each in its own capsule.
Item {
  id: root

  required property QtObject bar
  property var sampler: null
  property bool vertical: false
  property int barSize: 0

  property bool popupOpen: false
  function close() { popupOpen = false }

  property var service: null
  property double nowMs: Date.now()
  onPopupOpenChanged: if (popupOpen) nowMs = Date.now()
  Connections {
    target: root.service
    function onStatsRequested() {
      var screen = root.QsWindow.window ? root.QsWindow.window.screen : null
      var focused = Hyprland.focusedMonitor
      if (!screen || !focused || screen.name === focused.name) root.popupOpen = !root.popupOpen
    }
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var todayApps: sampler ? sampler.screenLog[sampler.today] : null
  readonly property var entries: {
    var s = sampler
    if (!s) return []
    var list = []
    if (s.weather) list.push({ glyph: Stats.weatherGlyph(s.weather.code), text: s.weather.temp + "°" })
    if (s.agents.length) list.push({ glyph: "\u{F06A9}", text: Math.round(100 * s.agents[0].peak) + "%" })
    if (s.memory) list.push({ glyph: "󰍛", text: Math.round(100 * s.memory.used / s.memory.total) + "%" })
    list.push({ glyph: "󰻠", text: s.cpu + "%" })
    if (s.disk) list.push({ glyph: "󰋊", text: s.disk.percent + "%" })
    if (s.github) list.push({ glyph: "󰊤", text: String(s.github.days[s.github.days.length - 1].count) })
    list.push({ glyph: "󰔟", text: Stats.duration(Stats.total(todayApps)) })
    return list
  }

  // The sampler rests while no bar shows the islands.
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

  implicitWidth: vertical ? barSize : row.width
  implicitHeight: vertical ? row.height : barSize

  Grid {
    id: row
    anchors.centerIn: parent
    columns: root.vertical ? 1 : root.entries.length || 1
    spacing: Style.space(4)

    Repeater {
      model: root.entries.length

      Rectangle {
        required property int index
        readonly property var entry: root.entries[index] || ({ glyph: "", text: "" })
        width: root.vertical ? root.barSize - Style.space(6) : content.width + Style.space(14)
        height: root.barSize - Style.space(6)
        radius: height / 2
        color: Style.normalFillFor(root.bar.barForeground, Commons.Color.accent)

        Row {
          id: content
          anchors.centerIn: parent
          spacing: Style.space(4)
          Text {
            textFormat: Text.PlainText
            text: entry.glyph
            color: root.bar.barForeground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.body
          }
          Text {
            textFormat: Text.PlainText
            visible: !root.vertical
            text: entry.text
            color: root.bar.barForeground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.body
          }
        }
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.popupOpen = !root.popupOpen
  }

  component Line: Text {
    textFormat: Text.PlainText
    width: parent ? parent.width : 0
    elide: Text.ElideRight
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  KeyboardPanel {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    focusTarget: column
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)
      focus: true
      Keys.onEscapePressed: root.close()

      Line {
        visible: !!root.sampler && !!root.sampler.memory
        text: visible ? strings.t("memory").arg(Stats.gib(root.sampler.memory.used)).arg(Stats.gib(root.sampler.memory.total)) : ""
      }
      Line { text: strings.t("cpu").arg(root.sampler ? root.sampler.cpu : 0) }
      Line {
        visible: !!root.sampler && !!root.sampler.disk
        text: visible ? strings.t("disk").arg(Stats.gib(root.sampler.disk.free)).arg(Stats.gib(root.sampler.disk.size)) : ""
      }

      PanelSeparator { foreground: Commons.Color.popups.text }

      Line {
        font.bold: true
        text: root.sampler && root.sampler.github
          ? strings.t("contributions").arg(root.sampler.github.total) : strings.t("noGithub")
      }
      // Twelve weeks, a column a week.
      Grid {
        rows: 7
        flow: Grid.TopToBottom
        spacing: Style.space(3)
        Repeater {
          model: root.sampler && root.sampler.github ? root.sampler.github.days : []
          Rectangle {
            required property var modelData
            width: Style.space(12)
            height: width
            radius: Style.space(3)
            color: modelData.count === 0 ? Util.alpha(Commons.Color.popups.text, 0.1)
              : Util.alpha(Commons.Color.accent, Math.min(1, 0.35 + modelData.count * 0.13))
          }
        }
      }

      PanelSeparator { foreground: Commons.Color.popups.text }

      Line {
        visible: !!root.sampler && !!root.sampler.weather
        font.bold: true
        text: visible ? Stats.weatherGlyph(root.sampler.weather.code) + " " + strings.t("weatherNow").arg(root.sampler.weather.temp).arg(root.sampler.weather.text) : ""
      }
      Line {
        visible: !!root.sampler && !!root.sampler.weather
        opacity: 0.7
        text: visible ? strings.t("weatherMore").arg(root.sampler.weather.feels).arg(root.sampler.weather.humidity).arg(root.sampler.weather.wind) : ""
      }
      Repeater {
        model: root.sampler && root.sampler.weather ? root.sampler.weather.days : []
        Line {
          required property var modelData
          text: Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd") + "  " + Stats.weatherGlyph(modelData.code) + "  " + modelData.high + "° / " + modelData.low + "°"
        }
      }

      PanelSeparator { visible: !!root.sampler && !!root.sampler.weather; foreground: Commons.Color.popups.text }

      Repeater {
        model: root.sampler ? root.sampler.agents : []
        Column {
          required property var modelData
          width: column.width
          Line { font.bold: true; text: modelData.name + (modelData.tokens ? "  ·  " + strings.t("tokensToday").arg(Stats.tokens(modelData.tokens)) : "") }
          Repeater {
            model: modelData.limits
            Line {
              required property var modelData
              opacity: 0.85
              text: modelData.title + ": " + Math.round(modelData.percent * 100) + "%" + (modelData.resetsAt && modelData.percent > 0 ? "  ·  " + strings.t("resets").arg(Stats.until(modelData.resetsAt, root.nowMs)) : "")
            }
          }
        }
      }
      Line { visible: !!root.sampler && root.sampler.agents.length === 0; opacity: 0.7; text: strings.t("noAgents") }

      PanelSeparator { foreground: Commons.Color.popups.text }

      Line { font.bold: true; text: strings.t("screenToday").arg(Stats.duration(Stats.total(root.todayApps))) }
      Repeater {
        model: Stats.top(root.todayApps, 5)
        Line {
          required property var modelData
          text: Stats.duration(modelData.seconds) + "  ·  " + modelData.app
        }
      }
      Line {
        opacity: 0.7
        text: {
          var log = root.sampler ? root.sampler.screenLog : ({})
          var sum = Object.keys(log).reduce(function(a, k) { return a + Stats.total(log[k]) }, 0)
          return strings.t("screenWeek").arg(Stats.duration(sum))
        }
      }
    }
  }
}
