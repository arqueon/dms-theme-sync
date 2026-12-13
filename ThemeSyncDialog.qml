import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Widgets

DFloatingWindow {
    id: window

    property var parentWidget: null
    property string currentTab: "appearance"
    property alias shouldBeVisible: window.visible

    readonly property int defaultWidth: 860
    readonly property int defaultHeight: heightWithin(780, 80)
    readonly property int minWindowWidth: 540
    readonly property int minWindowHeight: heightWithin(440, 40)

    function openCentered() {
        if (typeof CompositorService !== "undefined" && CompositorService && typeof CompositorService.closeNiriOverviewOnWindowFocus === "function")
            CompositorService.closeNiriOverviewOnWindowFocus();
        visible = true;
        Qt.callLater(function() {
            contentFocusScope.forceActiveFocus();
            if (contentFocusScope.Window.window && typeof contentFocusScope.Window.window.requestActivate === "function")
                contentFocusScope.Window.window.requestActivate();
        });
    }

    function close() {
        visible = false;
    }

    function toggle() {
        if (visible)
            close();
        else
            openCentered();
    }

    objectName: "dmsThemeSyncWindow"
    title: "Dux Theme Sync"
    implicitWidth: defaultWidth
    implicitHeight: defaultHeight
    minimumSize: Qt.size(minWindowWidth, minWindowHeight)
    visible: false

    onClosed: visible = false

    FocusScope {
        id: contentFocusScope

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: function(event) {
            window.close();
            event.accepted = true;
        }

        DWindowHeader {
            id: header

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            z: 10
            controls: windowControls
            title: window.title
            titleAlignment: Text.AlignLeft
            onCloseRequested: window.close()

            DActionButton {
                iconName: "sync"
                buttonSize: Theme.buttonHeightXS
                iconSize: Theme.iconSizeSmall
                iconColor: Theme.surfaceText
                tooltipText: "Synchronize now"
                onClicked: Quickshell.execDetached(["dms", "ipc", "call", "dmsThemeSync", "apply"])
            }
        }

        ThemeSyncTabBar {
            id: tabBar

            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.spacingL
            anchors.rightMargin: Theme.spacingL
            currentTab: window.currentTab
            onTabSelected: function(tabId) {
                window.currentTab = tabId;
                scroll.contentY = 0;
            }
        }

        Rectangle {
            id: divider

            anchors.top: tabBar.bottom
            anchors.topMargin: Theme.spacingM
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.spacingL
            anchors.rightMargin: Theme.spacingL
            height: 1
            color: Theme.outline
            opacity: 0.25
        }

        DFlickable {
            id: scroll

            anchors.top: divider.bottom
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theme.spacingL
            anchors.topMargin: Theme.spacingM
            clip: true
            contentWidth: width
            contentHeight: (settingsLoader.item ? settingsLoader.item.implicitHeight : 0) + Theme.spacingL
            boundsBehavior: Flickable.StopAtBounds

            Loader {
                id: settingsLoader

                active: window.visible
                width: scroll.width
                sourceComponent: Component {
                    ThemeSyncSettings {
                        width: settingsLoader.width
                        showTabBar: false
                        currentTab: window.currentTab
                        onCurrentTabChanged: {
                            if (currentTab !== window.currentTab)
                                window.currentTab = currentTab;
                        }
                        pluginService: window.parentWidget ? window.parentWidget.pluginService : null
                    }
                }
            }
        }
    }

    FloatingWindowControls {
        id: windowControls

        targetWindow: window
    }
}
