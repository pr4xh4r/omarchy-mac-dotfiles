import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "pr4xh4r.workspaces"

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      if (values[i].id === id) return values[i]
    }
    return null
  }

  function workspaceIds() {
    var ids = [1, 2, 3, 4, 5]
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id > 0 && id <= 10 && ids.indexOf(id) === -1) ids.push(id)
    }
    ids.sort(function(left, right) { return left - right })
    return ids
  }

  function focusWorkspace(id) {
    if (!root.bar) return
    root.bar.run("hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ workspace = \"" + id + "\" })"))
  }

  readonly property real trailingGap: root.vertical ? 0 : Style.spaceReal(2)
  readonly property color fgColor: root.bar ? root.bar.barForeground : Color.foreground

  implicitWidth: grid.implicitWidth + trailingGap + Style.space(6)
  implicitHeight: grid.implicitHeight

  GridLayout {
    id: grid
    anchors.centerIn: parent
    columns: root.vertical ? 1 : root.workspaceIds().length
    columnSpacing: root.vertical ? 0 : Style.space(5)
    rowSpacing: root.vertical ? Style.space(5) : 0

    Repeater {
      model: root.workspaceIds()

      Item {
        id: wsSlot
        required property int modelData

        readonly property var workspace: root.workspaceById(modelData)
        readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0
        readonly property bool focused: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData
        readonly property bool hovered: wsMouse.containsMouse

        readonly property real dotLength: focused ? Style.space(16) : (occupied ? Style.space(6) : Style.space(4))
        readonly property real dotThickness: focused ? Style.space(6) : (occupied ? Style.space(6) : Style.space(4))

        implicitWidth: root.vertical ? root.barSize : dotLength + Style.space(4)
        implicitHeight: root.vertical ? dotLength + Style.space(4) : root.barSize

        Behavior on implicitWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on implicitHeight { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Rectangle {
          anchors.centerIn: parent
          width: root.vertical ? wsSlot.dotThickness : wsSlot.dotLength
          height: root.vertical ? wsSlot.dotLength : wsSlot.dotThickness
          radius: Math.min(width, height) / 2
          color: root.fgColor
          opacity: wsSlot.focused ? 0.95 : (wsSlot.hovered ? 0.80 : (wsSlot.occupied ? 0.65 : 0.25))

          Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
          Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
          Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        MouseArea {
          id: wsMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.focusWorkspace(wsSlot.modelData)
          onEntered: if (root.bar) root.bar.showTooltip(wsSlot, "Workspace " + (wsSlot.modelData === 10 ? "0" : wsSlot.modelData))
          onExited: if (root.bar) root.bar.hideTooltip(wsSlot)
        }
      }
    }
  }
}
