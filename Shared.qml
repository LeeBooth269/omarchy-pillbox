pragma Singleton
import QtQuick

// The pill's own widget and service find each other here. A replacement bar,
// such as the islands bar, gives widgets no way to look a service up.
QtObject {
  property var service: null
}
