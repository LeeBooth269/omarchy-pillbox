pragma Singleton
import QtQuick

// The pill's own widget and service find each other here. A replacement bar,
// such as the islands bar, gives widgets no way to look a service up.
QtObject {
  property var service: null
  // Where the pill is on its screen, for things that fly to it.
  property real pillX: 0
  property real pillY: 14
  // Set when the panel is opened to type into it.
  property bool wantInput: false
}
