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
        text: "GTK theme"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "GTK theme — light mode"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Installed GTK theme used when Dux is in light mode. 'auto' matches an installed variant; 'preserve' keeps the current theme."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: root.gtkThemeLightValue
            options: root.installedGtkThemes
            onValueChanged: function(value) {
                if (value && value !== root.gtkThemeLightValue) {
                    root.gtkThemeLightValue = value;
                    root.saveValue("gtkThemeLight", value);
                }
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "GTK theme — dark mode"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Installed GTK theme used when Dux is in dark mode (Dracula, Matcha, Breeze, etc.)"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: root.gtkThemeDarkValue
            options: root.installedGtkThemes
            onValueChanged: function(value) {
                if (value && value !== root.gtkThemeDarkValue) {
                    root.gtkThemeDarkValue = value;
                    root.saveValue("gtkThemeDark", value);
                }
            }
        }

    }

    // Not a Qt setting: it drives the GTK CSS import *and* the Qt palette, and
    // used to sit wedged between the two Qt dropdowns.
    ToggleSetting {
        id: matugenColorsToggle
        settingKey: "applyMatugenColors"
        label: "Apply Dux Matugen colors"
        description: "Import Dux dynamic colors over the selected GTK theme and expose DankMatugen.colors to compatible Qt routes. A fixed same-author Kvantum pair such as Matcha keeps its own colors by design."
        defaultValue: true
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: matugenColorsToggle.value && typeof SettingsData.runDmsMatugenTemplates !== "undefined"
            && (!SettingsData.runDmsMatugenTemplates || SettingsData.matugenTemplateGtk === false || SettingsData.matugenTemplateKcolorscheme === false)

        StyledText {
            width: parent.width
            text: "A Dux color export used here is disabled. Existing files can retain an older palette. Theme Sync leaves your template choices unchanged until you enable them below (or in Dux Wallpaper & colors → App theming)."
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
                visible: SettingsData.matugenTemplateGtk === false
                variant: "tonal"
                buttonHeight: 32
                iconName: "palette"
                text: "Enable GTK template"
                onClicked: SettingsData.set("matugenTemplateGtk", true)
            }

            DButton {
                visible: SettingsData.matugenTemplateKcolorscheme === false
                variant: "tonal"
                buttonHeight: 32
                iconName: "color_lens"
                text: "Enable KDE ColorScheme template"
                onClicked: SettingsData.set("matugenTemplateKcolorscheme", true)
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        enabled: matugenColorsToggle.value
        opacity: enabled ? 1 : 0.45

        StyledText {
            text: "Dark surface depth"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Adjust dark-mode application backgrounds across GTK 3/4, Flatpak, Qt 5/6, KDE, and Kvantum. Fixes very dark Tone 4–12 surfaces in Expressive/Bold (2025/Dux) and flattens KDE's Tone 4 surfaces into a clear View < Window/Header < Button/Card hierarchy without affecting Light mode."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.appSurfaceDepthOptions, root.appSurfaceDepthValue)
            options: root.appSurfaceDepthOptions.map(function(o) {
                return o.label;
            })
            onValueChanged: function(label) {
                const depth = root.valueForLabel(root.appSurfaceDepthOptions, label);
                if (depth && depth !== root.appSurfaceDepthValue) {
                    root.appSurfaceDepthValue = depth;
                    root.saveValue("appSurfaceDepth", depth);
                }
            }
        }

        StyledText {
            text: "App background tint"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Control chroma and tint source for application surfaces in both dark and light modes (for example, give Bold/2021 an Expressive 2025 wash, neutralize 2025's tint, or tint using Secondary/Tertiary) while keeping Material palette and text contrast intact."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.appSurfaceTintOptions, root.appSurfaceTintValue)
            options: root.appSurfaceTintOptions.map(function(o) {
                return o.label;
            })
            optionColorMap: root.colorMapFromOptions(root.appSurfaceTintOptions)
            onValueChanged: function(label) {
                const tint = root.valueForLabel(root.appSurfaceTintOptions, label);
                if (tint && tint !== root.appSurfaceTintValue) {
                    root.appSurfaceTintValue = tint;
                    root.saveValue("appSurfaceTint", tint);
                }
            }
        }

        StyledText {
            width: parent.width
            visible: root.appSurfaceDepthValue !== "dux" || root.appSurfaceTintValue !== "dux"
            text: "Active: " + root.labelForValue(root.appSurfaceDepthOptions, root.appSurfaceDepthValue) + " · " + root.labelForValue(root.appSurfaceTintOptions, root.appSurfaceTintValue) + ". Applies via ~/.config/gtk-{3,4}.0/dms-theme-sync-surfaces.css, derived KDE/Qt schemes, and Kvantum without modifying Dux Shell."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: matugenColorsToggle.value && root.appSurfaceTintValue !== "dux"
                && typeof SettingsData.matugenSurfaceTint === "string"
                && SettingsData.matugenSurfaceTint !== "" && SettingsData.matugenSurfaceTint !== "off"

            StyledText {
                width: parent.width
                text: "Double surface tint active: Dux 2.2 is already tinting its palette surfaces (" + SettingsData.matugenSurfaceTint + ", used by Dux Files, Mail and Calendar), while App background tint above applies a second OKLab override to GTK, Qt and KDE. Switch App background tint to 'Dux default' so every framework shares Dux's surface tint."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.warning !== undefined ? Theme.warning : Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

            DButton {
                variant: "tonal"
                buttonHeight: Theme.buttonHeightS !== undefined ? Theme.buttonHeightS : 32
                iconName: "restart_alt"
                text: "Use Dux default app tint"
                onClicked: {
                    root.appSurfaceTintValue = "dux";
                    root.saveValue("appSurfaceTint", "dux");
                }
            }
        }

    }

    ToggleSetting {
        id: uniformToggle

        settingKey: "uniformListBg"
        label: "Uniform list backgrounds"
        description: "Remove the alternating row colors in file lists (Dolphin details view and friends) on every surface the plugin manages"
        defaultValue: false
        onValueChanged: root.uniformListBgValue = value
    }

    SectionHeader {
        text: "GTK ↔ Qt synchronization"
    }

    StyledText {
        width: parent.width
        // The probe fills in after a moment; until then say nothing rather than
        // something wrong.
        text: {
            if (!root.probeQt6ct)
                return "Probing what this machine can do…";

            const parts = [];
            if (root.probeQt6ct === "kde" && root.probeQt6ctLoadable === "no")
                parts.push("qt6ct-kde ABI mismatch ⚠ (installed on disk, but Qt 6 rejected libqt6ct.so — rebuild qt6ct-kde against the running Qt 6)");
            else
                parts.push(root.probeQt6ct === "kde" ? "qt6ct-kde ✓ (reads the Dux palette directly)" : "stock qt6ct (cannot read the Dux .colors palette — qt6ct-kde fixes that)");
            parts.push(root.probeKvantum === "yes" ? "Kvantum ✓" : "Kvantum not installed");
            if (root.probeNativePair && root.probeNativePair !== "none")
                parts.push("native Qt pair for " + root.probeGtk + ": " + root.probeNativePair);
            else if (root.probeNativeMissing && root.probeNativeMissing !== "none")
                parts.push("native Qt pair for " + root.probeGtk + " is incomplete (missing " + root.probeNativeMissing + ")");
            if (root.probePair && root.probePair !== "none")
                parts.push("Kvantum pair for " + root.probeGtk + ": " + root.probePair);
            else if (root.probeKvantum === "yes")
                parts.push("no Kvantum pair for " + root.probeGtk);
            return "Detected: " + parts.join(" · ");
        }
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StyledText {
        width: parent.width
        visible: root.dmsQtTemplates
        text: root.deferQtColors ? "Dux's Qt engine is the active Qt platform theme, so it paints Qt apps with Dux's palette. Theme Sync leaves the Qt palette alone and keeps widget style, fonts, icons and the KDE colour scheme in sync." : "Dux's Qt templates are on. They write their own colors/matugen.conf and do not touch the palette Theme Sync points Qt and KDE at, so both can stay enabled: Theme Sync keeps those palettes in step with Dux on every wallpaper change."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StyledText {
        width: parent.width
        visible: root.qtengineActive
        text: "Dux's Qt engine (qtengine) is active on this session. Theme Sync now writes UI and monospace font families, sizes, weight, icon theme, widget style, and any derived surface/uniform scheme into ~/.config/qtengine/config.json alongside Dux's own palette export."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StyledText {
        width: parent.width
        visible: root.probeQt6ct === "kde" && root.probeQt6ctLoadable === "no"
        text: "Qt 6 cannot load libqt6ct.so (typically after a Qt minor upgrade such as 6.11 → 6.12). Until qt6ct-kde is rebuilt against the active Qt 6 version, Qt 6 applications fall back to hicolor icons and default Fusion styling."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.warning !== undefined ? Theme.warning : Theme.error
        wrapMode: Text.WordWrap
    }
    // 200 px column next to the label, and these option labels are sentences.
    // The full-width pattern below (own title + description, compact dropdown
    // stretched to the row) is the same one the GTK theme selectors use, and
    // the popup inherits the trigger's width, so the options finally fit.
    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Synchronization route"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Choose the objective for Qt. 'Automatic' prioritizes visual fidelity with GTK, re-evaluated on every apply: native Breeze → a same-author Kvantum pair such as Matcha → Kvantum rendered from Dux → Fusion with the Dux palette → follow GTK. Select 'Dynamic wallpaper colors — Fusion' when wallpaper colors matter more than preserving Matcha's fixed Qt design. Every route except 'Manual' overrides the platform theme and widget style below. Changing that widget style is a process boundary: configuration is applied immediately, but open Qt applications may need a restart to rebuild the whole window."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.qtSyncModeOptions, root.qtSyncModeValue)
            options: root.qtSyncModeOptions.map(function(o) {
                return o.label;
            })
            onValueChanged: function(label) {
                const value = root.valueForLabel(root.qtSyncModeOptions, label);
                if (value && value !== root.qtSyncModeValue) {
                    root.qtSyncModeValue = value;
                    root.saveValue("qtSyncMode", value);
                }
            }
        }

    }

    SectionHeader {
        text: "Qt applications"
    }

    StyledText {
        width: parent.width
        visible: root.qtSyncModeValue !== "manual"
        text: "The synchronization route above is not 'Manual', so it decides the platform theme and widget style — the two options below are written but then overridden on every apply. Palette, fonts and icons can refresh in place; a different widget style is completed on the next application start."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.warning !== undefined ? Theme.warning : Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Qt5/Qt6 platform theme"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: {
                // Where QT_QPA_PLATFORMTHEME actually lands depends on the compositor:
                // on Niri the plugin writes a KDL include and environment.d is NOT
                // used, so naming only environment.d here was wrong on the very
                // machines this runs on.
                const c = (typeof CompositorService !== "undefined" && CompositorService.compositor) || "";
                let where;
                if (c === "niri")
                    where = "On niri it is written to ~/.config/niri/dms-theme-sync.kdl (included from config.kdl); environment.d is not used";
                else if (c === "hyprland")
                    where = "On Hyprland it is written to environment.d plus a Hyprland include";
                else
                    where = "It is written to environment.d (systemd user session)";
                return "Only platform themes this machine has and that make sense on a Dux desktop are listed (sandbox aliases and Plasma's are filtered out). Controls QT_QPA_PLATFORMTHEME. " + where + ". Apps started after the next apply pick it up; already-running ones need a restart. Keep 'Leave to my environment' if you already set the variable yourself. Only 'Dux palette' reads qt5ct/qt6ct.conf — under gtk3 the widget style below is ignored.";
            }
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.qtPlatformThemeOptions, root.qtPlatformThemeValue)
            options: root.qtPlatformThemeOptions.map(function(o) {
                return o.label;
            })
            onValueChanged: function(label) {
                const value = root.valueForLabel(root.qtPlatformThemeOptions, label);
                if (value && value !== root.qtPlatformThemeValue) {
                    root.qtPlatformThemeValue = value;
                    root.saveValue("qtPlatformTheme", value);
                }
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Qt widget style"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Styles Qt can actually load here, as reported by qtdiag. Written to qt5ct.conf and qt6ct.conf, which only the qt5ct/qt6ct platform theme reads. 'Auto' picks Kvantum when it is installed and the platform theme reads those files, and otherwise writes no style at all. Changing this value updates configuration now but requires restarting open Qt applications for a complete, consistent result."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.qtStyleOptions, root.qtStyleValue)
            options: root.qtStyleOptions.map(function(o) {
                return o.label;
            })
            onValueChanged: function(label) {
                const value = root.valueForLabel(root.qtStyleOptions, label);
                if (value && value !== root.qtStyleValue) {
                    root.qtStyleValue = value;
                    root.saveValue("qtStyle", value);
                }
            }
        }

    }


    ToggleSetting {
        settingKey: "syncKvantum"
        label: "Generate a Kvantum theme from the Dux palette"
        description: "Kvantum draws Qt widgets from an SVG and takes its colours from its own theme, not from the qt5ct/qt6ct palette — so selecting the kvantum style without giving it a theme does not add Material You to Qt, it removes it. When on, the plugin renders ~/.config/Kvantum/DankMatugen/ from the Dux colours (both the .kvconfig and the recoloured .svg) and selects it. Only has an effect when the Qt widget style is 'kvantum'. In the 'Automatic' synchronization route this toggle also gates the Dux-palette-Kvantum step; a native Qt pair or paired Kvantum theme always wins over the render, because pairing means both halves come from one design."
        defaultValue: false
    }


    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
