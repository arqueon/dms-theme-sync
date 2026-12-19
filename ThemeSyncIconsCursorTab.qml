import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services

Column {
    id: tab

    required property var root

    component PackPreview: Row {
        required property var sources
        spacing: Theme.spacingS
        visible: sources.length > 0
        Repeater {
            model: parent.sources.slice(0, 8)
            Image {
                required property string modelData
                width: Theme.iconSizeLarge
                height: width
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(width, height)
                source: modelData.startsWith("/") ? "file://" + modelData : modelData
                asynchronous: true
            }
        }
    }

    function loadValue() {
        for (let i = 0; i < children.length; i++) {
            if (children[i] && typeof children[i].loadValue === "function")
                children[i].loadValue();
        }
    }

    width: parent ? parent.width : 0
    spacing: Theme.spacingM

    SectionHeader {
        text: "Icons"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        DToggle {
            width: parent.width
            visible: typeof SettingsData.iconThemePerMode !== "undefined"
            text: "Separate light and dark themes"
            description: "Choose a pack for each mode. Editing a mode keeps the desktop in its current appearance."
            checked: root.iconThemePerMode
            onToggled: function(isChecked) {
                if (typeof SettingsData.setIconThemePerMode === "function")
                    SettingsData.setIconThemePerMode(isChecked);
            }
        }

        DButtonGroup {
            width: parent.width
            visible: root.iconThemePerMode
            fillWidth: true
            model: ["Dark mode", "Light mode"]
            currentIndex: root.editLightIcons ? 1 : 0
            onSelectionChanged: function(index, selected) {
                if (selected)
                    root.editLightIcons = index === 1;
            }
        }

        StyledText {
            text: root.iconThemePerMode ? (root.editLightIcons ? "Light mode icon pack" : "Dark mode icon pack") : "Icon pack"
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.surfaceText
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            options: root.installedIconThemes.map(root.iconThemeLabel)
            optionValues: root.installedIconThemes
            Binding on currentValue { value: root.editedIconTheme }
            onValueChanged: value => root.selectIconTheme(value, root.iconThemePerMode && root.editLightIcons)
        }

        StyledText {
            width: parent.width
            visible: root.iconThemeSelectionStatus !== ""
            text: root.iconThemeSelectionStatus
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.error
            wrapMode: Text.WordWrap
        }

        Flow {
            width: parent.width
            spacing: Theme.spacingS
            visible: root.dux22Icons

            DButton {
                visible: root.packs.generatorReady && !root.pickedDuxIcons
                text: "Use Dux Icons"
                iconName: "palette"
                onClicked: root.selectIconTheme("dux-icons", root.iconThemePerMode && root.editLightIcons)
            }
            DButton {
                text: "Manage icon packs"
                iconName: "interests"
                onClicked: PopoutService.openSettingsWithTab("theme_icons")
            }
            DButton {
                text: "Refresh packs"
                iconName: "refresh"
                onClicked: {
                    SettingsData.detectAvailableIconThemes();
                    SettingsData.detectAvailableCursorThemes();
                    root.packs.refresh();
                }
            }
        }

        StyledText {
            width: parent.width
            visible: root.dux22Icons && !!root.packs.generator && !root.packs.generatorReady
            text: root.packs.generator?.code === "no-generator" ? "On Dux 2.2.0, Dux Icons needs the optional dux-icons command (Dux 2.2.1+ includes it built in). Install dux-icons or upgrade Dux, then refresh packs." : (root.packs.generator?.reason || "")
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        PackPreview {
            sources: root.packs.previews(root.editedIconTheme === "System Default" ? SettingsData.systemDefaultIconTheme : root.editedIconTheme, false)
        }

        StyledText {
            width: parent.width
            visible: root.pickedDuxIcons && root.packs.generatorReady
            text: {
                const note = "Dux colors app, folder and file icons from your palette. Styling applies wherever you use Dux Icons.";
                if (!root.editingActiveMode)
                    return note + " Switch the desktop to this mode to see its colors.";
                return root.packs.generatedPreviews.length ? note : note + " The preview appears when generation finishes.";
            }
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: root.pickedDuxIcons && root.packs.generatorReady

            StyledText {
                text: "Dux Icons style"
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconShape !== "undefined"
                text: "Icon shape"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconShape !== "undefined"
                options: ["Circle", "Squircle", "Rounded square", "Square", "Hexagon", "Cookie", "Clover"]
                optionValues: ["circle", "squircle", "rounded", "square", "hexagon", "cookie", "clover"]
                currentValue: SettingsData.iconShape || "squircle"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconShape)
                        SettingsData.set("iconShape", value);
                }
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconAppStyle !== "undefined"
                text: "App icon style"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconAppStyle !== "undefined"
                options: root.packs.styles.map(style => style.charAt(0).toUpperCase() + style.slice(1))
                optionValues: root.packs.styles
                currentValue: SettingsData.iconAppStyle || "color"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconAppStyle)
                        SettingsData.set("iconAppStyle", value);
                }
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconFinish !== "undefined"
                text: "Tile finish"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconFinish !== "undefined"
                options: ["Flat", "Shaded", "Highlight", "Shaded + highlight"].slice(0, root.packs.finishes.length)
                optionValues: root.packs.finishes
                currentValue: SettingsData.iconFinish || "highlight"
                onValueChanged: function(value) {
                    if (root.packs.finishes.includes(value) && value !== SettingsData.iconFinish)
                        SettingsData.set("iconFinish", value);
                }
            }

            DToggle {
                width: parent.width
                visible: root.packs.strengthAvailable
                text: "Custom finish strength"
                description: SettingsData.iconAppStyle === "glass" ? "Adjust the frost on Glass tiles. Turn off to use the generator default." : "Adjust shading and highlights. Turn off to use the generator default."
                checked: SettingsData.iconFinishStrength >= 0
                onToggled: function(isChecked) {
                    SettingsData.set("iconFinishStrength", isChecked ? 50 : -1);
                }
            }

            DSlider {
                id: finishStrength
                width: parent.width
                visible: root.packs.strengthAvailable && SettingsData.iconFinishStrength >= 0
                minimum: 0
                maximum: 100
                wheelEnabled: false
                onSliderDragFinished: function(finalValue) {
                    if (visible && finalValue !== SettingsData.iconFinishStrength)
                        SettingsData.set("iconFinishStrength", finalValue);
                }
                Binding on value {
                    when: !finishStrength.isDragging
                    value: SettingsData.iconFinishStrength >= 0 ? SettingsData.iconFinishStrength : 50
                }
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconTileColor !== "undefined" && root.dux22TiledAppIcons
                text: "Tile color"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconTileColor !== "undefined" && root.dux22TiledAppIcons
                options: ["Theme", "App color", "Edge Match", "Ring"]
                optionValues: ["theme", "app", "edge", "ring"]
                currentValue: SettingsData.iconTileColor || "edge"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconTileColor)
                        SettingsData.set("iconTileColor", value);
                }
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconColorSource !== "undefined" && root.dux22TiledAppIcons && (SettingsData.iconTileColor === "app" || SettingsData.iconTileColor === "edge" || SettingsData.iconTileColor === "ring")
                text: "App color"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconColorSource !== "undefined" && root.dux22TiledAppIcons && (SettingsData.iconTileColor === "app" || SettingsData.iconTileColor === "edge" || SettingsData.iconTileColor === "ring")
                options: ["Best match", "Most common"]
                optionValues: ["score", "common"]
                currentValue: SettingsData.iconColorSource || "score"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconColorSource)
                        SettingsData.set("iconColorSource", value);
                }
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconTileStyle !== "undefined" && root.dux22TileStyled
                text: "Tile style"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconTileStyle !== "undefined" && root.dux22TileStyled
                options: ["Tonal", "Vivid", "Muted"]
                optionValues: ["tonal", "content", "neutral"]
                currentValue: SettingsData.iconTileStyle || "tonal"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconTileStyle)
                        SettingsData.set("iconTileStyle", value);
                }
            }

            StyledText {
                width: parent.width
                visible: typeof SettingsData.iconFileStyle !== "undefined"
                text: "Files & folders"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            DDropdown {
                width: parent.width
                visible: typeof SettingsData.iconFileStyle !== "undefined"
                options: ["Standard", "Color"]
                optionValues: ["standard", "color"]
                currentValue: SettingsData.iconFileStyle || "color"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconFileStyle)
                        SettingsData.set("iconFileStyle", value);
                }
            }

        }

    }


    SectionHeader {
        text: "Cursor"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Cursor theme"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Updates the cursor across Dux and supported applications."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButton {
            visible: root.dux22Icons
            text: "Manage cursor packs"
            iconName: "mouse"
            onClicked: PopoutService.openSettingsWithTab("theme_cursor")
        }

        PackPreview {
            sources: root.packs.previews(SettingsData.cursorSettings?.theme === "System Default" ? SettingsData.systemDefaultCursorTheme : SettingsData.cursorSettings?.theme, true)
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: (SettingsData.cursorSettings && SettingsData.cursorSettings.theme) || "System Default"
            options: root.installedCursorThemes
            onValueChanged: function(value) {
                if (value && value !== SettingsData.cursorSettings.theme)
                    SettingsData.setCursorTheme(value);

            }
        }

    }

    Column {
        id: cursorSizeBox

        readonly property string effectiveCursorPack: (SettingsData.cursorSettings?.theme === "System Default" ? SettingsData.systemDefaultCursorTheme : SettingsData.cursorSettings?.theme) || ""
        readonly property var nominalSizes: root.packs.cursorSizes(effectiveCursorPack)

        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: cursorSizeTitle.implicitHeight

            StyledText {
                id: cursorSizeTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Cursor size"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (24 px)"
                onClicked: {
                    cursorSizeSlider.value = 24;
                    const snapped = root.packs.nearestCursorSize(cursorSizeBox.nominalSizes, 24);
                    cursorSizeSlider.value = snapped;
                    SettingsData.setCursorSize(snapped);
                }
            }

        }

        StyledText {
            width: parent.width
            text: cursorSizeBox.nominalSizes.length > 0 ? ("Updates the canonical Dux cursor size. Nominal sizes in this pack: " + cursorSizeBox.nominalSizes.join(", ") + " px (snaps to the nearest size, matching Dux).") : "Updates the canonical Dux cursor size"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButtonGroup {
            width: parent.width
            visible: cursorSizeBox.nominalSizes.length > 1 && cursorSizeBox.nominalSizes.length <= 8
            fillWidth: true
            arrowKeysSelect: false
            model: cursorSizeBox.nominalSizes.map(s => s + " px")
            currentIndex: cursorSizeBox.nominalSizes.indexOf(root.packs.nearestCursorSize(cursorSizeBox.nominalSizes, (SettingsData.cursorSettings && SettingsData.cursorSettings.size) || 24))
            selectionMode: "single"
            onSelectionChanged: function(index, selected) {
                if (!selected || index < 0 || index >= cursorSizeBox.nominalSizes.length)
                    return;
                const chosen = cursorSizeBox.nominalSizes[index];
                cursorSizeSlider.value = chosen;
                if (chosen !== SettingsData.cursorSettings?.size)
                    SettingsData.setCursorSize(chosen);
            }
        }

        DSlider {
            id: cursorSizeSlider

            width: parent.width
            minimum: cursorSizeBox.nominalSizes.length > 0 ? Math.min(12, cursorSizeBox.nominalSizes[0]) : 12
            maximum: cursorSizeBox.nominalSizes.length > 0 ? Math.max(64, cursorSizeBox.nominalSizes[cursorSizeBox.nominalSizes.length - 1]) : 64
            unit: " px"
            wheelEnabled: false
            value: (SettingsData.cursorSettings && SettingsData.cursorSettings.size) || 24
            onSliderDragFinished: function(finalValue) {
                const snapped = root.packs.nearestCursorSize(cursorSizeBox.nominalSizes, finalValue);
                if (snapped !== finalValue)
                    cursorSizeSlider.value = snapped;
                SettingsData.setCursorSize(snapped);
            }
        }

    }


    ToggleSetting {
        settingKey: "syncCursorColor"
        label: "Sync cursor color (requires Bibata-Material-* cursors)"
        description: "Match the pointer to your Material accent using installed Bibata variants. Turn this off to restore the previous cursor."
        defaultValue: false
    }


    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
