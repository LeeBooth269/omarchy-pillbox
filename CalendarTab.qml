import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "CalendarModel.js" as Cal

// A month, Monday first, with a dot on days that have something. Click a day for its events.
// Events are your own and those of the calendars listed in ~/.config/omarchy-pillbox/calendars.
Column {
  id: root

  property var service: null
  property bool active: false
  signal closeRequested()

  spacing: Style.space(6)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var today: new Date()
  property int year: today.getFullYear()
  property int month: today.getMonth()
  property string picked: Cal.key(today)

  readonly property var cells: Cal.grid(year, month)
  readonly property var days: Cal.byDay((service ? service.monthEvents : []).concat(service ? service.myEvents : []))
  readonly property var dayEvents: days[picked] || []

  function shift(by) {
    var next = Cal.shiftMonth(year, month, by)
    year = next.year
    month = next.month
  }
  function goToday() { year = today.getFullYear(); month = today.getMonth(); picked = Cal.key(new Date()) }
  function refresh() { if (service) service.loadMonth(year, month) }
  onYearChanged: if (active) refresh()
  onMonthChanged: if (active) refresh()
  onActiveChanged: if (active) { goToday(); refresh() }

  Row {
    width: root.width
    spacing: Style.space(6)
    Button { iconText: "󰅁"; foreground: Commons.Color.popups.text; onClicked: root.shift(-1) }
    Text {
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - parent.spacing * 3 - todayButton.width - 2 * Style.space(30)
      horizontalAlignment: Text.AlignHCenter
      text: Qt.locale(Commons.I18n.formatLocale).monthName(root.month) + " " + root.year
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }
    Button { iconText: "󰅂"; foreground: Commons.Color.popups.text; onClicked: root.shift(1) }
    Button { id: todayButton; text: strings.t("thisMonth"); foreground: Commons.Color.popups.text; onClicked: root.goToday() }
  }

  Grid {
    columns: 7
    spacing: Style.space(3)
    readonly property real cell: (root.width - 6 * spacing) / 7

    Repeater {
      model: 7
      Text {
        required property int index
        width: parent.cell
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        text: Qt.locale(Commons.I18n.formatLocale).dayName((index + 1) % 7, Locale.ShortFormat).slice(0, 2)
        color: Commons.Color.popups.text
        opacity: 0.5
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
    Repeater {
      model: root.cells
      Item {
        id: cell
        required property var modelData
        readonly property bool isToday: modelData.key === Cal.key(root.today)
        readonly property bool isPicked: modelData.key === root.picked
        width: parent.cell
        height: Style.space(34)

        Rectangle {
          anchors.fill: parent
          radius: Style.space(6)
          color: cell.isPicked ? Commons.Color.accent : Commons.Color.popups.text
          opacity: cell.isPicked ? 0.35 : area.containsMouse ? 0.14 : 0.05
          border.width: cell.isToday ? 1 : 0
          border.color: Commons.Color.accent
        }
        Text {
          textFormat: Text.PlainText
          anchors.horizontalCenter: parent.horizontalCenter
          y: Style.space(4)
          text: cell.modelData.day
          color: Commons.Color.popups.text
          opacity: cell.modelData.inMonth ? 1 : 0.35
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: cell.isToday
        }
        Rectangle {
          visible: !!root.days[cell.modelData.key]
          anchors.horizontalCenter: parent.horizontalCenter
          y: parent.height - Style.space(9)
          width: Style.space(5)
          height: width
          radius: width / 2
          color: Commons.Color.accent
        }
        MouseArea {
          id: area
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.picked = cell.modelData.key
        }
      }
    }
  }

  PanelSeparator { foreground: Commons.Color.popups.text }

  Text {
    textFormat: Text.PlainText
    visible: root.dayEvents.length === 0
    text: strings.t("noEventsDay")
    color: Commons.Color.popups.text
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  Repeater {
    model: root.dayEvents
    Text {
      required property var modelData
      textFormat: Text.PlainText
      width: root.width
      elide: Text.ElideRight
      text: (modelData.allDay ? "" : Qt.formatTime(new Date(modelData.start * 1000), "HH:mm") + "  ") + modelData.title
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }
}
