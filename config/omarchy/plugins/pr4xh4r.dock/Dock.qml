import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

Item {
  id: root
  visible: false

  // Injected by omarchy-shell service loader
  property string omarchyPath: ""
  property var shell: null
  property var manifest: null
  property var barWidgetRegistry: null
  property var pluginRegistry: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string pinnedFilePath: home + "/.cache/nwg-dock-pinned"

  property var pinnedIds: ["brave-browser", "org.gnome.Nautilus", "foot", "com.microsoft.VSCode", "obsidian"]
  property bool forceVisible: false
  property int desktopRevision: 0

  // Dock geometry & animation constants
  readonly property int baseIconSize: 44
  readonly property int maxIconSize: 66
  readonly property int slotPadding: 8
  readonly property int pillPadX: 10
  readonly property int pillPadY: 6
  readonly property int hoverRadius: 118

  function shellQuote(value) {
    return "'" + String(value || "").replace(/'/g, "'\\''") + "'"
  }

  function canonicalId(raw) {
    var s = String(raw || "").trim()
    if (s.slice(-8) === ".desktop") s = s.slice(0, -8)
    return s
  }

  function normalizeKey(raw) {
    return canonicalId(raw).toLowerCase()
  }

  function loadPinned(text) {
    var lines = String(text || "").split(/\r?\n/)
    var next = []
    for (var i = 0; i < lines.length; i++) {
      var id = canonicalId(lines[i])
      if (id.length > 0 && next.indexOf(id) === -1) next.push(id)
    }
    if (next.length > 0) root.pinnedIds = next
  }

  function savePinned(list) {
    root.pinnedIds = list
    pinnedFile.setText(list.join("\n") + "\n")
  }

  function togglePin(appKey, desktopId) {
    var targetId = canonicalId(desktopId || appKey)
    if (!targetId) return
    var next = []
    var removed = false
    var targetNorm = normalizeKey(targetId)
    for (var i = 0; i < root.pinnedIds.length; i++) {
      if (normalizeKey(root.pinnedIds[i]) === targetNorm) {
        removed = true
      } else {
        next.push(root.pinnedIds[i])
      }
    }
    if (!removed) next.push(targetId)
    savePinned(next)
  }

  FileView {
    id: pinnedFile
    path: root.pinnedFilePath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.loadPinned(text())
    onFileChanged: reload()
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { root.desktopRevision++ }
  }

  function findDesktopEntry(appKey) {
    var rev = root.desktopRevision
    var key = normalizeKey(appKey)
    if (!key) return null
    var entries = DesktopEntries.applications.values || []
    var i, entry, eid, eclass, ename

    for (i = 0; i < entries.length; i++) {
      entry = entries[i]
      eid = normalizeKey(entry.id)
      if (eid === key) return entry
    }
    var shortKey = key.indexOf(".") !== -1 ? key.split(".").pop() : key
    for (i = 0; i < entries.length; i++) {
      entry = entries[i]
      eclass = normalizeKey(entry.startupWMClass || "")
      if (eclass && (eclass === key || eclass === shortKey)) return entry
    }
    for (i = 0; i < entries.length; i++) {
      entry = entries[i]
      eid = normalizeKey(entry.id)
      var eidShort = eid.indexOf(".") !== -1 ? eid.split(".").pop() : eid
      if (eidShort === shortKey) return entry
    }
    for (i = 0; i < entries.length; i++) {
      entry = entries[i]
      ename = normalizeKey(entry.name || "")
      if (ename === key || ename === shortKey) return entry
    }
    return null
  }

  function resolveIconUrl(iconName, fallbackId) {
    var candidates = []
    if (iconName) candidates.push(String(iconName))
    if (fallbackId) {
      candidates.push(String(fallbackId))
      var low = normalizeKey(fallbackId)
      candidates.push(low)
      if (low.indexOf(".") !== -1) candidates.push(low.split(".").pop())
    }
    for (var i = 0; i < candidates.length; i++) {
      var c = candidates[i]
      if (!c) continue
      if (c.indexOf("file://") === 0 || c.indexOf("image://") === 0) return c
      if (c.charAt(0) === "/") return "file://" + c
      var resolved = Quickshell.iconPath(c, true)
      if (resolved && resolved.length > 0) return resolved
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  function prettyAppName(entry, appId) {
    if (entry && entry.name) return String(entry.name)
    var s = canonicalId(appId)
    if (s.indexOf(".") !== -1) s = s.split(".").pop()
    if (!s) return "App"
    return s.charAt(0).toUpperCase() + s.slice(1)
  }

  function matchKeyForToplevel(tl) {
    var raw = normalizeKey(tl ? (tl.appId || "") : "")
    if (!raw) return ""
    var aliases = {
      "code-url-handler": "com.microsoft.vscode",
      "code": "com.microsoft.vscode",
      "vscode": "com.microsoft.vscode",
      "nautilus": "org.gnome.nautilus",
      "brave": "brave-browser",
      "chromium": "chromium",
      "google-chrome": "google-chrome",
      "footclient": "foot"
    }
    return aliases[raw] || raw
  }

  readonly property var dockLayout: {
    var rev = root.desktopRevision
    var toplevels = ToplevelManager.toplevels ? (ToplevelManager.toplevels.values || []) : []
    var activeTop = ToplevelManager.activeToplevel

    var runningByKey = ({})
    var runningOrder = []
    for (var i = 0; i < toplevels.length; i++) {
      var tl = toplevels[i]
      var k = matchKeyForToplevel(tl)
      if (!k) continue
      if (!runningByKey[k]) {
        runningByKey[k] = []
        runningOrder.push(k)
      }
      runningByKey[k].push(tl)
    }

    function matchesKey(pinnedId, runningKey) {
      var p = normalizeKey(pinnedId)
      if (p === runningKey) return true
      var pShort = p.indexOf(".") !== -1 ? p.split(".").pop() : p
      var rShort = runningKey.indexOf(".") !== -1 ? runningKey.split(".").pop() : runningKey
      return pShort === rShort
    }

    var items = []
    items.push({
      kind: "launcher",
      key: "__launchpad__",
      desktopId: "",
      label: "Applications",
      iconSource: resolveIconUrl("view-app-grid", "start-here"),
      pinned: true,
      running: false,
      focused: false,
      toplevels: []
    })

    items.push({ kind: "divider", key: "__div1__" })

    var consumedKeys = ({})

    for (var p = 0; p < root.pinnedIds.length; p++) {
      var pid = root.pinnedIds[p]
      var entry = findDesktopEntry(pid)
      var matchedTops = []
      var isFocused = false

      for (var r = 0; r < runningOrder.length; r++) {
        var rKey = runningOrder[r]
        if (matchesKey(pid, rKey)) {
          consumedKeys[rKey] = true
          var list = runningByKey[rKey]
          for (var t = 0; t < list.length; t++) {
            matchedTops.push(list[t])
            if (list[t] === activeTop || list[t].activated) isFocused = true
          }
        }
      }

      items.push({
        kind: "app",
        key: "pin:" + normalizeKey(pid),
        desktopId: entry ? canonicalId(entry.id) : pid,
        label: prettyAppName(entry, pid),
        iconSource: resolveIconUrl(entry ? entry.icon : "", pid),
        pinned: true,
        running: matchedTops.length > 0,
        focused: isFocused,
        toplevels: matchedTops
      })
    }

    var unpinnedItems = []
    for (var u = 0; u < runningOrder.length; u++) {
      var uKey = runningOrder[u]
      if (consumedKeys[uKey]) continue
      var uList = runningByKey[uKey]
      var uEntry = findDesktopEntry(uKey)
      var uFocused = false
      for (var ut = 0; ut < uList.length; ut++) {
        if (uList[ut] === activeTop || uList[ut].activated) uFocused = true
      }
      unpinnedItems.push({
        kind: "app",
        key: "run:" + uKey,
        desktopId: uEntry ? canonicalId(uEntry.id) : uKey,
        label: prettyAppName(uEntry, uKey),
        iconSource: resolveIconUrl(uEntry ? uEntry.icon : "", uKey),
        pinned: false,
        running: true,
        focused: uFocused,
        toplevels: uList
      })
    }

    if (unpinnedItems.length > 0) {
      items.push({ kind: "divider", key: "__div2__" })
      for (var ui = 0; ui < unpinnedItems.length; ui++) items.push(unpinnedItems[ui])
    }

    var xCursor = 0
    for (var ix = 0; ix < items.length; ix++) {
      var it = items[ix]
      if (it.kind === "divider") {
        it.restWidth = 11
        it.restCenterX = xCursor + 5.5
      } else {
        it.restWidth = root.baseIconSize + root.slotPadding
        it.restCenterX = xCursor + it.restWidth / 2
      }
      xCursor += it.restWidth
    }

    return { items: items, restTotalWidth: Math.max(1, xCursor) }
  }

  function launchApp(desktopId) {
    var id = canonicalId(desktopId)
    if (!id) return
    Quickshell.execDetached([
      "bash", "-lc",
      "uwsm-app -- gtk-launch " + shellQuote(id + ".desktop")
    ])
  }

  function openAppsMenu() {
    Quickshell.execDetached(["bash", "-lc", "omarchy-menu toggle apps"])
  }

  IpcHandler {
    target: "pr4xh4r.dock"
    function toggle() { root.forceVisible = !root.forceVisible }
    function show() { root.forceVisible = true }
    function hide() { root.forceVisible = false }
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      PanelWindow {
        id: dockWindow
        required property var modelData
        screen: modelData

        visible: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "pr4xh4r-dock"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
          bottom: true
          left: true
          right: true
        }
        implicitHeight: 118

        property bool pointerInHotspot: hotspotHover.hovered
        property bool pointerInDock: dockHover.hovered
        property bool dockShown: root.forceVisible || pointerInHotspot || pointerInDock || holdOpenTimer.running

        onPointerInHotspotChanged: {
          if (pointerInHotspot) holdOpenTimer.restart()
        }
        onPointerInDockChanged: {
          if (!pointerInDock && !pointerInHotspot && !root.forceVisible)
            holdOpenTimer.restart()
        }

        Timer {
          id: holdOpenTimer
          interval: 260
          repeat: false
        }

        mask: Region {
          item: dockWindow.dockShown ? dockHitArea : hotspotStrip
        }

        Item {
          id: hotspotStrip
          anchors.bottom: parent.bottom
          anchors.horizontalCenter: parent.horizontalCenter
          width: Math.max(380, dockPill.width + 48)
          height: 6

          HoverHandler {
            id: hotspotHover
          }
        }

        Item {
          id: dockHitArea
          anchors.bottom: parent.bottom
          anchors.horizontalCenter: parent.horizontalCenter
          width: dockPill.width + 28
          height: 108

          HoverHandler {
            id: dockHover
          }

          Item {
            id: slideContainer
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            width: dockPill.width
            height: dockPill.height

            transform: Translate {
              y: dockWindow.dockShown ? 0 : 98
              Behavior on y {
                NumberAnimation {
                  duration: 210
                  easing.type: Easing.OutCubic
                }
              }
            }

            Rectangle {
              id: dockPill
              anchors.bottom: parent.bottom
              anchors.horizontalCenter: parent.horizontalCenter
              width: iconsRow.width + root.pillPadX * 2
              height: root.baseIconSize + root.pillPadY * 2 + 8
              radius: 22
              color: Qt.rgba(0.075, 0.090, 0.133, 0.56)
              border.width: 1
              border.color: Qt.rgba(1, 1, 1, 0.25)

              Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 1
                height: 1
                radius: 1
                color: Qt.rgba(1, 1, 1, 0.28)
              }
            }

            Row {
              id: iconsRow
              anchors.bottom: dockPill.bottom
              anchors.bottomMargin: root.pillPadY + 4
              anchors.horizontalCenter: dockPill.horizontalCenter
              spacing: 0

              property real normPointerX: -1

              HoverHandler {
                id: rowHover
                onHoveredChanged: {
                  if (!hovered) iconsRow.normPointerX = -1
                  else iconsRow.normPointerX = (point.position.x / Math.max(1, iconsRow.width)) * root.dockLayout.restTotalWidth
                }
                onPointChanged: {
                  if (hovered)
                    iconsRow.normPointerX = (point.position.x / Math.max(1, iconsRow.width)) * root.dockLayout.restTotalWidth
                }
              }

              Repeater {
                model: root.dockLayout.items

                delegate: Item {
                  id: slot
                  required property var modelData
                  required property int index

                  readonly property bool isDivider: modelData.kind === "divider"
                  readonly property bool isHovered: !isDivider && itemMouse.containsMouse

                  readonly property real magFactor: {
                    if (isDivider || iconsRow.normPointerX < 0) return 0
                    var dx = Math.abs(iconsRow.normPointerX - modelData.restCenterX)
                    if (dx >= root.hoverRadius) return 0
                    return 0.5 * (1.0 + Math.cos(Math.PI * dx / root.hoverRadius))
                  }

                  readonly property real targetIconSize: isDivider
                    ? 0
                    : root.baseIconSize + (root.maxIconSize - root.baseIconSize) * magFactor

                  property real animIconSize: root.baseIconSize
                  onTargetIconSizeChanged: animIconSize = targetIconSize
                  Component.onCompleted: animIconSize = targetIconSize

                  Behavior on animIconSize {
                    NumberAnimation { duration: 85; easing.type: Easing.OutCubic }
                  }

                  width: isDivider ? 11 : (animIconSize + root.slotPadding)
                  height: root.baseIconSize + 4

                  property real bounceOffset: 0

                  SequentialAnimation {
                    id: launchBounce
                    NumberAnimation { target: slot; property: "bounceOffset"; to: -16; duration: 130; easing.type: Easing.OutQuad }
                    NumberAnimation { target: slot; property: "bounceOffset"; to: 0;   duration: 130; easing.type: Easing.InQuad }
                    NumberAnimation { target: slot; property: "bounceOffset"; to: -8;  duration: 105; easing.type: Easing.OutQuad }
                    NumberAnimation { target: slot; property: "bounceOffset"; to: 0;   duration: 105; easing.type: Easing.InQuad }
                    NumberAnimation { target: slot; property: "bounceOffset"; to: -3;  duration: 75;  easing.type: Easing.OutQuad }
                    NumberAnimation { target: slot; property: "bounceOffset"; to: 0;   duration: 75;  easing.type: Easing.InQuad }
                  }

                  Rectangle {
                    visible: slot.isDivider
                    anchors.centerIn: parent
                    width: 1
                    height: 28
                    radius: 1
                    color: Qt.rgba(1, 1, 1, 0.24)
                  }

                  Rectangle {
                    visible: !slot.isDivider && slot.isHovered
                    anchors.bottom: iconWrap.top
                    anchors.bottomMargin: 8
                    anchors.horizontalCenter: iconWrap.horizontalCenter
                    width: tipText.implicitWidth + 18
                    height: tipText.implicitHeight + 8
                    radius: 9
                    color: Qt.rgba(0.08, 0.095, 0.14, 0.88)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.22)

                    Text {
                      id: tipText
                      anchors.centerIn: parent
                      text: slot.modelData.label || ""
                      textFormat: Text.PlainText
                      color: "#f5f5f7"
                      font.family: "Inter"
                      font.pixelSize: 12
                      font.weight: Font.Medium
                    }
                  }

                  Item {
                    id: iconWrap
                    visible: !slot.isDivider
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: slot.animIconSize
                    height: slot.animIconSize

                    transform: Translate {
                      y: slot.bounceOffset - (slot.animIconSize - root.baseIconSize) * 0.22
                    }

                    Image {
                      id: appIcon
                      anchors.fill: parent
                      source: slot.modelData.iconSource || ""
                      fillMode: Image.PreserveAspectFit
                      smooth: true
                      mipmap: true
                      asynchronous: true
                      sourceSize.width: 96
                      sourceSize.height: 96
                    }
                  }

                  Rectangle {
                    visible: !slot.isDivider && slot.modelData.running === true
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: -2
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: slot.modelData.focused ? 12 : 4
                    height: 4
                    radius: 2
                    color: Qt.rgba(1, 1, 1, slot.modelData.focused ? 0.95 : 0.72)

                    Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                  }

                  MouseArea {
                    id: itemMouse
                    visible: !slot.isDivider
                    anchors.fill: parent
                    anchors.topMargin: -24
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor

                    onClicked: function(mouse) {
                      var item = slot.modelData
                      if (item.kind === "launcher") {
                        root.openAppsMenu()
                        return
                      }

                      if (mouse.button === Qt.RightButton) {
                        root.togglePin(item.key, item.desktopId)
                        return
                      }

                      var tops = item.toplevels || []
                      if (mouse.button === Qt.MiddleButton) {
                        if (tops.length > 0 && tops[0]) tops[0].close()
                        return
                      }

                      if (tops.length > 0) {
                        var activeIndex = -1
                        for (var k = 0; k < tops.length; k++) {
                          if (tops[k] && tops[k].activated) {
                            activeIndex = k
                            break
                          }
                        }
                        var nextIndex = activeIndex >= 0 ? (activeIndex + 1) % tops.length : 0
                        if (tops[nextIndex]) tops[nextIndex].activate()
                      } else {
                        launchBounce.restart()
                        root.launchApp(item.desktopId)
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
