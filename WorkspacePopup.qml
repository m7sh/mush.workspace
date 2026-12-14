import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "WorkspacesModel.js" as Model

Item {
  id: popupRoot

  required property Item host
  required property QtObject bar

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  readonly property var windowGroups: {
    if (!popupRoot.host) return []
    const _t = popupRoot.host.windowUpdateTrigger
    const ids = popupRoot.host.activeWorkspaces || []
    const groups = []

    for (let i = 0; i < ids.length; i++) {
      const wsId = ids[i]
      const wsObj = popupRoot.host.workspaceById(wsId)
      const rawWins = (wsObj && wsObj.toplevels && wsObj.toplevels.values) ? wsObj.toplevels.values : []
      const isCurrent = popupRoot.host.activeWorkspaceId === wsId
      const isUrgent = popupRoot.host.workspaceHasUrgent(wsObj)

      if (rawWins.length === 0 && !isCurrent && !isUrgent) continue

      const wins = []
      for (let j = 0; j < rawWins.length; j++) {
        const tl = rawWins[j]
        if (!tl) continue
        const ipc = tl.lastIpcObject || {}
        const wayland = tl.wayland
        const appId = (wayland && wayland.appId) ? String(wayland.appId) : String(ipc["class"] || "")
        const title = String(tl.title || (wayland && wayland.title) || appId || strings.t("popup.untitled"))
        wins.push({
          address: String(tl.address || ""),
          title: Model.sanitizeText(title, 64),
          appId: Model.sanitizeText(appId, 24),
          urgent: !!tl.urgent,
          activated: !!tl.activated
        })
      }

      groups.push({
        wsId: wsId,
        label: Model.workspaceSlotLabel(wsId, popupRoot.host.block, popupRoot.host.slots),
        isCurrent: isCurrent,
        isUrgent: isUrgent,
        isSpecial: false,
        windows: wins
      })
    }

    const specials = popupRoot.host.specialWorkspaces || []
    for (let s = 0; s < specials.length; s++) {
      const sws = specials[s]
      const rawSpecialWins = (sws.toplevels && sws.toplevels.values) ? sws.toplevels.values : []
      if (rawSpecialWins.length === 0 && !sws.active) continue
      const swins = []
      for (let k = 0; k < rawSpecialWins.length; k++) {
        const stl = rawSpecialWins[k]
        if (!stl) continue
        const sipc = stl.lastIpcObject || {}
        const swayland = stl.wayland
        const sappId = (swayland && swayland.appId) ? String(swayland.appId) : String(sipc["class"] || "")
        const stitle = String(stl.title || (swayland && swayland.title) || sappId || strings.t("popup.untitled"))
        swins.push({
          address: String(stl.address || ""),
          title: Model.sanitizeText(stitle, 64),
          appId: Model.sanitizeText(sappId, 24),
          urgent: !!stl.urgent,
          activated: !!stl.activated
        })
      }
      groups.push({
        wsId: sws.id,
        label: strings.t("tooltip.scratchpad"),
        isCurrent: !!sws.active,
        isUrgent: popupRoot.host.workspaceHasUrgent(sws),
        isSpecial: true,
        windows: swins
      })
    }

    return groups
  }

  PopupCard {
    id: card
    anchorItem: popupRoot.host
    bar: popupRoot.bar
    owner: popupRoot.host
    open: popupRoot.host ? popupRoot.host.popupOpen : false

    contentWidth: card.fittedContentWidth(Style.space(320))
    contentHeight: card.fittedContentHeight(mainColumn.implicitHeight, Style.space(520))

    Column {
      id: mainColumn
      width: parent.width
      spacing: Style.spacing.md

      // Header row
      Row {
        width: parent.width
        spacing: Style.spacing.sm

        Text {
          textFormat: Text.PlainText
          text: strings.t("popup.title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - monitorTag.implicitWidth - Style.spacing.sm
          elide: Text.ElideRight
        }

        Text {
          id: monitorTag
          textFormat: Text.PlainText
          visible: !!popupRoot.host && popupRoot.host.monitorName !== ""
          text: popupRoot.host ? Model.sanitizeText(popupRoot.host.monitorName, 24) : ""
          color: Qt.darker(Commons.Color.popups.text, 1.45)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      // Active workspace layout switcher
      PanelSectionHeader {
        text: strings.t("popup.layoutSection")
        foreground: Commons.Color.popups.text
      }

      ButtonGroup {
        width: parent.width
        foreground: Commons.Color.popups.text
        background: Commons.Color.popups.background
        accent: Commons.Color.accent
        fontSize: Style.font.caption
        value: popupRoot.host ? popupRoot.host.activeMode : "dwindle"
        options: [
          { value: "dwindle", label: strings.t("layout.dwindle"), icon: "󱓻" },
          { value: "scrolling", label: strings.t("layout.scrolling"), icon: "󰝥" },
          { value: "floating", label: strings.t("layout.floating"), icon: "󰔶" }
        ]
        onChanged: function(mode) {
          if (popupRoot.host) popupRoot.host.cycleLayout(mode)
        }
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      // Open windows grouped by workspace
      PanelSectionHeader {
        text: strings.t("popup.windowsSection")
        foreground: Commons.Color.popups.text
      }

      Text {
        textFormat: Text.PlainText
        visible: popupRoot.windowGroups.length === 0
        text: strings.t("popup.noWindows")
        color: Qt.darker(Commons.Color.popups.text, 1.5)
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
      }

      Flickable {
        id: windowsFlick
        visible: popupRoot.windowGroups.length > 0
        width: parent.width
        height: Math.min(windowsColumn.implicitHeight, Style.space(210))
        contentWidth: width
        contentHeight: windowsColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        WheelScroll {
          flickable: windowsFlick
          stepHeight: Style.space(32)
        }

        Column {
          id: windowsColumn
          width: windowsFlick.width
          spacing: Style.spacing.sm

          Repeater {
            model: popupRoot.windowGroups

            Column {
              id: groupItem
              required property var modelData
              width: windowsColumn.width
              spacing: Style.spacing.xs

              // Workspace row header
              Rectangle {
                width: parent.width
                height: Style.space(24)
                radius: Style.cornerRadius
                color: wsHeaderMouse.containsMouse ? Style.hoverFill : "transparent"

                Row {
                  anchors.fill: parent
                  anchors.leftMargin: Style.spacing.xs
                  anchors.rightMargin: Style.spacing.xs
                  spacing: Style.spacing.sm

                  Rectangle {
                    width: Style.space(8)
                    height: Style.space(8)
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: groupItem.modelData.isUrgent
                      ? Commons.Color.urgent
                      : (groupItem.modelData.isCurrent ? popupRoot.host.activePillColor : Qt.darker(Commons.Color.popups.text, 1.3))
                  }

                  Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: groupItem.modelData.isSpecial
                      ? groupItem.modelData.label
                      : strings.t("tooltip.workspace").arg(
                          groupItem.modelData.label === "0"
                            ? I18n.formatNumber(10)
                            : I18n.formatNumber(Number(groupItem.modelData.label) || groupItem.modelData.wsId)
                        )
                    color: groupItem.modelData.isCurrent ? Commons.Color.accent : Commons.Color.popups.text
                    font.family: Style.font.family
                    font.pixelSize: Style.font.caption
                    font.bold: true
                  }

                  Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: groupItem.modelData.windows.length > 0
                      ? "• " + strings.tn("tooltip.windows", groupItem.modelData.windows.length).arg(I18n.formatNumber(groupItem.modelData.windows.length))
                      : strings.t("tooltip.current")
                    color: Qt.darker(Commons.Color.popups.text, 1.5)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.caption
                  }
                }

                MouseArea {
                  id: wsHeaderMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    if (!popupRoot.host) return
                    if (groupItem.modelData.isSpecial) popupRoot.host.toggleSpecialWorkspace()
                    else popupRoot.host.focusWorkspace(groupItem.modelData.wsId)
                    popupRoot.host.close()
                  }
                }
              }

              // Windows inside this workspace
              Repeater {
                model: groupItem.modelData.windows

                Rectangle {
                  id: winRow
                  required property var modelData
                  width: parent.width
                  height: Style.space(26)
                  radius: Style.cornerRadius
                  color: winMouse.containsMouse
                    ? Style.hoverFill
                    : (winRow.modelData.activated ? Style.selectedFill : "transparent")

                  Row {
                    anchors.fill: parent
                    anchors.leftMargin: Style.spacing.md
                    anchors.rightMargin: Style.spacing.sm
                    spacing: Style.spacing.sm

                    Text {
                      id: winTitle
                      textFormat: Text.PlainText
                      anchors.verticalCenter: parent.verticalCenter
                      width: Math.max(40, parent.width - winApp.implicitWidth - Style.spacing.sm)
                      text: winRow.modelData.title
                      color: winRow.modelData.urgent ? Commons.Color.urgent : Commons.Color.popups.text
                      font.family: Style.font.family
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                    }

                    Text {
                      id: winApp
                      textFormat: Text.PlainText
                      anchors.verticalCenter: parent.verticalCenter
                      text: winRow.modelData.appId
                      color: Qt.darker(Commons.Color.popups.text, 1.55)
                      font.family: Style.font.family
                      font.pixelSize: Math.max(9, Style.font.caption - 1)
                    }
                  }

                  MouseArea {
                    id: winMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      if (popupRoot.host) {
                        popupRoot.host.focusWindow(winRow.modelData.address)
                        popupRoot.host.close()
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      // Quick preferences (saved inline to shell.json)
      PanelSectionHeader {
        text: strings.t("popup.settingsSection")
        foreground: Commons.Color.popups.text
      }

      Column {
        width: parent.width
        spacing: Style.spacing.xs

        Repeater {
          model: [
            { key: "showNumbers", label: strings.t("setting.showNumbers"), value: !!popupRoot.host && popupRoot.host.showNumbers },
            { key: "hideEmptyWorkspaces", label: strings.t("setting.hideEmpty"), value: !!popupRoot.host && popupRoot.host.hideEmpty },
            { key: "dynamic", label: strings.t("setting.dynamic"), value: !!popupRoot.host && popupRoot.host.dynamicMode },
            { key: "showLayoutIcon", label: strings.t("setting.showLayoutIcon"), value: !!popupRoot.host && popupRoot.host.showLayoutIcon }
          ]

          Item {
            id: settingRow
            required property var modelData
            width: parent.width
            height: Math.max(Style.space(26), toggleSwitch.implicitHeight)

            Text {
              textFormat: Text.PlainText
              anchors.left: parent.left
              anchors.right: toggleSwitch.left
              anchors.rightMargin: Style.spacing.sm
              anchors.verticalCenter: parent.verticalCenter
              text: settingRow.modelData.label
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }

            ToggleSwitch {
              id: toggleSwitch
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              trackHeight: Math.max(16, Math.round(Style.spacing.controlHeight * 0.44))
              checked: settingRow.modelData.value
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onToggled: {
                if (popupRoot.host) {
                  popupRoot.host.updateSetting(settingRow.modelData.key, !settingRow.modelData.value)
                }
              }
            }
          }
        }
      }

      ButtonGroup {
        width: parent.width
        foreground: Commons.Color.popups.text
        background: Commons.Color.popups.background
        accent: Commons.Color.accent
        fontSize: Style.font.caption
        value: {
          if (!popupRoot.host) return "theme"
          const st = String(popupRoot.host.setting("style", "theme") || "theme")
          return (st === "foreground" || st === "gnome" || st === "white") ? "foreground" : "theme"
        }
        options: [
          { value: "theme", label: strings.t("setting.styleTheme") },
          { value: "foreground", label: strings.t("setting.styleText") }
        ]
        onChanged: function(styleValue) {
          if (popupRoot.host) {
            popupRoot.host.updateSetting("activeColor", "")
            popupRoot.host.updateSetting("style", styleValue)
          }
        }
      }
    }
  }
}
