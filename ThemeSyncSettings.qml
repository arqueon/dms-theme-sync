import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services

PluginSettings {
    id: root

    property string currentTab: "appearance"
    property bool showTabBar: true
    property bool uniformListBgValue: false
    property bool applyFontScaleValue: false

    property var installedGtkThemes: ["auto", "preserve"]
    property var installedFonts: [SettingsData.fontFamily || "sans-serif"]
    property var installedMonoFonts: [SettingsData.monoFontFamily || "monospace"]
    property var installedRegistryThemes: []
    property bool showSurfaceRoles: false
    // Dux 2.0 added a third Material specification, "dms": the 2025 palette with
    // a raised accent chroma. Probing for settings/properties introduced in 2.0
    // keeps the panel loadable on 1.5/1.6, where offering "dms" would write a
    // value the installed matugen rejects.
    readonly property bool dms20: typeof SettingsData.containerSaturation !== "undefined" || typeof Theme.selectedContainer !== "undefined"
    readonly property bool isDynamicTheme: Theme.currentThemeName === "dynamic" && Theme.currentThemeCategory !== "registry"
    readonly property bool specControlAvailable: typeof SettingsData.matugenSpec !== "undefined" && typeof SettingsData.setMatugenSpec === "function" && Theme.matugenAvailable
    readonly property string materialSpec: specControlAvailable ? (SettingsData.matugenSpec || "2021") : "2021"
    // 2025 and the 2.0 bold variant share the 0..100 contrast range; only the
    // 2021 generator accepts negative values.
    readonly property bool modernSpec: materialSpec !== "2021"
    readonly property var specOptions: {
        const opts = [{
            "label": "Standard (2021)",
            "value": "2021"
        }, {
            "label": "Expressive (2025)",
            "value": "2025"
        }];
        if (dms20)
            opts.push({
                "label": "Bold (Dux 2025)",
                "value": "dms"
            });
        return opts;
    }
    readonly property var specLabels: specOptions.map(function(o) {
        return o.label;
    })
    readonly property int specIndex: {
        for (let i = 0; i < specOptions.length; i++) {
            if (specOptions[i].value === materialSpec)
                return i;
        }
        return 0;
    }
    readonly property bool sourceModeAvailable: typeof SettingsData.matugenSourceMode !== "undefined" && typeof SettingsData.setMatugenSourceMode === "function" && typeof Theme !== "undefined" && Theme.availableSourceModes !== undefined && Theme.matugenAvailable
    readonly property var sourceModeOptions: sourceModeAvailable ? Theme.availableSourceModes : []
    readonly property var sourceModeLabels: sourceModeOptions.map(function(o) {
        return o.label;
    })
    readonly property string sourceModeLabel: {
        if (!sourceModeAvailable)
            return "";
        const mode = Theme.getSourceMode(SettingsData.matugenSourceMode);
        return mode ? mode.label : (SettingsData.matugenSourceMode || "");
    }
    readonly property bool seedColorAvailable: typeof SettingsData.matugenSeedColor !== "undefined" && typeof SettingsData.setMatugenSeedColor === "function"
    readonly property bool customSeed: seedColorAvailable && !!SettingsData.matugenSeedColor
    readonly property color defaultSeedColor: (typeof Theme !== "undefined" && !Theme.rawWallpaperPath) ? (Theme.materialWallpaperSeed || Theme.primary) : (typeof Theme !== "undefined" && typeof Theme.getMatugenColor === "function" ? Theme.getMatugenColor("source_color", Theme.primary) : Theme.primary)
    readonly property bool smartModeAvailable: typeof SettingsData.matugenSmartMode !== "undefined" && typeof SettingsData.setMatugenSmartMode === "function"
    readonly property bool matugenSmartCapable: smartModeAvailable && typeof Theme !== "undefined" && Theme.matugenAvailable && root.isDynamicTheme && (typeof DMSService === "undefined" || DMSService.matugenSmartSupported !== false)
    readonly property var autoScheduleModes: matugenSmartCapable ? ["manual", "time", "location", "wallpaper"] : ["manual", "time", "location"]
    readonly property var autoScheduleLabels: ["Manual", "Schedule", "Location", "Wallpaper"].slice(0, autoScheduleModes.length)
    readonly property string autoScheduleMode: {
        if (smartModeAvailable && SettingsData.matugenSmartMode)
            return "wallpaper";
        if (typeof SessionData === "undefined" || !SessionData.themeModeAutoEnabled)
            return "manual";
        return SessionData.themeModeAutoMode === "location" ? "location" : "time";
    }
    readonly property bool targetMonitorAvailable: typeof SettingsData.matugenTargetMonitor !== "undefined" && typeof SettingsData.setMatugenTargetMonitor === "function"
    readonly property bool generateAtStartupAvailable: typeof SettingsData.generateThemeAtStartup !== "undefined"
    readonly property bool terminalOpacityAvailable: typeof SettingsData.terminalOpacity !== "undefined"
    readonly property bool terminalsAlwaysDarkAvailable: typeof SettingsData.terminalsAlwaysDark !== "undefined"
    readonly property bool syncModeWithPortalAvailable: typeof SettingsData.syncModeWithPortal !== "undefined"
    readonly property bool terminalPaletteAvailable: typeof SettingsData.terminalPalette !== "undefined"
    // Dux exposes the wallpaper tint as an intensity ladder (Low/Medium/High
    // next to the untinted default) since 2.1; the plugin mirrors all four.
    readonly property var terminalPaletteOptions: [{
        "label": "Tonal — distinct ANSI colors (recommended)",
        "value": "default"
    }, {
        "label": "Soft — slight wallpaper tint (low)",
        "value": "low"
    }, {
        "label": "Medium — moderate wallpaper tint",
        "value": "medium"
    }, {
        "label": "Vibrant — shift ANSI accents toward primary",
        "value": "high"
    }]
    readonly property var terminalPaletteLabels: terminalPaletteOptions.map(function(o) {
        return o.label;
    })
    readonly property bool dms21: typeof SettingsData.interfaceStyle !== "undefined" || typeof SettingsData.density !== "undefined"
    // Probe features individually so older shells can load the same panel.
    readonly property bool dux22Icons: typeof SettingsData.iconFolderRecolor !== "undefined"
    readonly property bool nativeFolderRecolor: dux22Icons && !!SettingsData.iconFolderRecolor
    readonly property bool hasProfiles: typeof PopoutService.toggleProfilePicker === "function"
    readonly property bool dux22ColorAppIcons: !SettingsData.iconAppStyle || SettingsData.iconAppStyle === "color"
    readonly property bool dux22TiledAppIcons: dux22ColorAppIcons || SettingsData.iconAppStyle === "tinted"
    readonly property bool dux22TileStyled: dux22TiledAppIcons && (SettingsData.iconTileColor === "app" || (SettingsData.iconTileColor === "edge" && SettingsData.iconAppStyle === "tinted"))
    readonly property bool interfaceStyleAvailable: typeof SettingsData.interfaceStyle !== "undefined"
    readonly property bool densityAvailable: typeof SettingsData.density !== "undefined"
    readonly property bool sectionDividerAvailable: typeof SettingsData.sectionDividerOpacity !== "undefined"
    readonly property var densityOptions: [{
        "label": "Spacious",
        "value": "spacious"
    }, {
        "label": "Comfortable",
        "value": "comfortable"
    }, {
        "label": "Compact",
        "value": "compact"
    }, {
        "label": "Dense",
        "value": "dense"
    }]
    readonly property var densityLabels: densityOptions.map(function(o) {
        return o.label;
    })
    readonly property bool radiusAvailable: typeof SettingsData.radiusMode !== "undefined" && typeof SettingsData.fixedRadius !== "undefined"
    readonly property bool fixedRadiusMode: radiusAvailable && SettingsData.radiusMode === "fixed"
    readonly property bool screenCornersAvailable: typeof SettingsData.screenCornersEnabled !== "undefined" && typeof SettingsData.screenCornerRadius !== "undefined"
    readonly property bool shellAccentAvailable: typeof SettingsData.containerSaturation !== "undefined" || typeof SettingsData.buttonColorMode !== "undefined" || typeof SettingsData.controlCenterTileColorMode !== "undefined"
    readonly property bool surfaceRolesAvailable: typeof SettingsData.hostSurfaceColor !== "undefined" && typeof SettingsData.cardSurfaceColor !== "undefined"
    readonly property bool duxFontWeightAvailable: typeof SettingsData.fontWeight !== "undefined"
    readonly property bool duxFontScaleAvailable: typeof SettingsData.fontScale !== "undefined"
    // Dux 2.0 can write qt5ct/qt6ct/qtengine colour files itself, on every palette
    // regeneration; the panel says which palette each side owns.
    readonly property bool dmsQtTemplates: typeof SettingsData.runDmsMatugenTemplates !== "undefined" && SettingsData.runDmsMatugenTemplates && (SettingsData.matugenTemplateQt5ct !== false || SettingsData.matugenTemplateQt6ct !== false || SettingsData.matugenTemplateQtengine !== false)
    readonly property bool dmsKdeTemplate: typeof SettingsData.runDmsMatugenTemplates !== "undefined" && SettingsData.runDmsMatugenTemplates && SettingsData.matugenTemplateKcolorscheme !== false
    // Mirrors ThemeSyncService: only an active Qt engine takes the Qt palette.
    readonly property bool deferQtColors: qtengineActive && !uniformListBgValue && appSurfaceDepthValue === "dux" && appSurfaceTintValue === "dux"
    readonly property bool deferKdeColors: false
    readonly property bool qtengineActive: typeof SettingsData.qtengineActive !== "undefined" && SettingsData.qtengineActive
    readonly property bool hasDmsIconThemes: typeof SettingsData !== "undefined" && Array.isArray(SettingsData.availableIconThemes) && SettingsData.availableIconThemes.some(function(name) {
        return name && name !== "System Default";
    })
    property var fallbackIconThemes: [SettingsData.iconTheme || "System Default"]
    readonly property var installedIconThemes: {
        const names = (hasDmsIconThemes ? SettingsData.availableIconThemes : fallbackIconThemes).filter(name =>
            !/-dms-[0-9a-f]{8}$/.test(name) && !name.endsWith("-DankFolders") && name !== "dux-icons");
        if (iconPacks.generatorReady)
            names.unshift("dux-icons");
        if (iconThemePerMode)
            names.push(iconThemeLight);
        return mergeCurrentIntoList(names, iconThemeDark);
    }
    readonly property alias packs: iconPacks
    property bool editLightIcons: SessionData.isLightMode
    readonly property string editedIconTheme: iconThemePerMode && editLightIcons ? iconThemeLight : iconThemeDark

    ThemeSyncIconPacks {
        id: iconPacks

        active: root.dux22Icons && root.currentTab === "icons" && root.visible
        themeName: root.editedIconTheme
        mode: (root.iconThemePerMode ? root.editLightIcons : SessionData.isLightMode) ? "light" : "dark"
        generation: root.dux22Icons ? SettingsData.iconFolderState?.applied || "" : ""
    }
    property string iconThemeValue: SettingsData.iconTheme || "System Default"
    property string requestedIconTheme: ""
    property bool requestedIconThemeLight: false
    property string iconThemeSelectionStatus: ""
    // Qt platform themes and widget styles, as reported by Qt itself. These used
    // to be hardcoded lists, which offered names this machine may not have and
    // hid the ones it does. The defaults below are the two synthetic entries plus
    // what Qt always builds in, so the dropdowns are usable if qtdiag is absent.
    property var availableQtPlatformThemes: ["preserve", "qtct"]
    property var availableQtStyles: ["preserve", "Fusion", "Windows"]
    // Only Papirus ships the folder colour variants the accent sync needs. Once
    // the overlay is applied, SettingsData.iconTheme is the overlay, so test the
    // base theme rather than the applied one.
    readonly property bool iconThemePerMode: typeof SettingsData.iconThemePerMode !== "undefined" ? SettingsData.iconThemePerMode : false
    readonly property string iconThemeDark: typeof SettingsData.iconThemeDark !== "undefined" ? SettingsData.iconThemeDark : (SettingsData.iconTheme || "System Default")
    readonly property string iconThemeLight: typeof SettingsData.iconThemeLight !== "undefined" ? SettingsData.iconThemeLight : (SettingsData.iconTheme || "System Default")
    readonly property bool pickedDuxIcons: dux22Icons && editedIconTheme === "dux-icons"
    readonly property bool iconThemeSupportsFolderColor: (SettingsData.iconTheme || "").replace(/-DankFolders$/, "").indexOf("Papirus") === 0
    readonly property bool iconThemeDarkSupportsFolderColor: iconThemeDark.replace(/-DankFolders$/, "").indexOf("Papirus") === 0
    readonly property bool iconThemeLightSupportsFolderColor: iconThemeLight.replace(/-DankFolders$/, "").indexOf("Papirus") === 0
    readonly property var installedPapirusThemes: installedIconThemes.filter(function(name) {
        return name.indexOf("Papirus") === 0 && !name.endsWith("-DankFolders");
    })
    readonly property bool papirusInstalled: installedPapirusThemes.length > 0
    readonly property string preferredPapirusTheme: installedPapirusThemes.indexOf("Papirus-Dark") !== -1 ? "Papirus-Dark" : (installedPapirusThemes.indexOf("Papirus") !== -1 ? "Papirus" : (installedPapirusThemes[0] || ""))
    readonly property bool anyIconModeSupportsFolderColor: iconThemePerMode ? (iconThemeDarkSupportsFolderColor || iconThemeLightSupportsFolderColor) : iconThemeSupportsFolderColor
    readonly property string folderColorCapabilityReason: iconThemeSupportsFolderColor ? (iconThemePerMode ? "Ready in the current mode. Dark: " + iconThemeDark + "; light: " + iconThemeLight + "." : "ready") : (papirusInstalled ? "Papirus is installed, but the current " + (SessionData.isLightMode ? "light" : "dark") + " mode uses " + (SettingsData.iconTheme || "System Default") + "." : "Papirus is not installed.")
    readonly property bool hasDmsCursorThemes: typeof SettingsData !== "undefined" && Array.isArray(SettingsData.availableCursorThemes) && SettingsData.availableCursorThemes.some(function(name) {
        return name && name !== "System Default";
    })
    property var fallbackCursorThemes: [(SettingsData.cursorSettings && SettingsData.cursorSettings.theme) || "System Default"]
    readonly property var installedCursorThemes: root.mergeCurrentIntoList(hasDmsCursorThemes ? SettingsData.availableCursorThemes : fallbackCursorThemes, (SettingsData.cursorSettings && SettingsData.cursorSettings.theme) || "System Default")
    property string niriBorderModeValue: "off"
    property int niriBorderOpacityValue: 70
    property string niriBorderRoleValue: "secondary"
    property string niriBorderGradientToValue: "secondary"
    property string appSurfaceDepthValue: "dux"
    property string appSurfaceTintValue: "dux"
    // What the --probe-qt run found on this machine; drives the route
    // descriptions so the user picks between things that actually exist here.
    property string probeQt6ct: ""
    property string probeKvantum: ""
    property string probeGtk: ""
    property string probePair: ""
    property string probeNativePair: ""
    property string probeNativeMissing: ""
    property string qtSyncModeValue: "manual"
    property string qtPlatformThemeValue: "preserve"
    property string qtStyleValue: "Fusion"
    property var snapshots: []
    property var snapshotNames: ({
    })
    // Plugin-owned values. Loaded from / saved to plugin data directly so the
    // controls reflect the stored choice even before option lists finish loading.
    property string gtkThemeLightValue: "auto"
    property string gtkThemeDarkValue: "auto"
    property string documentFontValue: ""
    property string selectedSnapshot: ""
    property string snapshotActionStatus: ""
    property string flatpakDiagnosticStatus: "Not checked"
    property bool flatpakDiagnosticBusy: false
    property int regularFontSizeValue: 11
    property int monoFontSizeValue: 12
    property int documentFontSizeValue: 11
    property int backupRetentionValue: 10
    // Dux color themes, mirrored from the live Dux API. These act on Dux directly,
    // exactly like the Dux Settings "Theme" tab.
    readonly property var dmsThemeOptions: {
        const opts = [{
            "label": "Dynamic (Dux palette)",
            "value": "dynamic"
        }];
        // getAvailableThemes() can be empty while StockThemes is still being
        // initialised.  A function call does not expose that dependency to the
        // QML binding engine, so the expression would then stay empty for the
        // lifetime of this settings component.  These are the same stable
        // generic themes offered by Dux's native ThemeColorsTab.
        let names = (typeof Theme !== "undefined" && Theme.getAvailableThemes) ? Theme.getAvailableThemes() : [];
        if (!names || names.length === 0)
            names = ["blue", "purple", "green", "orange", "red", "cyan", "pink", "amber", "coral", "monochrome"];

        for (let i = 0; i < names.length; i++) {
            const colors = Theme.getThemeColors(names[i]);
            opts.push({
                "label": (colors && colors.name) ? colors.name : names[i],
                "value": names[i]
            });
        }
        return opts;
    }
    readonly property var dmsThemeLabels: dmsThemeOptions.map(function(o) {
        return o.label;
    })
    readonly property var qtSyncModeOptions: [{
        "label": "Manual — use the Qt applications options below",
        "value": "manual"
    }, {
        "label": "Automatic — visual fidelity with GTK",
        "value": "auto"
    }, {
        "label": "GTK–Qt twin theme (native Qt or Kvantum)",
        "value": "pair"
    }, {
        "label": "Kvantum rendered from the Dux palette",
        "value": "kvantum"
    }, {
        "label": "Dynamic wallpaper colors — Fusion (qt6ct-kde)",
        "value": "kcolorscheme"
    }, {
        "label": "Follow the GTK theme (gtk3)",
        "value": "gtk3"
    }]
    readonly property var qtPlatformThemeOptions: availableQtPlatformThemes.map(function(name) {
        if (name === "auto")
            return {
            "label": "Auto (Kvantum if installed, else follow GTK)",
            "value": "auto"
        };

        if (name === "preserve")
            return {
            "label": "Leave to my environment (recommended)",
            "value": "preserve"
        };

        if (name === "qtct")
            return {
            "label": "Plugin sets Dux palette (qt5ct/qt6ct)",
            "value": "qtct"
        };

        if (name === "gtk3")
            return {
            "label": "Plugin sets Follow GTK (gtk3)",
            "value": "gtk3"
        };

        if (name === "xdgdesktopportal")
            return {
            "label": "Portal only: dark/light + accent, no style (xdgdesktopportal)",
            "value": "xdgdesktopportal"
        };

        return {
            "label": name,
            "value": name
        };
    })
    readonly property var qtStyleOptions: availableQtStyles.map(function(name) {
        if (name === "auto")
            return {
            "label": "Auto (Kvantum if installed and readable)",
            "value": "auto"
        };

        if (name === "preserve")
            return {
            "label": "Preserve current style",
            "value": "preserve"
        };

        return {
            "label": name,
            "value": name
        };
    })
    // Same filter as Dux 2.0's own picker (MatugenPreviewService.schemeOptions):
    // the 2025 and Bold generators only take the spec2025 schemes, and
    // scheme-smart needs a matugen that reports smart support. Older shells
    // lack those fields, so the list stays whole there.
    readonly property var matugenSchemeOptions: {
        const all = (typeof Theme !== "undefined" && Theme.availableMatugenSchemes) ? Theme.availableMatugenSchemes : [];
        if (!root.dms20)
            return all;
        const smartSupported = typeof DMSService !== "undefined" && DMSService.matugenSmartSupported === true;
        return all.filter(function(o) {
            if (o.value === "scheme-smart" && !smartSupported)
                return false;
            return !root.modernSpec || o.spec2025 === true;
        });
    }
    readonly property var matugenSchemePreviewOptions: {
        if (typeof MatugenPreviewService !== "undefined" && MatugenPreviewService.schemeOptions && MatugenPreviewService.schemeOptions.length > 0)
            return MatugenPreviewService.schemeOptions;
        return matugenSchemeOptions;
    }
    readonly property var activeRegistryTheme: {
        const file = SettingsData.customThemeFile;
        if (Theme.currentThemeCategory !== "registry" || Theme.currentTheme !== "custom" || !file)
            return null;
        for (let i = 0; i < installedRegistryThemes.length; i++) {
            const t = installedRegistryThemes[i];
            if (file.endsWith((t.sourceDir || t.id) + "/theme.json"))
                return t;
        }
        return null;
    }
    readonly property var niriBorderModeOptions: [{
        "label": "Dux default (pure primary)",
        "value": "off"
    }, {
        "label": "Softened Dux primary (alpha)",
        "value": "soften"
    }, {
        "label": "Palette role (secondary / outline / container)",
        "value": "role"
    }, {
        "label": "Dynamic palette gradient (primary → role)",
        "value": "gradient"
    }]
    readonly property var niriBorderRoleOptions: [{
        "label": "Secondary",
        "value": "secondary",
        "color": Theme.secondary
    }, {
        "label": "Tertiary",
        "value": "tertiary",
        "color": Theme.tertiary
    }, {
        "label": "Outline",
        "value": "outline",
        "color": Theme.outline
    }, {
        "label": "Primary container",
        "value": "primary_container",
        "color": Theme.primaryContainer
    }, {
        "label": "Surface variant",
        "value": "surface_variant",
        "color": Theme.surfaceVariant
    }]
    readonly property var niriBorderGradientToOptions: [{
        "label": "Secondary",
        "value": "secondary",
        "color": Theme.secondary
    }, {
        "label": "Tertiary",
        "value": "tertiary",
        "color": Theme.tertiary
    }, {
        "label": "Primary container",
        "value": "primary_container",
        "color": Theme.primaryContainer
    }, {
        "label": "Outline",
        "value": "outline",
        "color": Theme.outline
    }]
    readonly property var appSurfaceDepthOptions: [{
        "label": "Dux default",
        "value": "dux"
    }, {
        "label": "Balanced (Adwaita / 2021)",
        "value": "balanced"
    }, {
        "label": "Charcoal (Breeze Dark)",
        "value": "charcoal"
    }, {
        "label": "Deep (OLED)",
        "value": "deep"
    }]
    readonly property var appSurfaceTintOptions: [{
        "label": "Dux default",
        "value": "dux",
        "color": Theme.surfaceContainer
    }, {
        "label": "Neutral (remove 2025 tint)",
        "value": "neutral",
        "color": Theme.outline
    }, {
        "label": "Subtle (soft accent wash)",
        "value": "subtle",
        "color": Theme.primaryContainer
    }, {
        "label": "Expressive (2025 style)",
        "value": "expressive",
        "color": Theme.primary
    }, {
        "label": "Secondary",
        "value": "secondary",
        "color": Theme.secondary
    }, {
        "label": "Tertiary",
        "value": "tertiary",
        "color": Theme.tertiary
    }]
    readonly property var shellButtonColorOptions: [{
        "label": "Primary",
        "value": "primary"
    }, {
        "label": "Primary Container",
        "value": "primaryContainer"
    }, {
        "label": "Secondary",
        "value": "secondary"
    }, {
        "label": "Surface Variant",
        "value": "surfaceVariant"
    }]
    readonly property var shellSurfaceColorOptions: [{
        "label": "Default",
        "value": "default"
    }, {
        "label": "Surface",
        "value": "s"
    }, {
        "label": "Surface Container",
        "value": "sc"
    }, {
        "label": "Surface High",
        "value": "sch"
    }, {
        "label": "Surface Highest",
        "value": "schh"
    }, {
        "label": "Inverse Surface",
        "value": "inverseSurface"
    }, {
        "label": "Primary Container",
        "value": "primaryContainer"
    }, {
        "label": "Secondary Container",
        "value": "secondaryContainer"
    }, {
        "label": "Tertiary Container",
        "value": "tertiaryContainer"
    }, {
        "label": "Custom",
        "value": "custom"
    }]
    readonly property var matugenSchemeLabels: matugenSchemeOptions.map(function(o) {
        return o.label;
    })
    readonly property var snapshotLabels: snapshots.map(function(id) {
        return root.formatSnapshot(id);
    })

    function mergeCurrentIntoList(list, currentValue) {
        const values = [];
        const seen = {};
        if (currentValue) {
            values.push(currentValue);
            seen[currentValue] = true;
        }
        if (Array.isArray(list)) {
            for (let i = 0; i < list.length; i++) {
                const v = list[i];
                if (v && !seen[v]) {
                    values.push(v);
                    seen[v] = true;
                }
            }
        }
        return values;
    }

    function iconThemeLabel(name) {
        return name === "dux-icons" ? "Dux Icons" : name;
    }

    function screenChoices() {
        const ids = [];
        const labels = [];
        const screens = Quickshell.screens || [];
        for (let i = 0; i < screens.length; i++) {
            const s = screens[i];
            if (!s || !s.name)
                continue;
            ids.push(s.name);
            labels.push(typeof SettingsData.getScreenDisplayName === "function" ? SettingsData.getScreenDisplayName(s) : s.name);
        }
        if (SettingsData.matugenTargetMonitor && ids.indexOf(SettingsData.matugenTargetMonitor) === -1) {
            ids.unshift(SettingsData.matugenTargetMonitor);
            labels.unshift(SettingsData.matugenTargetMonitor);
        }
        return {
            "ids": ids,
            "labels": labels
        };
    }

    function setAutoScheduleMode(mode) {
        if (mode === "wallpaper") {
            if (typeof SessionData !== "undefined" && SessionData.themeModeAutoEnabled && typeof SessionData.setThemeModeAutoEnabled === "function")
                SessionData.setThemeModeAutoEnabled(false);
            if (root.smartModeAvailable)
                SettingsData.setMatugenSmartMode(true);
            return;
        }
        if (mode === "time" || mode === "location") {
            if (root.smartModeAvailable && SettingsData.matugenSmartMode)
                SettingsData.setMatugenSmartMode(false);
            if (typeof SessionData !== "undefined") {
                if (typeof SessionData.setThemeModeAutoMode === "function")
                    SessionData.setThemeModeAutoMode(mode);
                if (typeof SessionData.setThemeModeAutoEnabled === "function")
                    SessionData.setThemeModeAutoEnabled(true);
            }
            return;
        }
        if (root.smartModeAvailable && SettingsData.matugenSmartMode)
            SettingsData.setMatugenSmartMode(false);
        if (typeof SessionData !== "undefined" && typeof SessionData.setThemeModeAutoEnabled === "function")
            SessionData.setThemeModeAutoEnabled(false);
    }

    function setNiriBorderMode(mode) {
        if (!mode || mode === root.niriBorderModeValue)
            return;
        root.niriBorderModeValue = mode;
        root.saveValue("niriBorderMode", mode);
        root.saveValue("dimNiriBorder", mode !== "off");
    }

    function colorMapFromOptions(opts) {
        const map = {};
        for (let i = 0; i < opts.length; i++) {
            if (opts[i].color !== undefined)
                map[opts[i].label] = opts[i].color;
            else if (typeof Theme.roleColor === "function")
                map[opts[i].label] = Theme.roleColor(opts[i].value);
        }
        return map;
    }

    function labelForValue(options, value) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === value)
                return options[i].label;

        }
        return value;
    }

    function valueForLabel(options, label) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].label === label)
                return options[i].value;

        }
        return label;
    }

    function applyHelper() {
        return Paths.strip(Qt.resolvedUrl("scripts/apply-theme.sh").toString());
    }

    // --probe-qt output is "key=value" lines; unknown keys are ignored so the
    // helper can grow the probe without breaking older UIs.
    function parseQtProbe(text) {
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const idx = lines[i].indexOf("=");
            if (idx < 1)
                continue;

            const key = lines[i].slice(0, idx).trim();
            const value = lines[i].slice(idx + 1).trim();
            if (key === "qt6ct")
                probeQt6ct = value;
            else if (key === "kvantum")
                probeKvantum = value;
            else if (key === "gtk")
                probeGtk = value;
            else if (key === "pair")
                probePair = value;
            else if (key === "native-pair")
                probeNativePair = value;
            else if (key === "native-missing")
                probeNativeMissing = value;
        }
    }

    function snapshotHelper() {
        return Paths.strip(Qt.resolvedUrl("scripts/theme-snapshot.sh").toString());
    }

    function flatpakDiagnosticHelper() {
        return Paths.strip(Qt.resolvedUrl("scripts/check-flatpak-overrides.sh").toString());
    }

    function parseFlatpakDiagnostic(text) {
        const lines = String(text || "").trim().split("\n");
        let status = "error";
        let count = 0;
        const apps = [];
        for (let i = 0; i < lines.length; i++) {
            if (lines[i].indexOf("STATUS=") === 0)
                status = lines[i].slice(7);
            else if (lines[i].indexOf("COUNT=") === 0)
                count = parseInt(lines[i].slice(6)) || 0;
            else if (lines[i].indexOf("APP=") === 0)
                apps.push(lines[i].slice(4).split("\t")[0]);
        }
        if (status === "clean")
            flatpakDiagnosticStatus = "No application-specific GTK_THEME overrides found.";
        else if (status === "unavailable")
            flatpakDiagnosticStatus = "Flatpak is not installed.";
        else if (status === "issues")
            flatpakDiagnosticStatus = count + " application-specific GTK_THEME override"
                + (count === 1 ? "" : "s") + ": " + apps.join(", ")
                + ". Review them in Flatseal or with flatpak override; nothing was changed.";
        else
            flatpakDiagnosticStatus = "The Flatpak override diagnostic could not complete.";
    }

    function formatSnapshot(id) {
        const m = (id || "").match(/^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})/);
        const date = m ? m[1] + "-" + m[2] + "-" + m[3] + "  " + m[4] + ":" + m[5] + ":" + m[6] : id;
        const name = snapshotNames[id];
        return name ? "📌 " + name + " — " + date : date;
    }

    function snapshotForLabel(label) {
        for (let i = 0; i < snapshots.length; i++) {
            if (root.formatSnapshot(snapshots[i]) === label)
                return snapshots[i];

        }
        return "";
    }

    function reloadPluginValues() {
        gtkThemeLightValue = String(root.loadValue("gtkThemeLight", "auto") || "auto");
        gtkThemeDarkValue = String(root.loadValue("gtkThemeDark", "auto") || "auto");
        qtSyncModeValue = String(root.loadValue("qtSyncMode", "manual") || "manual");
        qtPlatformThemeValue = String(root.loadValue("qtPlatformTheme", "preserve") || "preserve");
        qtStyleValue = String(root.loadValue("qtStyle", "Fusion") || "Fusion");
        documentFontValue = String(root.loadValue("documentFontFamily", "") || "");
        regularFontSizeValue = Number(root.loadValue("regularFontSize", 11)) || 11;
        monoFontSizeValue = Number(root.loadValue("monoFontSize", 12)) || 12;
        documentFontSizeValue = Number(root.loadValue("documentFontSize", 11)) || 11;
        backupRetentionValue = Number(root.loadValue("backupRetention", 10)) || 10;
        const legacyDim = root.loadValue("dimNiriBorder", false) === true;
        const savedBorderMode = String(root.loadValue("niriBorderMode", "") || "");
        niriBorderModeValue = (savedBorderMode === "off" || savedBorderMode === "soften" || savedBorderMode === "role" || savedBorderMode === "gradient") ? savedBorderMode : (legacyDim ? "soften" : "off");
        const savedOpacity = Number(root.loadValue("niriBorderOpacity", 70));
        niriBorderOpacityValue = (isFinite(savedOpacity) && savedOpacity >= 30 && savedOpacity <= 100) ? Math.round(savedOpacity) : 70;
        niriBorderRoleValue = String(root.loadValue("niriBorderRole", "secondary") || "secondary");
        niriBorderGradientToValue = String(root.loadValue("niriBorderGradientTo", "secondary") || "secondary");
        const savedSurfaceDepth = String(root.loadValue("appSurfaceDepth", "dux") || "dux");
        appSurfaceDepthValue = (savedSurfaceDepth === "balanced" || savedSurfaceDepth === "charcoal" || savedSurfaceDepth === "deep") ? savedSurfaceDepth : "dux";
        const savedSurfaceTint = String(root.loadValue("appSurfaceTint", "dux") || "dux");
        appSurfaceTintValue = (savedSurfaceTint === "neutral" || savedSurfaceTint === "subtle" || savedSurfaceTint === "expressive" || savedSurfaceTint === "secondary" || savedSurfaceTint === "tertiary") ? savedSurfaceTint : "dux";
        uniformListBgValue = root.loadValue("uniformListBg", false) === true;
        applyFontScaleValue = root.loadValue("applyFontScale", false) === true;
    }

    function runFlatpakDiagnostic() {
        root.flatpakDiagnosticStatus = "Checking without changing Flatpak state…";
        flatpakDiagnosticProcess.running = true;
    }

    function parseFonts(text) {
        const all = [];
        const mono = [];
        const seenAll = {};
        const seenMono = {};
        if (SettingsData.fontFamily) {
            all.push(SettingsData.fontFamily);
            seenAll[SettingsData.fontFamily] = true;
        }
        if (SettingsData.monoFontFamily) {
            mono.push(SettingsData.monoFontFamily);
            seenMono[SettingsData.monoFontFamily] = true;
        }
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const tab = line.indexOf("\t");
            if (tab === -1)
                continue;
            const spacing = line.slice(0, tab).trim();
            const family = line.slice(tab + 1).trim();
            if (!family)
                continue;
            if (!seenAll[family]) {
                all.push(family);
                seenAll[family] = true;
            }
            if ((spacing === "100" || spacing === "110") && !seenMono[family]) {
                mono.push(family);
                seenMono[family] = true;
            }
        }
        installedFonts = all;
        installedMonoFonts = mono;
    }

    function parseQtDiag(text) {
        let mode = "";
        let platText = "";
        let styleText = "";
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (line === "---PLATFORMS---") {
                mode = "platforms";
            } else if (line === "---STYLES---") {
                mode = "styles";
            } else if (line) {
                if (mode === "platforms")
                    platText += line + "\n";
                else if (mode === "styles")
                    styleText += line + "\n";
            }
        }
        availableQtPlatformThemes = parseQtPlatformThemes(platText);
        availableQtStyles = parseQtStyles(styleText);
    }

    function parseSimpleList(text, currentValue) {
        const values = [];
        const seen = ({
        });
        if (currentValue) {
            values.push(currentValue);
            seen[currentValue] = true;
        }
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const value = lines[i].trim();
            if (value && !seen[value]) {
                values.push(value);
                seen[value] = true;
            }
        }
        return values;
    }

    function selectIconTheme(value, lightMode) {
        const targetLight = lightMode === true;
        editLightIcons = targetLight;
        const canonical = targetLight ? iconThemeLight : iconThemeDark;
        if (value === "dux-icons" && !iconPacks.generatorReady) {
            iconThemeSelectionStatus = "Install dux-icons and refresh the icon packs first.";
            return;
        }
        if (!value || value === canonical)
            return ;

        requestedIconTheme = value;
        requestedIconThemeLight = targetLight;
        iconThemeValue = value;
        iconThemeSelectionStatus = "Applying " + value + "…";
        if (typeof SettingsData.setIconThemeForMode === "function")
            SettingsData.setIconThemeForMode(value, targetLight);
        else
            SettingsData.setIconTheme(value);
        iconThemeVerifyTimer.restart();
    }

    function parseThemes(text) {
        const options = ["auto", "preserve"];
        const seen = ({
            "auto": true,
            "preserve": true
        });
        const names = (text || "").split("\n");
        for (let i = 0; i < names.length; i++) {
            const name = names[i].trim();
            if (name && !seen[name]) {
                options.push(name);
                seen[name] = true;
            }
        }
        installedGtkThemes = options;
    }

    // Not every key Qt reports is a choice worth offering. qt5ct/qt6ct collapse
    // into the single "qtct" entry (the plugin writes a different name per Qt
    // version; picking one alone leaves the other toolkit unthemed). snap and
    // flatpak are libqxdgdesktopportal registering the same plugin under names
    // meant for apps inside those sandboxes — three entries, one plugin. And kde
    // (plasma-integration) expects a running Plasma session, which a Dux desktop
    // by definition is not; anyone exporting it by hand still gets the reconcile
    // note, but the dropdown does not offer a switch that is never right here.
    function parseQtPlatformThemes(text) {
        const options = ["auto", "preserve", "qtct"];
        const seen = ({
            "auto": true,
            "preserve": true,
            "qtct": true,
            "qt5ct": true,
            "qt6ct": true,
            "snap": true,
            "flatpak": true,
            "kde": true
        });
        const names = (text || "").split("\n");
        for (let i = 0; i < names.length; i++) {
            const name = names[i].trim();
            if (name && !seen[name]) {
                options.push(name);
                seen[name] = true;
            }
        }
        return options;
    }

    // qt5ct-style/qt6ct-style are proxy styles: they read the very config file
    // we are writing, so offering them as the style would be circular.
    function parseQtStyles(text) {
        const options = ["auto", "preserve"];
        const seen = ({
            "auto": true,
            "preserve": true,
            "qt5ct-style": true,
            "qt6ct-style": true
        });
        const names = (text || "").split("\n");
        for (let i = 0; i < names.length; i++) {
            const name = names[i].trim();
            if (name && !seen[name]) {
                options.push(name);
                seen[name] = true;
            }
        }
        return options.length > 2 ? options : ["auto", "preserve", "Fusion", "Windows"];
    }

    // list prints "id<TAB>name"; the name column is empty for unnamed snapshots.
    // A named snapshot is pinned — retention neither counts nor deletes it.
    function parseSnapshots(text) {
        const list = [];
        const names = ({
        });
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const parts = lines[i].split("\t");
            const id = (parts[0] || "").trim();
            if (!id)
                continue;

            list.push(id);
            if (parts.length > 1 && parts[1].trim())
                names[id] = parts[1].trim();

        }
        snapshots = list;
        snapshotNames = names;
        if (list.length > 0 && list.indexOf(selectedSnapshot) === -1)
            selectedSnapshot = list[0];

    }

    function refreshSnapshots() {
        snapshotListProcess.running = false;
        snapshotListProcess.running = true;
    }

    pluginId: "dmsThemeSync"
    // Load stored values once the component is ready. Process-driven option lists
    // are started declaratively below so they cannot be skipped if this throws.
    Component.onCompleted: {
        reloadPluginValues();
        if (typeof DMSService !== "undefined" && DMSService.dmsAvailable && typeof DMSService.listInstalledThemes === "function")
            DMSService.listInstalledThemes();
        if (typeof MatugenPreviewService !== "undefined" && typeof MatugenPreviewService.refresh === "function")
            MatugenPreviewService.refresh();
    }

    Connections {
        target: typeof MatugenPreviewService !== "undefined" ? MatugenPreviewService : null
        ignoreUnknownSignals: true

        function onKeyChanged() {
            if (typeof MatugenPreviewService !== "undefined" && typeof MatugenPreviewService.refresh === "function")
                MatugenPreviewService.refresh();
        }
    }

    Connections {
        target: typeof DMSService !== "undefined" ? DMSService : null
        ignoreUnknownSignals: true

        function onInstalledThemesReceived(themes) {
            root.installedRegistryThemes = Array.isArray(themes) ? themes : [];
        }
    }

    Timer {
        id: iconThemeVerifyTimer

        interval: 1200
        onTriggered: {
            const canonical = root.requestedIconThemeLight ? root.iconThemeLight : root.iconThemeDark;
            // The daemon may already have applied the selected Papirus accent.
            const accented = root.requestedIconTheme.startsWith("Papirus") && canonical === root.requestedIconTheme + "-DankFolders";
            if (canonical === root.requestedIconTheme || accented) {
                root.iconThemeValue = canonical;
                root.iconThemeSelectionStatus = "";
                return ;
            }
            root.iconThemeValue = canonical;
            root.iconThemeSelectionStatus = "Dux kept " + canonical + " instead of " + root.requestedIconTheme + ".";
            ToastService.showError("Icon theme was not changed", root.iconThemeSelectionStatus);
        }
    }

    Connections {
        function onIconThemeChanged() {
            root.iconThemeValue = SettingsData.iconTheme || "System Default";
        }

        target: SettingsData
    }

    Connections {
        function onPluginDataChanged(changedPluginId) {
            if (changedPluginId === root.pluginId)
                root.reloadPluginValues();

        }

        target: root.pluginService
        ignoreUnknownSignals: true
    }

    Process {
        id: gtkThemesProcess

        running: true
        command: ["sh", "-c", "find \"$HOME/.themes\" \"$HOME/.local/share/themes\" /usr/local/share/themes /usr/share/themes -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sed 's#.*/##' | LC_ALL=C sort -fu"]

        stdout: StdioCollector {
            onStreamFinished: root.parseThemes(text)
        }

    }

    Process {
        id: fontsProcess

        running: true
        command: ["sh", "-c", "fc-list --format='%{spacing}\t%{family[0]}\n' 2>/dev/null | LC_ALL=C sort -fu"]

        stdout: StdioCollector {
            onStreamFinished: root.parseFonts(text)
        }

    }

    Process {
        id: iconsProcess

        running: !root.hasDmsIconThemes
        command: ["sh", "-c", "for base in \"$HOME/.icons\" \"$HOME/.local/share/icons\" /usr/local/share/icons /usr/share/icons; do [ -d \"$base\" ] || continue; for dir in \"$base\"/*; do [ -f \"$dir/index.theme\" ] || continue; grep -q '^Directories=' \"$dir/index.theme\" || continue; basename \"$dir\"; done; done | grep -vxE 'default|hicolor|locolor' | LC_ALL=C sort -fu"]

        stdout: StdioCollector {
            onStreamFinished: root.fallbackIconThemes = root.parseSimpleList(text, SettingsData.iconTheme)
        }

    }

    Process {
        id: cursorsProcess

        running: !root.hasDmsCursorThemes
        command: ["sh", "-c", "for root in \"$HOME/.icons\" \"$HOME/.local/share/icons\" /usr/local/share/icons /usr/share/icons; do [ -d \"$root\" ] || continue; for dir in \"$root\"/*; do [ -d \"$dir/cursors\" ] && basename \"$dir\"; done; done | LC_ALL=C sort -fu"]

        stdout: StdioCollector {
            onStreamFinished: root.fallbackCursorThemes = root.parseSimpleList(text, SettingsData.cursorSettings && SettingsData.cursorSettings.theme)
        }

    }

    // Ask Qt once what it can load rather than spawning two separate qtdiag6 calls.
    Process {
        id: qtDiagProcess

        running: true
        command: ["sh", "-c", "out=\"\"; for q in \"$(command -v qtdiag6 2>/dev/null)\" /usr/lib/qt6/bin/qtdiag \"$(command -v qtdiag 2>/dev/null)\" /usr/lib/qt5/bin/qtdiag; do [ -x \"$q\" ] || continue; out=$(QT_QPA_PLATFORM=offscreen \"$q\" 2>/dev/null) && [ -n \"$out\" ] && break; done; echo '---PLATFORMS---'; printf '%s\n' \"$out\" | awk '/Platforms requested/{f=1;next} f&&/available/{sub(/.*: */,\"\");print;exit}' | tr ',' '\\n' | awk 'NF&&!seen[tolower($0)]++'; echo '---STYLES---'; printf '%s\n' \"$out\" | awk '/Styles requested/{f=1;next} f&&/available/{sub(/.*: */,\"\");print;exit}' | tr ',' '\\n' | awk 'NF&&!seen[tolower($0)]++'"]

        stdout: StdioCollector {
            onStreamFinished: root.parseQtDiag(text)
        }

    }

    // Ask the helper, not a re-implementation: --probe-qt answers with the same
    // detection functions the apply run will use (qt6ct flavour, Kvantum
    // presence, the Kvantum pair for the current GTK theme), so what this UI
    // promises and what the helper does cannot drift apart.
    Process {
        id: qtProbeProcess

        running: true
        command: ["bash", root.applyHelper(), "--probe-qt", "--mode", (typeof Theme !== "undefined" && Theme.isLightMode) ? "light" : "dark", "--gtk-theme-light", root.gtkThemeLightValue || "auto", "--gtk-theme-dark", root.gtkThemeDarkValue || "auto"]

        stdout: StdioCollector {
            onStreamFinished: root.parseQtProbe(text)
        }

    }

    // The helper's `list`, not a private find: only the helper prints the
    // id<TAB>name pairs the pinned markers come from, and only it knows to
    // ignore directories that are not snapshots.
    Process {
        id: snapshotListProcess

        running: true
        command: ["bash", root.snapshotHelper(), "list"]

        stdout: StdioCollector {
            onStreamFinished: root.parseSnapshots(text)
        }

    }

    Process {
        id: flatpakDiagnosticProcess

        running: false
        command: ["bash", root.flatpakDiagnosticHelper()]
        onRunningChanged: root.flatpakDiagnosticBusy = running

        stdout: StdioCollector {
            onStreamFinished: root.parseFlatpakDiagnostic(text)
        }

    }


    StyledText {
        width: parent.width
        visible: root.showTabBar
        text: "Dux Theme Sync"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Changes here update Dux Shell directly and propagate supported appearance, typography, font sizes, icons and cursors across GTK, Qt (qt5ct/qt6ct/qtengine), KDE, Fontconfig, XSettings, Flatpak and terminals."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    ThemeSyncTabBar {
        width: parent.width
        visible: root.showTabBar
        currentTab: root.currentTab
        onTabSelected: function(tabId) {
            root.currentTab = tabId;
        }
    }

    Rectangle {
        width: parent.width
        visible: root.showTabBar
        height: 1
        color: Theme.outline
        opacity: 0.25
    }

    ThemeSyncAppearanceTab {
        width: parent.width
        visible: root.currentTab === "appearance"
        root: root
    }

    ThemeSyncTypographyTab {
        width: parent.width
        visible: root.currentTab === "typography"
        root: root
    }

    ThemeSyncIconsCursorTab {
        width: parent.width
        visible: root.currentTab === "icons"
        root: root
    }

    ThemeSyncToolkitsTab {
        width: parent.width
        visible: root.currentTab === "toolkits"
        root: root
    }

    ThemeSyncTargetsTab {
        width: parent.width
        visible: root.currentTab === "targets"
        root: root
    }

    ThemeSyncBackupsTab {
        width: parent.width
        visible: root.currentTab === "sync"
        root: root
    }
}
