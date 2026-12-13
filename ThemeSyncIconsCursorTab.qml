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

        DToggle {
            width: parent.width
            visible: root.dux22Icons && !root.pickedDuxIcons
            text: "Match folder colors to theme (Dux 2.2)"
            description: "Recolor the selected icon pack's folders natively through Dux 2.2's icon pipeline."
            checked: !!SettingsData.iconFolderRecolor
            onToggled: function(isChecked) {
                SettingsData.set("iconFolderRecolor", isChecked);
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: root.pickedDuxIcons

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
                options: ["Color", "Tinted", "Themed", "Monochrome"]
                optionValues: ["color", "tinted", "themed", "monochrome"]
                currentValue: SettingsData.iconAppStyle || "themed"
                onValueChanged: function(value) {
                    if (value && value !== SettingsData.iconAppStyle)
                        SettingsData.set("iconAppStyle", value);
                }
            }

            DToggle {
                width: parent.width
                visible: typeof SettingsData.iconGradient !== "undefined"
                text: "Shaded icons"
                description: "Fill each icon tile with a soft top-to-bottom gradient."
                checked: !!SettingsData.iconGradient
                onToggled: function(isChecked) {
                    if (isChecked !== SettingsData.iconGradient)
                        SettingsData.set("iconGradient", isChecked);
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

            DToggle {
                width: parent.width
                visible: typeof SettingsData.iconTileTone !== "undefined"
                text: "Custom tile tone"
                description: "Override the automatic tile lightness behind each Dux icon."
                checked: Number(SettingsData.iconTileTone) >= 0
                onToggled: function(isChecked) {
                    SettingsData.set("iconTileTone", isChecked ? 50 : -1);
                }
            }

            DSlider {
                id: iconTileToneSlider

                width: parent.width
                visible: typeof SettingsData.iconTileTone !== "undefined" && Number(SettingsData.iconTileTone) >= 0
                minimum: 0
                maximum: 100
                wheelEnabled: false
                value: Math.max(0, Number(SettingsData.iconTileTone || 0))
                onSliderDragFinished: function(finalValue) {
                    SettingsData.set("iconTileTone", Math.round(finalValue));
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

            DToggle {
                width: parent.width
                visible: typeof SettingsData.iconOwnTone !== "undefined" && root.dux22ColorAppIcons
                text: "Custom Dux app tone"
                description: "Override the automatic shade of Dux Labs app art on its tile."
                checked: Number(SettingsData.iconOwnTone) >= 0
                onToggled: function(isChecked) {
                    SettingsData.set("iconOwnTone", isChecked ? 70 : -1);
                }
            }

            DSlider {
                id: iconOwnToneSlider

                width: parent.width
                visible: typeof SettingsData.iconOwnTone !== "undefined" && root.dux22ColorAppIcons && Number(SettingsData.iconOwnTone) >= 0
                minimum: 40
                maximum: 98
                wheelEnabled: false
                value: Math.max(40, Number(SettingsData.iconOwnTone || 40))
                onSliderDragFinished: function(finalValue) {
                    SettingsData.set("iconOwnTone", Math.round(finalValue));
                }
            }

        }

    }


    ToggleSetting {
        settingKey: "syncFolderColor"
        label: "Sync icon folder color (requires Papirus)"
        description: "Recolors the folder icons to follow the Material You accent. Only Papirus ships the ~80 folder color variants this needs, so the toggle does nothing with any other icon theme — yours is kept exactly as you set it. When on, the plugin generates a small overlay theme in ~/.local/share/icons that inherits Papirus and only overrides the folders (about 4 MB of symlinks, no root needed, and Papirus updates are inherited). The accent is matched by hue, not by nearest RGB, because Material You hands out pastel tints in dark mode."
        defaultValue: false
        enabled: root.anyIconModeSupportsFolderColor && !root.dux22Icons
    }

    StyledText {
        width: parent.width
        visible: root.dux22Icons
        text: "Dux 2.2+ now manages icon folders natively (Settings → Appearance → Dux Icons). This overlay defers to it automatically and any previously generated overlay is reverted on the next apply; prefer Dux's own recolor."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.warning
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: !root.iconThemeSupportsFolderColor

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
            text: "Updates the canonical Dux cursor theme"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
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
