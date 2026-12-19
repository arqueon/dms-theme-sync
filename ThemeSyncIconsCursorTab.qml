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
        text: "Icons & folder accents"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Icon theme"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: root.iconThemePerMode ? "Updates Dux's separate light and dark icon themes" : "Updates the canonical Dux icon theme"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DToggle {
            width: parent.width
            visible: typeof SettingsData.iconThemePerMode !== "undefined"
            text: "Separate light and dark themes"
            description: "Use a different icon theme for each appearance mode. Folder-color overlays are derived independently."
            checked: root.iconThemePerMode
            onToggled: function(isChecked) {
                if (typeof SettingsData.setIconThemePerMode === "function")
                    SettingsData.setIconThemePerMode(isChecked);
            }
        }

        DDropdown {
            width: parent.width
            visible: !root.iconThemePerMode
            enableFuzzySearch: true
            currentValue: root.iconThemeDark
            options: root.installedIconThemes.map(root.iconThemeLabel)
            optionValues: root.installedIconThemes
            onValueChanged: function(value) {
                root.selectIconTheme(value, false);
            }
        }

        StyledText {
            visible: root.iconThemePerMode
            text: "Dark mode icon theme"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DDropdown {
            width: parent.width
            visible: root.iconThemePerMode
            enableFuzzySearch: true
            currentValue: root.iconThemeDark
            options: root.installedIconThemes.map(root.iconThemeLabel)
            optionValues: root.installedIconThemes
            onValueChanged: function(value) {
                root.selectIconTheme(value, false);
            }
        }

        StyledText {
            visible: root.iconThemePerMode
            text: "Light mode icon theme"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DDropdown {
            width: parent.width
            visible: root.iconThemePerMode
            enableFuzzySearch: true
            currentValue: root.iconThemeLight
            options: root.installedIconThemes.map(root.iconThemeLabel)
            optionValues: root.installedIconThemes
            onValueChanged: function(value) {
                root.selectIconTheme(value, true);
            }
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
            text: root.packs.generator?.code === "no-generator" ? "Dux Icons needs the optional dux-icons command. Install it and refresh packs. Your existing themes still work." : (root.packs.generator?.reason || "")
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButtonGroup {
            width: parent.width
            visible: root.dux22Icons && root.iconThemePerMode
            fillWidth: true
            model: ["Preview dark", "Preview light"]
            currentIndex: root.editLightIcons ? 1 : 0
            onSelectionChanged: function(index, selected) {
                if (selected)
                    root.editLightIcons = index === 1;
            }
        }

        PackPreview {
            sources: root.packs.previews(root.editedIconTheme === "System Default" ? SettingsData.systemDefaultIconTheme : root.editedIconTheme, false)
        }

        StyledText {
            width: parent.width
            visible: root.pickedDuxIcons && root.packs.generatorReady && !root.packs.generatedPreviews.length
            text: "Dux shows the generated icons once this pack is active and ready."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DToggle {
            width: parent.width
            visible: root.dux22Icons && (!root.pickedDuxIcons || root.nativeFolderRecolor)
            enabled: root.nativeFolderRecolor || root.packs.canRecolor
            text: "Match folder colors to theme"
            description: "Dux applies this to compatible packs in both modes. Dux Icons already follows the palette."
            checked: root.nativeFolderRecolor
            onToggled: function(isChecked) {
                if (!isChecked || root.packs.canRecolor)
                    SettingsData.set("iconFolderRecolor", isChecked);
            }
        }

        StyledText {
            width: parent.width
            visible: root.dux22Icons && !root.pickedDuxIcons && !root.packs.canRecolor
            text: root.editedIconTheme === "System Default" ? "Select a pack to check folder colors." : !Theme.matugenAvailable ? "Folder colors require Matugen." : (root.packs.folders?.reason || "Checking folder colors…")
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: root.pickedDuxIcons && root.packs.generatorReady

            StyledText {
                text: "Dux Icons styling (Dux 2.2)"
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


    ToggleSetting {
        settingKey: "syncFolderColor"
        label: "Papirus folder accents"
        description: root.nativeFolderRecolor ? "Turn off Dux folder colors to use the Papirus overlay." : "Match Papirus folders to the Material accent, including packs that Dux cannot recolor. Other icon packs keep their own artwork."
        defaultValue: false
        enabled: root.anyIconModeSupportsFolderColor && !root.nativeFolderRecolor
        visible: !root.dux22Icons || root.anyIconModeSupportsFolderColor
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: !root.dux22Icons && !root.iconThemeSupportsFolderColor

        StyledText {
            width: parent.width
            text: root.folderColorCapabilityReason
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButton {
            visible: root.papirusInstalled
            text: "Use " + root.preferredPapirusTheme
            iconName: "folder"
            onClicked: root.selectIconTheme(root.preferredPapirusTheme, SessionData.isLightMode)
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
                    SettingsData.setCursorSize(24);
                }
            }

        }

        StyledText {
            width: parent.width
            text: "Updates the canonical Dux cursor size"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: cursorSizeSlider

            width: parent.width
            minimum: 12
            maximum: 64
            unit: " px"
            wheelEnabled: false
            value: (SettingsData.cursorSettings && SettingsData.cursorSettings.size) || 24
            onSliderDragFinished: function(finalValue) {
                SettingsData.setCursorSize(finalValue);
            }
        }

    }


    ToggleSetting {
        settingKey: "syncCursorColor"
        label: "Sync cursor color (requires Bibata-Material-* cursors)"
        description: "Selects the installed Bibata-Material-* cursor variant nearest to the Material You accent on every apply, matched by hue like the folder color. The variants are built once with material-bibata-cursor (28 accents, installed to ~/.icons); the plugin never builds cursors itself, it only chooses among the ones present and hands the choice to Dux's own cursor setting. A neutral accent picks a neutral variant (Grey, Slate, Cloud…). Turning this off returns the cursor to the theme you had before."
        defaultValue: false
    }


    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
