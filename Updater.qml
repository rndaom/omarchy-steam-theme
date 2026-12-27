import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons

// Steam draws its updater and its startup splash itself, with the colors built
// in, before there is a page to restyle. So the window is left alone, and a live
// picture of it in the theme's colors is laid over it. Clicks go through to the
// window underneath.
Item {
  id: root

  // The client's other windows share its class and title, but belong to
  // steamwebhelper.
  readonly property var candidate: Hyprland.toplevels.values.find(toplevel =>
    /^Steam($| - )/.test(toplevel.title) && toplevel.lastIpcObject.class === "steam" && toplevel.lastIpcObject.floating) ?? null
  readonly property var updater: owner.text().trim() === "steam" ? candidate : null
  readonly property var box: updater?.lastIpcObject ?? null
  readonly property var monitor: updater?.monitor ?? null

  // Another window on top of it would end up under the picture.
  readonly property bool covered: !!box && Hyprland.toplevels.values.some(toplevel => {
    const other = toplevel.lastIpcObject
    return toplevel !== updater && other.at && other.workspace.id === box.workspace.id && other.focusHistoryID < box.focusHistoryID
      && (other.floating || other.fullscreen > 0)
      && other.at[0] < box.at[0] + box.size[0] && other.at[0] + other.size[0] > box.at[0]
      && other.at[1] < box.at[1] + box.size[1] && other.at[1] + other.size[1] > box.at[1]
  })

  FileView {
    id: owner
    path: root.candidate ? `/proc/${root.candidate.lastIpcObject.pid}/comm` : ""
    blockLoading: true
    printErrors: false
  }

  // A new window has no class or place yet.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "openwindow" && /,steam,/.test(event.data)) Hyprland.refreshToplevels()
    }
  }

  // Hyprland says nothing while a window is dragged. Runs only while one of the two is open.
  Timer {
    interval: 50
    repeat: true
    running: root.updater !== null
    onTriggered: Hyprland.refreshToplevels()
  }

  LazyLoader {
    active: root.updater !== null && root.monitor !== null

    PanelWindow {
      screen: Quickshell.screens.find(screen => screen.name === root.monitor?.name) ?? null
      visible: root.box !== null && root.monitor?.activeWorkspace?.id === root.box.workspace.id && !root.covered
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      mask: Region {}
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "omarchy-steam-updater"
      anchors { top: true; left: true }
      margins {
        left: root.box ? root.box.at[0] - root.monitor.x : 0
        top: root.box ? root.box.at[1] - root.monitor.y : 0
      }
      implicitWidth: root.box?.size[0] ?? 1
      implicitHeight: root.box?.size[1] ?? 1

      ScreencopyView {
        id: view
        anchors.fill: parent
        captureSource: root.updater?.wayland ?? null
        live: true
        visible: false
      }

      ShaderEffectSource {
        id: picture
        sourceItem: view
        live: true
      }

      ShaderEffect {
        anchors.fill: parent
        visible: view.hasContent
        property var source: picture
        property color background: Commons.Color.background
        property color foreground: Commons.Color.foreground
        property color accent: Commons.Color.accent
        fragmentShader: Qt.resolvedUrl("updater.frag.qsb")
      }
    }
  }
}
