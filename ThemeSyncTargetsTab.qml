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
        text: "Propagation targets"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SettingsData.matugenBrowserProfiles !== "undefined" && Theme.matugenAvailable

        DToggle {
            width: parent.width
            text: "Chromium browser colors"
            description: "Dux needs administrator access to set a system policy. It locks the browser color picker in Chrome, Chromium, Brave, Edge and Helium."
            checked: !!SettingsData.matugenChromiumPolicy
            onToggled: value => SettingsData.set("matugenChromiumPolicy", value)
        }

        DToggle {
            width: parent.width
            text: "Firefox and Zen profiles"
            description: "Dux enables userChrome and adds colors to Material Fox and Zen profiles. Restart the browser to apply."
            checked: !!SettingsData.matugenBrowserProfiles
            onToggled: value => SettingsData.set("matugenBrowserProfiles", value)
        }

        DToggle {
            width: parent.width
            visible: typeof SettingsData.matugenTemplateEquicord !== "undefined"
            enabled: !!SettingsData.runDmsMatugenTemplates
            text: "Equicord"
            description: "Generate the Dux Matugen theme for Equicord."
            checked: !!SettingsData.matugenTemplateEquicord
            onToggled: value => SettingsData.set("matugenTemplateEquicord", value)
        }

        DToggle {
            width: parent.width
            visible: typeof SettingsData.matugenTemplateBetterDiscord !== "undefined"
            enabled: !!SettingsData.runDmsMatugenTemplates
            text: "BetterDiscord"
            description: "Generate the Dux Matugen theme for BetterDiscord."
            checked: !!SettingsData.matugenTemplateBetterDiscord
            onToggled: value => SettingsData.set("matugenTemplateBetterDiscord", value)
        }

        DButton {
            text: "Manage Dux app templates"
            iconName: "tune"
            onClicked: PopoutService.openSettingsWithTab("theme_apps")
        }
    }

    ToggleSetting {
        settingKey: "syncKde"
        label: "Synchronize KDE configuration"
        description: "Update kdeglobals and kcminputrc for KDE/Qt applications"
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "syncXsettingsd"
        label: "Synchronize XSettings"
        description: "Update xsettingsd for GTK2 and XWayland applications when installed"
        defaultValue: true
    }


    ToggleSetting {
        settingKey: "syncFlatpak"
        label: "Synchronize Flatpak applications"
        description: "Sandboxed apps do not see every host theme file. Dark/light reaches them through the desktop portal. When on, the plugin exposes GTK 3 configuration and only the GTK 4 CSS color files—not GTK 4 settings.ini—plus theme directories, icons and the cursor. It removes the old GTK_THEME override: forcing that debugging variable can make GTK 4/libadwaita applications render with GTK 3 metrics, causing missing padding and overlapping controls."
        defaultValue: false
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            width: parent.width
            text: root.flatpakDiagnosticStatus
            font.pixelSize: Theme.fontSizeSmall
            color: root.flatpakDiagnosticStatus.indexOf("override") !== -1
                && root.flatpakDiagnosticStatus.indexOf("No application") !== 0
                ? Theme.warning : Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButton {
            text: root.flatpakDiagnosticBusy ? "Checking…" : "Check per-app Flatpak overrides"
            iconName: "manage_search"
            enabled: !root.flatpakDiagnosticBusy
            onClicked: root.runFlatpakDiagnostic()
        }

    }


    SectionHeader {
        text: "Compositor integration"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Niri focused border"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Controls how dms-theme-sync styles Niri's focused border and focus ring inside dms-theme-sync.kdl (Niri only). 'Softened Dux primary' adds translucent alpha; 'Palette role' picks a secondary/outline/container role from the live palette; 'Dynamic palette gradient' blends primary to a second role at 45°. Width, inactive and urgent colors remain unchanged. Keeps legacy dimNiriBorder synchronized when enabled."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.niriBorderModeOptions, root.niriBorderModeValue)
            options: root.niriBorderModeOptions.map(function(o) {
                return o.label;
            })
            onValueChanged: function(label) {
                const mode = root.valueForLabel(root.niriBorderModeOptions, label);
                if (mode)
                    root.setNiriBorderMode(mode);
            }
        }

        Item {
            width: parent.width
            height: niriBorderOpacityTitle.implicitHeight
            visible: root.niriBorderModeValue !== "off"

            StyledText {
                id: niriBorderOpacityTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Border opacity"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (70%)"
                onClicked: {
                    niriBorderOpacitySlider.value = 70;
                    root.niriBorderOpacityValue = 70;
                    root.saveValue("niriBorderOpacity", 70);
                }
            }

        }

        DSlider {
            id: niriBorderOpacitySlider

            width: parent.width
            visible: root.niriBorderModeValue !== "off"
            minimum: 30
            maximum: 100
            step: 5
            unit: "%"
            wheelEnabled: false
            value: root.niriBorderOpacityValue
            onSliderValueChanged: function(newValue) {
                root.niriBorderOpacityValue = newValue;
            }
            onSliderDragFinished: function(finalValue) {
                root.saveValue("niriBorderOpacity", finalValue);
            }
        }

        StyledText {
            visible: root.niriBorderModeValue === "role"
            text: "Palette role"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DDropdown {
            width: parent.width
            visible: root.niriBorderModeValue === "role"
            currentValue: root.labelForValue(root.niriBorderRoleOptions, root.niriBorderRoleValue)
            options: root.niriBorderRoleOptions.map(function(o) {
                return o.label;
            })
            optionColorMap: root.colorMapFromOptions(root.niriBorderRoleOptions)
            onValueChanged: function(label) {
                const role = root.valueForLabel(root.niriBorderRoleOptions, label);
                if (role && role !== root.niriBorderRoleValue) {
                    root.niriBorderRoleValue = role;
                    root.saveValue("niriBorderRole", role);
                }
            }
        }

        StyledText {
            visible: root.niriBorderModeValue === "gradient"
            text: "Gradient second color (from primary)"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DDropdown {
            width: parent.width
            visible: root.niriBorderModeValue === "gradient"
            currentValue: root.labelForValue(root.niriBorderGradientToOptions, root.niriBorderGradientToValue)
            options: root.niriBorderGradientToOptions.map(function(o) {
                return o.label;
            })
            optionColorMap: root.colorMapFromOptions(root.niriBorderGradientToOptions)
            onValueChanged: function(label) {
                const role = root.valueForLabel(root.niriBorderGradientToOptions, label);
                if (role && role !== root.niriBorderGradientToValue) {
                    root.niriBorderGradientToValue = role;
                    root.saveValue("niriBorderGradientTo", role);
                }
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: root.niriBorderModeValue !== "off" && CompositorService.compositor === "niri"
                && typeof SettingsData.runDmsMatugenTemplates !== "undefined"
                && (!SettingsData.runDmsMatugenTemplates || SettingsData.matugenTemplateNiri === false)

            StyledText {
                width: parent.width
                text: "The Dux Niri color export is disabled. The border can reuse an older highlight or skip the override if no palette exists. Enable Run DMS templates and Niri below (or in Dux Wallpaper & colors → App theming) to follow new colors."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.warning !== undefined ? Theme.warning : Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

            Flow {
                width: parent.width
                spacing: Theme.spacingS

                DButton {
                    visible: !SettingsData.runDmsMatugenTemplates
                    variant: "tonal"
                    buttonHeight: 32
                    iconName: "play_arrow"
                    text: "Enable Run DMS templates"
                    onClicked: SettingsData.set("runDmsMatugenTemplates", true)
                }

                DButton {
                    visible: SettingsData.matugenTemplateNiri === false
                    variant: "tonal"
                    buttonHeight: 32
                    iconName: "border_color"
                    text: "Enable Niri template"
                    onClicked: SettingsData.set("matugenTemplateNiri", true)
                }
            }

        }

    }

    SectionHeader {
        text: "Companion assets"
    }

    StyledText {
        width: parent.width
        text: "Optional companion integrations:\n• Zotero 10 (github.com/arqueon/zotero-dux-theme/releases — download dux-theme@arqueon.org.xpi separately): synchronizes Dux Matugen colors, light/dark mode, uniformListBg, reader page themes, and typography in hot; reload-application-theme.sh notifies 127.0.0.1:23119/dux-theme/reload only when the add-on is detected in a local Zotero profile.\n• Strata (assets/strata/strata-theme.toml — github.com/arqueon/strata-extras): Matugen template generating ~/.config/strata/themes/matugen.toml; Strata watches its themes folder and reloads automatically on its own.\n• Trilium Notes 0.106+ (assets/trilium/): Matugen template plus trilium-matugen-sync, which uploads a per-machine theme through ETAPI and reloads it live; select it once in Options → Appearance.\n• Plannotator (assets/plannotator/), Quarto (assets/quarto/), herdr (assets/herdr/) and fuzzel (assets/fuzzel/): Matugen templates with setup notes in each folder.\n• Orca: github.com/arqueon/orca-dux-matugen (see assets/orca/)."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }


    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
