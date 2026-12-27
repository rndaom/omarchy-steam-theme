import QtQuick
import Quickshell
import qs.Commons

// Starts the theming, and runs it again for what the watcher it leaves behind
// can't see: a change of the corners or the font. Theme switches, Steam's
// updates and turning the plugin off reach the watcher by themselves.
Item {
  readonly property string look: Style.cornerRadius + " " + Style.font.family
  onLookChanged: settle.restart()
  Component.onCompleted: settle.restart()

  Updater {}

  Timer {
    id: settle
    interval: 500
    onTriggered: Quickshell.execDetached([Qt.resolvedUrl("steam-theme").toString().replace("file://", ""), "start"])
  }
}
