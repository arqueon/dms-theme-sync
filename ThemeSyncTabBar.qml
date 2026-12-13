import QtQuick
import qs.Common
import qs.DCommon.Widgets

Item {
    id: root

    property string currentTab: "appearance"
    readonly property var tabs: [
        { "id": "appearance", "label": "Appearance", "icon": "palette" },
        { "id": "typography", "label": "Typography", "icon": "text_fields" },
        { "id": "icons", "label": "Icons & cursor", "icon": "interests" },
        { "id": "toolkits", "label": "GTK & Qt", "icon": "widgets" },
        { "id": "targets", "label": "System & targets", "icon": "hub" },
        { "id": "sync", "label": "Sync & backups", "icon": "sync" }
    ]

    signal tabSelected(string tabId)

    width: parent ? parent.width : 0
    implicitHeight: tabFlow.implicitHeight
    height: implicitHeight

    Flow {
        id: tabFlow

        width: parent.width
        spacing: Theme.spacingXS

        Repeater {
            model: root.tabs

            StyledRect {
                id: chip

                required property var modelData
                readonly property bool active: root.currentTab === modelData.id

                width: chipRow.implicitWidth + Theme.spacingM * 2
                height: Math.max(Theme.buttonHeightS, chipRow.implicitHeight + Theme.spacingS * 2)
                radius: Theme.cornerRadius
                color: active ? Theme.primary : (chipMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
                border.width: active ? 0 : Theme.outlineWidth
                border.color: active ? "transparent" : Theme.outlineMedium

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: Theme.spacingXS

                    DIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: chip.modelData.icon
                        size: Theme.iconSizeSmall
                        color: chip.active ? Theme.onPrimary : Theme.surfaceText
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.label
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: chip.active ? Font.Bold : Font.Medium
                        color: chip.active ? Theme.onPrimary : Theme.surfaceText
                    }
                }

                MouseArea {
                    id: chipMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (chip.modelData.id !== root.currentTab)
                            root.tabSelected(chip.modelData.id);
                    }
                }
            }
        }
    }
}
