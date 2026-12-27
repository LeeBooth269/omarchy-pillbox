import QtQuick
import Quickshell
import Qt.labs.folderlistmodel
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The theme's backgrounds, and your own for it: click one to use it.
Column {
  id: root

  property var service: null
  property bool active: false

  spacing: Style.space(8)

  // Up and Down highlight a background; Enter uses it.
  property int selected: -1
  readonly property int count: themed.count + own.count
  function pathAt(i) { return i >= themed.count ? own.get(i - themed.count, "filePath") : themed.get(i, "filePath") }
  function use(path) { if (path) Quickshell.execDetached(["omarchy", "theme", "bg", "set", path]) }
  function choose() { if (selected >= 0 && selected < count) use(pathAt(selected)) }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string home: Quickshell.env("HOME")
  Commons.WatchedFile { id: themeName; path: root.home + "/.local/state/omarchy/current/theme.name" }

  component Folder: FolderListModel {
    nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
    showDirs: false
  }
  Folder { id: themed; folder: "file://" + root.home + "/.local/state/omarchy/current/theme/backgrounds" }
  Folder { id: own; folder: "file://" + root.home + "/.config/omarchy/backgrounds/" + themeName.text.trim() }

  Grid {
    columns: 3
    spacing: Style.space(6)
    Repeater {
      // FolderListModel rows, the theme's own first.
      model: themed.count + own.count
      Image {
        required property int index
        readonly property bool mine: index >= themed.count
        readonly property url file: (mine ? own.get(index - themed.count, "fileUrl") : themed.get(index, "fileUrl")) || ""
        width: (root.width - Style.space(12)) / 3
        height: width * 9 / 16
        source: root.active ? file : ""
        sourceSize.width: 240
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        Rectangle {
          anchors.fill: parent
          color: "transparent"
          border.width: root.selected === parent.index ? 3 : 0
          border.color: Commons.Color.accent
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.use(root.pathAt(parent.index))
        }
      }
    }
  }

  Row {
    spacing: Style.space(6)
    Button {
      text: strings.t("nextWallpaper")
      foreground: Commons.Color.popups.text
      onClicked: Quickshell.execDetached(["omarchy", "theme", "bg", "next"])
    }
    Button {
      text: strings.t(root.service && root.service.tintOn ? "tintOff" : "tintOn")
      foreground: Commons.Color.popups.text
      onClicked: root.service.setTint(!root.service.tintOn)
    }
  }
}
