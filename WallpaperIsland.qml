import QtQuick
import Quickshell
import Qt.labs.folderlistmodel
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Click for the theme's backgrounds, right click for the next one.
Item {
  id: root

  required property QtObject bar
  property var service: null
  property bool vertical: false
  property int barSize: 0

  property bool popupOpen: false
  function close() { popupOpen = false }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string home: Quickshell.env("HOME")
  Commons.WatchedFile { id: themeName; path: root.home + "/.local/state/omarchy/current/theme.name" }

  implicitWidth: barSize
  implicitHeight: barSize

  WidgetButton {
    anchors.fill: parent
    bar: root.bar
    text: "󰸉"
    tooltipText: strings.t("wallpaper")
    onPressed: function(button) {
      if (button === Qt.RightButton) Quickshell.execDetached(["omarchy", "theme", "bg", "next"])
      else root.popupOpen = !root.popupOpen
    }
  }

  component Folder: FolderListModel {
    nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
    showDirs: false
  }
  Folder { id: themed; folder: "file://" + root.home + "/.local/state/omarchy/current/theme/backgrounds" }
  Folder { id: own; folder: "file://" + root.home + "/.config/omarchy/backgrounds/" + themeName.text.trim() }

  KeyboardPanel {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    focusTarget: column
    contentWidth: popup.fittedContentWidth(Style.space(360))
    contentHeight: popup.fittedContentHeight(column.implicitHeight, Style.space(420))

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)
      focus: true
      Keys.onEscapePressed: root.close()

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
            width: (column.width - Style.space(12)) / 3
            height: width * 9 / 16
            source: popup.visible ? file : ""
            sourceSize.width: 240
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                var path = (parent.mine ? own.get(parent.index - themed.count, "filePath") : themed.get(parent.index, "filePath"))
                if (path) Quickshell.execDetached(["omarchy", "theme", "bg", "set", path])
              }
            }
          }
        }
      }

      Button {
        text: strings.t(root.service && root.service.tintOn ? "tintOff" : "tintOn")
        foreground: Commons.Color.popups.text
        onClicked: root.service.setTint(!root.service.tintOn)
      }
    }
  }
}
