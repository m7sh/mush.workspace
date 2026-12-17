import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "WorkspacesModel.js" as Model

BarWidget {
  id: root
  moduleName: "mush.workspaces"

  readonly property int slots: 10

  // Sizing tokens (scaled with Style.spaceReal for DPI / font-size changes)
  readonly property real dotDiameter: Math.max(4, Style.spaceReal(root.setting("dotSize", 7)))
  readonly property real pillLength: Math.max(dotDiameter * 2, Style.spaceReal(root.setting("pillWidth", 24)))
  readonly property real itemSpacing: Math.max(2, Style.spaceReal(root.setting("spacing", 6)))

  // Feature toggles
  readonly property bool showNumbers: root.setting("showNumbers", false) === true
  readonly property bool hideEmpty: root.setting("hideEmptyWorkspaces", false) === true
  readonly property bool dynamicMode: root.setting("dynamic", true) !== false
  readonly property bool showLayoutIcon: root.setting("showLayoutIcon", false) === true
  readonly property bool showSpecial: root.setting("showSpecial", true) !== false
  readonly property bool clickActiveToCycleLayout: root.setting("clickActiveToCycleLayout", false) === true

  property int windowUpdateTrigger: 0
  property real wheelAccumulator: 0
  property bool popupOpen: false
  property bool popupLoaded: false
  property bool _openPending: false

  readonly property bool opened: root.popupOpen

  function open() {
    if (!root.bar) return
    if (popupLoader.item) {
      root.popupOpen = true
      return
    }
    root._openPending = true
    root.popupLoaded = true
    popupLoader.setSource(Qt.resolvedUrl("WorkspacePopup.qml"), { host: root, bar: root.bar })
  }

  function close() {
    root._openPending = false
    root.popupOpen = false
  }

  function togglePopup() {
    if (root.popupOpen) root.close()
    else root.open()
  }

  function refresh() {
    layoutWorkspaceFile.reread()
    layoutDefaultFile.reread()
    monitorsStateFile.reread()
    root.windowUpdateTrigger++
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  // Per-monitor resolution (matches Omarchy's per-monitor workspace blocks)
  readonly property var monitor: {
    const win = root.QsWindow.window
    const screen = win ? win.screen : null
    return screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor
  }
  readonly property string monitorName: root.monitor ? String(root.monitor.name || "") : ""
  readonly property bool monitorFocused: !!(root.monitor && root.monitor.focused)

  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")

  Commons.WatchedFile {
    id: monitorsStateFile
    path: root.stateHome + "/omarchy/monitors/workspaces"
  }

  readonly property var monitorBlocks: Model.parseMonitorBlocks(monitorsStateFile.text)

  readonly property int activeWorkspaceId: root.monitor && root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : -1
  readonly property int focusedWorkspaceId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1

  readonly property int block: {
    const mapped = root.monitorBlocks[root.monitorName]
    if (mapped !== undefined) return mapped
    if (root.activeWorkspaceId > 0) return Model.blockOf(root.activeWorkspaceId, root.slots)
    if (root.focusedWorkspaceId > 0) return Model.blockOf(root.focusedWorkspaceId, root.slots)
    return 0
  }

  // Layout mode tracking (zero-process sync via Omarchy's layout state files)
  Commons.WatchedFile {
    id: layoutWorkspaceFile
    path: root.activeWorkspaceId > 0
      ? (root.stateHome + "/omarchy/workspace-layouts/" + root.activeWorkspaceId + ".lua")
      : ""
  }

  Commons.WatchedFile {
    id: layoutDefaultFile
    path: root.stateHome + "/omarchy/workspace-layouts/default.lua"
  }

  readonly property var activeWorkspaceObj: root.workspaceById(root.activeWorkspaceId)
  readonly property string activeMode: {
    const _t = root.windowUpdateTrigger
    const ipc = root.activeWorkspaceObj ? root.activeWorkspaceObj.lastIpcObject : null
    const tiled = ipc && ipc.tiledLayout ? ipc.tiledLayout : ""
    return Model.parseWorkspaceMode(layoutWorkspaceFile.text, layoutDefaultFile.text, tiled)
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event) return
      const n = String(event.name || "")
      if (n === "configreloaded") {
        root.refresh()
        return
      }
      const switched = n === "workspacev2" && root.monitor !== null && root.monitor.focused
      if (switched || n === "moveworkspacev2" || n === "changeworkspaceid") {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
      }
      if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2" ||
          n === "createworkspace" || n === "createworkspacev2" || n === "destroyworkspace" || n === "destroyworkspacev2" ||
          n === "moveworkspace" || n === "moveworkspacev2" || n === "renameworkspace" || n === "urgent" ||
          n === "focusedmon" || n === "focusedmonv2" || n === "workspace" || n === "workspacev2" ||
          n === "activespecial" || n === "changeworkspaceid") {
        root.windowUpdateTrigger++
      }
    }
  }

  // Color tokens — follows active Omarchy theme
  readonly property color fgColor: root.bar ? root.bar.barForeground : Commons.Color.bar.text
  readonly property color themeAccent: Commons.Color.accent
  readonly property color urgentColor: root.bar ? root.bar.urgent : Commons.Color.urgent

  readonly property color activePillColor: {
    const custom = String(root.setting("activeColor", "") || "")
    if (custom !== "") {
      if (custom === "foreground" || custom === "text" || custom === "white") return root.fgColor
      if (custom === "accent" || custom === "theme") return root.themeAccent
      return custom
    }
    const st = String(root.setting("style", "theme") || "theme")
    if (st === "foreground" || st === "gnome" || st === "white") return root.fgColor
    return root.themeAccent
  }

  readonly property color pillContrastColor: Util.luminance(root.activePillColor) > 0.42 ? "#111317" : "#ffffff"
  readonly property color urgentContrastColor: Util.luminance(root.urgentColor) > 0.42 ? "#111317" : "#ffffff"

  readonly property var activeWorkspaces: {
    const _trigger = root.windowUpdateTrigger
    const values = (Hyprland.workspaces && Hyprland.workspaces.values) ? Hyprland.workspaces.values : []
    return Model.computeVisibleWorkspaceIds({
      workspaces: values,
      monitorName: root.monitorName,
      block: root.block,
      slots: root.slots,
      activeId: root.activeWorkspaceId,
      focusedId: root.focusedWorkspaceId,
      hideEmpty: root.hideEmpty,
      dynamic: root.dynamicMode,
      minWorkspaces: root.setting("minWorkspaces", 2),
      maxWorkspaces: root.setting("maxWorkspaces", 10)
    })
  }

  readonly property var specialWorkspaces: {
    if (!root.showSpecial) return []
    const _trigger = root.windowUpdateTrigger
    const values = (Hyprland.workspaces && Hyprland.workspaces.values) ? Hyprland.workspaces.values : []
    const out = []
    for (let i = 0; i < values.length; i++) {
      const ws = values[i]
      if (!Model.isSpecialWorkspace(ws)) continue
      const count = (ws.toplevels && ws.toplevels.values) ? ws.toplevels.values.length : 0
      if (count > 0 || ws.active) {
        out.push(ws)
      }
    }
    return out
  }

  readonly property bool hasSpecialWindows: root.specialWorkspaces.length > 0
  readonly property bool specialActive: {
    for (let i = 0; i < root.specialWorkspaces.length; i++) {
      if (root.specialWorkspaces[i].active) return true
    }
    return false
  }
  readonly property int specialWindowCount: {
    let total = 0
    for (let i = 0; i < root.specialWorkspaces.length; i++) {
      const ws = root.specialWorkspaces[i]
      total += (ws.toplevels && ws.toplevels.values) ? ws.toplevels.values.length : 0
    }
    return total
  }

  function workspaceById(id) {
    const values = (Hyprland.workspaces && Hyprland.workspaces.values) ? Hyprland.workspaces.values : []
    for (let i = 0; i < values.length; i++) {
      if (values[i] && values[i].id === id) return values[i]
    }
    return null
  }

  function workspaceHasUrgent(wsObj) {
    if (!wsObj) return false
    if (wsObj.urgent) return true
    const toplevels = (wsObj.toplevels && wsObj.toplevels.values) ? wsObj.toplevels.values : []
    for (let i = 0; i < toplevels.length; i++) {
      if (toplevels[i] && toplevels[i].urgent) return true
    }
    return false
  }

  function focusWorkspace(id) {
    const wsId = parseInt(id, 10)
    if (!isFinite(wsId) || wsId <= 0) return
    if (Model.blockOf(wsId, root.slots) === root.block && root.monitorName !== "") {
      Hyprland.dispatch("o.workspaces.focus(" + Model.slotOf(wsId, root.slots) + ", " + Model.luaQuote(root.monitorName) + ")")
    } else {
      Hyprland.dispatch("hl.dsp.focus({ workspace = " + Model.luaQuote(String(wsId)) + " })")
    }
  }

  function moveFocusedWindowToWorkspace(id) {
    const wsId = parseInt(id, 10)
    if (!isFinite(wsId) || wsId <= 0) return
    if (Model.blockOf(wsId, root.slots) === root.block && root.monitorFocused) {
      Hyprland.dispatch("o.workspaces.move_window(" + Model.slotOf(wsId, root.slots) + ", false)")
    } else {
      Hyprland.dispatch("hl.dsp.window.move({ workspace = " + Model.luaQuote(String(wsId)) + ", follow = false })")
    }
  }

  function focusWindow(address) {
    const addr = String(address || "").trim()
    if (!/^(?:0x)?[0-9a-fA-F]+$/.test(addr)) return
    Hyprland.dispatch("hl.dsp.focus({ window = " + Model.luaQuote("address:" + addr) + " })")
  }

  function toggleSpecialWorkspace() {
    let targetName = "scratchpad"
    if (root.specialWorkspaces.length > 0) {
      const raw = String(root.specialWorkspaces[0].name || "")
      if (raw.indexOf("special:") === 0) targetName = raw.slice(8)
      else if (raw === "special") targetName = ""
    }
    if (targetName !== "") {
      Hyprland.dispatch("hl.dsp.workspace.toggle_special(" + Model.luaQuote(targetName) + ")")
    } else {
      Hyprland.dispatch("hl.dsp.workspace.toggle_special()")
    }
  }

  function cycleLayout(targetMode) {
    if (!root.bar) return
    let cmd = "omarchy-hyprland-workspace-layout-toggle"
    const mode = String(targetMode || "")
    if (mode === "dwindle" || mode === "scrolling" || mode === "floating") {
      cmd += " " + Util.shellQuote(mode)
    }
    if (root.monitor && !root.monitor.focused && root.monitorName !== "") {
      cmd = "hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ monitor = " + Model.luaQuote(root.monitorName) + " })") + " >/dev/null && " + cmd
    }
    root.bar.run(cmd)
  }

  function handleWheel(wheel) {
    const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : -wheel.angleDelta.x
    const steps = Util.wheelSteps(root.wheelAccumulator, delta)
    root.wheelAccumulator = steps.remainder
    if (steps.steps === 0) return

    const ids = root.activeWorkspaces
    if (!ids || ids.length === 0) return
    const currentId = root.activeWorkspaceId > 0 ? root.activeWorkspaceId : root.focusedWorkspaceId
    const idx = ids.indexOf(currentId)
    if (idx === -1) {
      root.focusWorkspace(ids[0])
      return
    }
    const target = ids[Util.clamp(idx - steps.steps, 0, ids.length - 1)]
    if (target !== ids[idx]) root.focusWorkspace(target)
  }

  function modeDisplayName(mode) {
    if (mode === "scrolling") return strings.t("layout.scrolling")
    if (mode === "floating") return strings.t("layout.floating")
    return strings.t("layout.dwindle")
  }

  function updateSetting(key, value) {
    const entry = { id: root.moduleName }
    for (let k in root.settings) {
      if (k !== "id") entry[k] = root.settings[k]
    }
    entry[key] = value
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function") {
      root.bar.shell.updateEntryInline(root.moduleName, entry)
    }
  }

  // Click registration with host bar
  property var registeredBar: null
  function syncClickRegistration() {
    if (registeredBar && registeredBar.unregisterClickTarget) registeredBar.unregisterClickTarget(root)
    registeredBar = root.bar
    if (registeredBar && registeredBar.registerClickTarget) registeredBar.registerClickTarget(root)
  }
  onBarChanged: syncClickRegistration()
  Component.onCompleted: syncClickRegistration()
  Component.onDestruction: {
    if (registeredBar && registeredBar.unregisterClickTarget) registeredBar.unregisterClickTarget(root)
    if (root.bar && typeof root.bar.hideTooltip === "function") root.bar.hideTooltip(root)
  }

  Commons.ShellIpc {
    target: "mush.workspaces"

    function refresh(): void { root.broadcast("refresh") }
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.togglePopup() }
  }

  Loader {
    id: popupLoader
    active: root.popupLoaded
    onLoaded: {
      if (item) {
        item.host = root
        item.bar = root.bar
      }
      if (root._openPending) {
        root._openPending = false
        Qt.callLater(function() { root.popupOpen = true })
      }
    }
  }

  readonly property real trailingGap: root.vertical ? 0 : Style.spaceReal(1.5)
  readonly property real verticalTrailingGap: root.vertical ? Style.spaceReal(1.5) : 0

  implicitWidth: root.vertical ? root.barSize : (container.implicitWidth + trailingGap)
  implicitHeight: root.vertical ? (container.implicitHeight + verticalTrailingGap) : root.barSize

  Behavior on implicitWidth {
    NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }
  Behavior on implicitHeight {
    NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  // Ubuntu-style pill container
  Rectangle {
    id: container
    anchors.verticalCenter: root.vertical ? undefined : parent.verticalCenter
    anchors.horizontalCenter: root.vertical ? parent.horizontalCenter : undefined
    anchors.left: root.vertical ? undefined : parent.left
    anchors.top: root.vertical ? parent.top : undefined

    readonly property real pad: Style.spaceReal(12)
    implicitWidth: root.vertical ? root.barSize : (grid.implicitWidth + pad)
    implicitHeight: root.vertical ? (grid.implicitHeight + pad) : root.barSize

    radius: Style.cornerRadius > 0 ? Style.cornerRadius : (Math.min(implicitWidth, implicitHeight) / 2)
    color: (containerMouseArea.containsMouse || root.popupOpen)
      ? Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.08)
      : "transparent"
    border.width: 0

    Behavior on color { ColorAnimation { duration: Style.duration(160) } }
    Behavior on implicitWidth {
      NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    Behavior on implicitHeight {
      NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }

    MouseArea {
      id: containerMouseArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.RightButton
      onClicked: root.togglePopup()
      onWheel: function(wheel) { root.handleWheel(wheel) }
    }

    GridLayout {
      id: grid
      anchors.centerIn: parent
      flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
      columns: root.vertical ? 1 : -1
      rows: root.vertical ? -1 : 1
      columnSpacing: root.vertical ? 0 : root.itemSpacing
      rowSpacing: root.vertical ? root.itemSpacing : 0

      Repeater {
        model: root.activeWorkspaces

        Item {
          id: wsDelegate
          required property int modelData

          readonly property int wsId: modelData
          readonly property var wsObj: root.workspaceById(wsId)
          readonly property int windowCount: {
            const _t = root.windowUpdateTrigger
            return (wsObj && wsObj.toplevels && wsObj.toplevels.values) ? wsObj.toplevels.values.length : 0
          }
          readonly property bool isOccupied: windowCount > 0
          readonly property bool isActiveOnMonitor: root.activeWorkspaceId === wsId
          readonly property bool isFocused: root.focusedWorkspaceId === wsId
          readonly property bool isUrgent: root.workspaceHasUrgent(wsObj)
          readonly property bool isHovered: delegateMouseArea.containsMouse
          readonly property string labelStr: Model.workspaceSlotLabel(wsId, root.block, root.slots)
          readonly property string activeGlyph: root.showLayoutIcon ? Model.modeGlyph(root.activeMode) : labelStr

          Layout.alignment: Qt.AlignCenter
          implicitWidth: root.vertical ? root.dotDiameter : (isActiveOnMonitor ? root.pillLength : root.dotDiameter)
          implicitHeight: root.vertical ? (isActiveOnMonitor ? root.pillLength : root.dotDiameter) : root.dotDiameter

          Behavior on implicitWidth {
            NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
          }
          Behavior on implicitHeight {
            NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
          }

          Rectangle {
            id: shape
            anchors.fill: parent
            radius: Math.min(width, height) / 2
            color: isUrgent ? root.urgentColor : (isActiveOnMonitor ? root.activePillColor : root.fgColor)
            opacity: {
              if (isUrgent) return 1.0
              if (isActiveOnMonitor) return root.monitorFocused ? 1.0 : 0.78
              if (isHovered) return 0.90
              if (isOccupied) return 0.65
              return 0.30
            }
            scale: delegateMouseArea.pressed ? 0.92 : 1.0

            Behavior on color { ColorAnimation { duration: Style.duration(180) } }
            Behavior on opacity {
              NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
            }
            Behavior on scale {
              NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic }
            }

            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              visible: {
                const fits = root.vertical ? (parent.height >= Style.spaceReal(12)) : (parent.width >= Style.spaceReal(12))
                if (!fits) return false
                return isActiveOnMonitor ? (root.showNumbers || root.showLayoutIcon) : root.showNumbers
              }
              text: isActiveOnMonitor ? wsDelegate.activeGlyph : wsDelegate.labelStr
              color: isUrgent
                ? root.urgentContrastColor
                : (isActiveOnMonitor ? root.pillContrastColor : root.fgColor)
              font.pixelSize: Math.max(7, Style.spaceReal(8))
              font.family: root.bar ? root.bar.fontFamily : Style.font.family
              font.bold: true
            }
          }

          MouseArea {
            id: delegateMouseArea
            anchors.centerIn: parent
            width: root.vertical ? Math.max(Style.spaceReal(22), container.width) : Math.max(Style.spaceReal(14), parent.width + 4)
            height: root.vertical ? Math.max(Style.spaceReal(14), parent.height + 4) : Math.max(Style.spaceReal(22), container.height)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

            onClicked: function(mouse) {
              if (mouse.button === Qt.RightButton) {
                root.togglePopup()
              } else if (mouse.button === Qt.MiddleButton) {
                root.moveFocusedWindowToWorkspace(wsDelegate.wsId)
              } else if (wsDelegate.isActiveOnMonitor && root.clickActiveToCycleLayout) {
                root.cycleLayout("")
              } else {
                root.focusWorkspace(wsDelegate.wsId)
              }
            }

            onEntered: {
              if (root.bar && typeof root.bar.showTooltip === "function") {
                const wsNum = wsDelegate.labelStr === "0"
                  ? I18n.formatNumber(10)
                  : I18n.formatNumber(Number(wsDelegate.labelStr) || wsDelegate.wsId)
                let tip = strings.t("tooltip.workspace").arg(wsNum)
                if (wsDelegate.isOccupied) {
                  tip += " • " + strings.tn("tooltip.windows", wsDelegate.windowCount).arg(I18n.formatNumber(wsDelegate.windowCount))
                } else if (wsDelegate.isActiveOnMonitor) {
                  tip += " " + strings.t("tooltip.current")
                }
                if (wsDelegate.isActiveOnMonitor) {
                  tip += " • " + root.modeDisplayName(root.activeMode)
                }
                if (wsDelegate.isUrgent) {
                  tip += " • " + strings.t("tooltip.urgent")
                }
                root.bar.showTooltip(root, Model.sanitizeText(tip, 120))
              }
            }

            onExited: {
              if (root.bar && typeof root.bar.hideTooltip === "function") {
                root.bar.hideTooltip(root)
              }
            }

            onWheel: function(wheel) {
              root.handleWheel(wheel)
            }
          }
        }
      }

      // Scratchpad / special workspace dot (only shown when non-empty or active)
      Item {
        id: specialDelegate
        visible: root.hasSpecialWindows
        Layout.alignment: Qt.AlignCenter
        implicitWidth: visible ? root.dotDiameter : 0
        implicitHeight: visible ? root.dotDiameter : 0

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: root.specialActive ? root.activePillColor : "transparent"
          border.width: Math.max(1.5, Math.round(root.dotDiameter * 0.22))
          border.color: root.specialActive ? root.activePillColor : root.fgColor
          opacity: root.specialActive ? 1.0 : (specialMouseArea.containsMouse ? 0.90 : 0.65)
          scale: specialMouseArea.pressed ? 0.92 : 1.0

          Behavior on opacity {
            NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
          }
          Behavior on scale {
            NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic }
          }
        }

        MouseArea {
          id: specialMouseArea
          anchors.centerIn: parent
          width: root.vertical ? Math.max(Style.spaceReal(22), container.width) : Math.max(Style.spaceReal(14), parent.width + 4)
          height: root.vertical ? Math.max(Style.spaceReal(14), parent.height + 4) : Math.max(Style.spaceReal(22), container.height)
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) root.togglePopup()
            else root.toggleSpecialWorkspace()
          }
          onEntered: {
            if (root.bar && typeof root.bar.showTooltip === "function") {
              const tip = strings.t("tooltip.scratchpad") + " • " +
                strings.tn("tooltip.windows", root.specialWindowCount).arg(I18n.formatNumber(root.specialWindowCount))
              root.bar.showTooltip(root, Model.sanitizeText(tip, 120))
            }
          }
          onExited: {
            if (root.bar && typeof root.bar.hideTooltip === "function") {
              root.bar.hideTooltip(root)
            }
          }
          onWheel: function(wheel) { root.handleWheel(wheel) }
        }
      }
    }
  }
}
