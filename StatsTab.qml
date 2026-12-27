import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "StatsModel.js" as Stats

// Memory, processor, disk, the weather, AI limits, GitHub and screen time.
Column {
  id: root

  property var sampler: null
  property bool active: false
  property string units: "c"
  property double nowMs: Date.now()
  onActiveChanged: if (active) nowMs = Date.now()

  spacing: Style.space(6)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var todayApps: sampler ? sampler.screenLog[sampler.today] : null

  component Line: Text {
    textFormat: Text.PlainText
    width: parent ? parent.width : 0
    elide: Text.ElideRight
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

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
    text: visible ? Stats.weatherGlyph(root.sampler.weather.code) + " " + strings.t("weatherNow").arg(Stats.temp(root.sampler.weather.temp, root.units)).arg(root.sampler.weather.text) : ""
  }
  Line {
    visible: !!root.sampler && !!root.sampler.weather
    opacity: 0.7
    text: visible ? strings.t("weatherMore").arg(Stats.temp(root.sampler.weather.feels, root.units)).arg(root.sampler.weather.humidity).arg(Stats.speed(root.sampler.weather.wind, root.units)).arg(strings.t(root.units === "f" ? "speedMph" : "speedKmh")) : ""
  }
  Repeater {
    model: root.sampler && root.sampler.weather ? root.sampler.weather.days : []
    Line {
      required property var modelData
      text: Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd") + "  " + Stats.weatherGlyph(modelData.code) + "  " + Stats.temp(modelData.high, root.units) + "° / " + Stats.temp(modelData.low, root.units) + "°"
    }
  }

  PanelSeparator { visible: !!root.sampler && !!root.sampler.weather; foreground: Commons.Color.popups.text }

  Repeater {
    model: root.sampler ? root.sampler.agents : []
    Column {
      required property var modelData
      width: root.width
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
