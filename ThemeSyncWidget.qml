import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    function openConfiguration() {
        configDialog.toggle();
    }

    function applyNow() {
        Quickshell.execDetached(["dms", "ipc", "call", "dmsThemeSync", "apply"]);
    }

    pluginId: "dmsThemeSync"
    pluginService: PluginService

    // Control Center tiles are transient. Keep the window on the daemon
    // so closing the popout cannot destroy the newly opened dialog.
    ccWidgetIcon: "palette"
    ccWidgetPrimaryText: "Theme Sync"
    ccWidgetSecondaryText: pluginData.autoSync === false ? "Manual" : "Automatic"
    ccWidgetIsToggle: false
    ccWidgetIsActive: pluginData.autoSync !== false
    onCcWidgetToggled: Quickshell.execDetached(["dms", "ipc", "call", "dmsThemeSync", "configure"])

    // The widget owns its own dialog instead of opening the daemon's over IPC,
    // so the bar button keeps working regardless of IPC handler state.
    ThemeSyncDialog {
        id: configDialog

        parentWidget: root
    }

    horizontalBarPill: Component {
        Item {
            implicitWidth: root.iconSize
            implicitHeight: root.iconSize
            anchors.verticalCenter: parent.verticalCenter

            DIcon {
                anchors.centerIn: parent
                name: "palette"
                size: root.iconSize
                color: pillArea.containsMouse ? Theme.primary : Theme.widgetIconColor
            }

            MouseArea {
                id: pillArea

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                cursorShape: Qt.PointingHandCursor
            }

        }

    }

    verticalBarPill: Component {
        Item {
            implicitWidth: root.iconSize
            implicitHeight: root.iconSize
            anchors.horizontalCenter: parent.horizontalCenter

            DIcon {
                anchors.centerIn: parent
                name: "palette"
                size: root.iconSize
                color: pillAreaV.containsMouse ? Theme.primary : Theme.widgetIconColor
            }

            MouseArea {
                id: pillAreaV

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                cursorShape: Qt.PointingHandCursor
            }

        }

    }

    // Left click opens the configuration dialog directly; right click triggers an
    // immediate synchronization through the daemon.
    pillClickAction: function() {
        root.openConfiguration();
    }
    pillRightClickAction: function() {
        root.applyNow();
    }

}
