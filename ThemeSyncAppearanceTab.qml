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
        text: "Dux appearance"
    }

    Flow {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.hasProfiles

        DButton {
            iconName: "wallpaper"
            text: "Wallpaper & presets"
            onClicked: PopoutService.openSettingsWithTab("personalization")
        }

        DButton {
            iconName: "folder"
            text: "Wallpaper folders"
            onClicked: PopoutService.openSettingsWithTab("wallpaper_folders")
        }

        DButton {
            iconName: "lock"
            text: "Lock screen preview"
            onClicked: PopoutService.openSettingsWithTab("lock_screen")
        }

        DButton {
            iconName: "style"
            text: "Switch profile"
            onClicked: PopoutService.toggleProfilePicker()
        }

        DButton {
            iconName: "tune"
            text: "Manage profiles"
            onClicked: PopoutService.openSettingsWithTab("profiles")
        }
    }

    StyledText {
        width: parent.width
        visible: root.hasProfiles
        text: {
            const profile = typeof ConfigProfileService !== "undefined" ? ConfigProfileService.activeProfile : null;
            return (profile ? "Active profile: " + profile.name + ". " : "") + "Profiles apply Dux settings. Theme Sync backups cover application files.";
        }
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Color theme"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Dux theme category and palette. 'Auto' derives dynamic Material colors from the wallpaper with Matugen."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButtonGroup {
            id: themeCategoryGroup

            readonly property int computedIndex: {
                if (Theme.currentThemeCategory === "registry")
                    return 3;
                if (Theme.currentThemeName === "dynamic")
                    return 1;
                if (Theme.currentThemeName === "custom")
                    return 2;
                return 0;
            }

            width: parent.width
            fillWidth: true
            arrowKeysSelect: false
            model: (typeof DMSService !== "undefined" && DMSService.dmsAvailable) ? ["Generic", "Auto", "Custom", "Registry"] : ["Generic", "Auto", "Custom"]
            currentIndex: computedIndex
            selectionMode: "single"
            onSelectionChanged: function(index, selected) {
                if (!selected || index === computedIndex)
                    return;
                if (index === 0)
                    Theme.switchThemeCategory("generic", "blue");
                else if (index === 1)
                    Theme.switchThemeCategory("dynamic", "dynamic");
                else if (index === 2)
                    Theme.switchThemeCategory("custom", "custom");
                else if (index === 3)
                    Theme.switchThemeCategory("registry", "");
            }
        }

        DDropdown {
            width: parent.width
            visible: Theme.currentThemeCategory !== "registry" && Theme.currentThemeName !== "dynamic" && Theme.currentThemeName !== "custom"
            currentValue: root.labelForValue(root.dmsThemeOptions, Theme.currentThemeName)
            options: root.dmsThemeLabels
            onValueChanged: function(value) {
                const themeName = root.valueForLabel(root.dmsThemeOptions, value);
                if (themeName && themeName !== Theme.currentThemeName)
                    Theme.switchTheme(themeName);
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: Theme.currentThemeName === "custom" && Theme.currentThemeCategory !== "registry"

            StyledText {
                width: parent.width
                text: "Custom theme JSON path"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            Row {
                width: parent.width
                spacing: Theme.spacingS

                DTextField {
                    id: customThemePathField

                    width: parent.width - applyCustomThemeBtn.width - Theme.spacingS
                    placeholderText: "~/.config/dms/themes/my-theme/theme.json"
                    text: SettingsData.customThemeFile || ""
                    onAccepted: applyCustomThemeBtn.applyPath()
                }

                DButton {
                    id: applyCustomThemeBtn

                    function applyPath() {
                        const path = (customThemePathField.text || "").trim();
                        if (!path || path === SettingsData.customThemeFile)
                            return;
                        SettingsData.set("customThemeFile", path);
                        Theme.switchTheme("custom");
                    }

                    text: "Load"
                    iconName: "folder_open"
                    variant: "tonal"
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: applyPath()
                }
            }
        }

        Column {
            width: parent.width
            spacing: Theme.spacingS
            visible: Theme.currentThemeCategory === "registry"

            DDropdown {
                width: parent.width
                enableFuzzySearch: true
                emptyText: "No registry themes installed"
                currentValue: root.activeRegistryTheme ? (root.activeRegistryTheme.id || "") : ""
                options: root.installedRegistryThemes.map(function(t) {
                    return t.name || t.id;
                })
                optionValues: root.installedRegistryThemes.map(function(t) {
                    return t.id;
                })
                onValueChanged: function(themeId) {
                    for (let i = 0; i < root.installedRegistryThemes.length; i++) {
                        const t = root.installedRegistryThemes[i];
                        if (t.id === themeId) {
                            const nextFile = Quickshell.env("HOME") + "/.config/dms/themes/" + (t.sourceDir || t.id) + "/theme.json";
                            if (nextFile !== SettingsData.customThemeFile) {
                                SettingsData.set("customThemeFile", nextFile);
                                Theme.switchTheme("custom", true, true);
                            }
                            return;
                        }
                    }
                }
            }

            Column {
                id: registryVariantsBox

                readonly property var variants: root.activeRegistryTheme && root.activeRegistryTheme.hasVariants ? root.activeRegistryTheme.variants : null
                readonly property string themeId: root.activeRegistryTheme ? (root.activeRegistryTheme.id || "") : ""
                readonly property bool isMulti: !!(variants && variants.type === "multi")
                readonly property string modeKey: Theme.isLightMode ? "light" : "dark"
                readonly property var multiDefaults: (isMulti && variants && variants.defaults) ? (variants.defaults[modeKey] || variants.defaults.dark || {}) : {}
                readonly property var storedMulti: (isMulti && themeId && typeof SettingsData.getRegistryThemeMultiVariant === "function") ? SettingsData.getRegistryThemeMultiVariant(themeId, multiDefaults, modeKey) : multiDefaults
                readonly property var flavorList: {
                    if (!isMulti || !variants || !Array.isArray(variants.flavors))
                        return [];
                    return variants.flavors.filter(function(f) {
                        if (f.mode)
                            return f.mode === modeKey || f.mode === "both";
                        return !!f[modeKey];
                    });
                }
                readonly property string selectedFlavor: {
                    const sf = (storedMulti && storedMulti.flavor) || (multiDefaults && multiDefaults.flavor) || "";
                    for (let i = 0; i < flavorList.length; i++) {
                        if (flavorList[i].id === sf)
                            return sf;
                    }
                    return flavorList.length > 0 ? flavorList[0].id : sf;
                }
                readonly property string selectedAccent: (storedMulti && storedMulti.accent) || (multiDefaults && multiDefaults.accent) || ""
                readonly property string selectedVariant: (!isMulti && themeId && variants && typeof SettingsData.getRegistryThemeVariant === "function") ? SettingsData.getRegistryThemeVariant(themeId, variants["default"] || "") : ""

                width: parent.width
                spacing: Theme.spacingS
                visible: !!variants && ((isMulti && flavorList.length > 0) || (!isMulti && Array.isArray(variants.options) && variants.options.length > 0))

                DButtonGroup {
                    width: parent.width
                    visible: registryVariantsBox.isMulti && registryVariantsBox.flavorList.length > 1
                    fillWidth: true
                    arrowKeysSelect: false
                    model: registryVariantsBox.flavorList.map(function(f) {
                        return f.name;
                    })
                    currentIndex: {
                        for (let i = 0; i < registryVariantsBox.flavorList.length; i++) {
                            if (registryVariantsBox.flavorList[i].id === registryVariantsBox.selectedFlavor)
                                return i;
                        }
                        return 0;
                    }
                    selectionMode: "single"
                    onSelectionChanged: function(index, selected) {
                        if (!selected || index < 0 || index >= registryVariantsBox.flavorList.length)
                            return;
                        const nextFlavor = registryVariantsBox.flavorList[index].id;
                        if (nextFlavor && nextFlavor !== registryVariantsBox.selectedFlavor) {
                            Theme.screenTransition();
                            SettingsData.setRegistryThemeMultiVariant(registryVariantsBox.themeId, nextFlavor, registryVariantsBox.selectedAccent, registryVariantsBox.modeKey);
                        }
                    }
                }

                Flow {
                    width: parent.width
                    spacing: Theme.spacingS
                    visible: registryVariantsBox.isMulti && registryVariantsBox.variants && Array.isArray(registryVariantsBox.variants.accents) && registryVariantsBox.variants.accents.length > 0

                    Repeater {
                        model: (registryVariantsBox.variants && registryVariantsBox.variants.accents) || []

                        StyledRect {
                            required property var modelData
                            readonly property bool active: modelData.id === registryVariantsBox.selectedAccent

                            width: 30
                            height: 30
                            radius: 15
                            border.width: active ? 2 : 0
                            border.color: Theme.primary

                            DColorSwatch {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                swatchColor: modelData.color || (modelData[registryVariantsBox.selectedFlavor] && modelData[registryVariantsBox.selectedFlavor].primary) || Theme.primary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!active) {
                                        Theme.screenTransition();
                                        SettingsData.setRegistryThemeMultiVariant(registryVariantsBox.themeId, registryVariantsBox.selectedFlavor, modelData.id, registryVariantsBox.modeKey);
                                    }
                                }
                            }
                        }
                    }
                }

                DDropdown {
                    width: parent.width
                    visible: !registryVariantsBox.isMulti && registryVariantsBox.variants && Array.isArray(registryVariantsBox.variants.options) && registryVariantsBox.variants.options.length > 0
                    currentValue: registryVariantsBox.selectedVariant
                    options: (registryVariantsBox.variants && registryVariantsBox.variants.options) ? registryVariantsBox.variants.options.map(function(v) {
                        return v.name;
                    }) : []
                    optionValues: (registryVariantsBox.variants && registryVariantsBox.variants.options) ? registryVariantsBox.variants.options.map(function(v) {
                        return v.id;
                    }) : []
                    onValueChanged: function(variantId) {
                        if (variantId && variantId !== registryVariantsBox.selectedVariant) {
                            Theme.screenTransition();
                            SettingsData.setRegistryThemeVariant(registryVariantsBox.themeId, variantId);
                        }
                    }
                }
            }
        }

    }

    DToggle {
        width: parent.width
        text: "Light mode"
        description: "Use the light variant instead of dark. Dux stays the source of truth for the mode."
        checked: SessionData.isLightMode
        onToggled: function(isChecked) {
            if (isChecked === SessionData.isLightMode)
                return;

            Theme.screenTransition();
            Theme.setLightMode(isChecked);
        }
    }

    DToggle {
        width: parent.width
        visible: typeof SettingsData.darkSurfaceStyle !== "undefined"
        text: "Pure black in dark mode"
        description: "Use black backgrounds on Dux panels. Set application backgrounds separately in GTK & Qt."
        checked: SettingsData.darkSurfaceStyle === "black"
        onToggled: function(isChecked) {
            const style = isChecked ? "black" : "standard";
            if (style !== SettingsData.darkSurfaceStyle) {
                Theme.screenTransition();
                SettingsData.set("darkSurfaceStyle", style);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SessionData !== "undefined" && typeof SessionData.setThemeModeAutoEnabled === "function"

        StyledText {
            text: "Automatic mode control"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: (root.autoScheduleMode === "time" || root.autoScheduleMode === "location") && SessionData.themeModeNextTransition ? "Next transition: " + SessionData.themeModeNextTransition : "Choose whether Dux switches light/dark manually, on a schedule, by location, or from the wallpaper."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButtonGroup {
            width: parent.width
            fillWidth: true
            arrowKeysSelect: false
            model: root.autoScheduleLabels
            currentIndex: Math.max(0, root.autoScheduleModes.indexOf(root.autoScheduleMode))
            selectionMode: "single"
            onSelectionChanged: function(index, selected) {
                if (!selected || index < 0 || index >= root.autoScheduleModes.length)
                    return;
                const next = root.autoScheduleModes[index];
                if (next !== root.autoScheduleMode)
                    root.setAutoScheduleMode(next);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.specControlAvailable && root.isDynamicTheme

        StyledText {
            text: "Material palette"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: root.dms20 ? "Standard is Material 2021, Expressive is Material 2025, and Bold raises the accent chroma on Dux's 2025 generator. This decides how Dux generates dynamic colors; Theme Sync follows the resulting palette and never re-generates it." : "Standard uses Material 2021; Expressive uses Material 2025. This selects how Dux generates dynamic colors. Theme Sync follows the resulting palette; it does not copy Dux layout, shapes or animations into applications."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButtonGroup {
            width: parent.width
            fillWidth: true
            arrowKeysSelect: false
            model: root.specLabels
            currentIndex: root.specIndex
            selectionMode: "single"
            onSelectionChanged: function(index, selected) {
                if (!selected || index < 0 || index >= root.specOptions.length)
                    return;
                const spec = root.specOptions[index].value;
                if (spec && spec !== SettingsData.matugenSpec)
                    SettingsData.setMatugenSpec(spec);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.specControlAvailable && root.isDynamicTheme && root.materialSpec === "dms" && typeof SettingsData.matugenSurfaceTint !== "undefined"

        StyledText {
            width: parent.width
            text: "Surface tint · Bold palette"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Choose how much wallpaper color reaches Dux and themed applications." + (root.appSurfaceTintValue !== "dux" ? " Your GTK & Qt tint overrides this in applications. Choose Dux default there to follow the palette." : "")
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DButtonGroup {
            readonly property var values: ["off", "low", "default", "high"]
            width: parent.width
            fillWidth: true
            model: ["Off", "Low", "Default", "High"]
            currentIndex: values.indexOf(SettingsData.matugenSurfaceTint)
            onSelectionChanged: function(index, selected) {
                if (selected && values[index] && values[index] !== SettingsData.matugenSurfaceTint)
                    SettingsData.set("matugenSurfaceTint", values[index]);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof Theme !== "undefined" && Theme.matugenAvailable && root.isDynamicTheme
        opacity: visible ? 1 : 0.4

        StyledText {
            text: "Matugen palette"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: (typeof Theme.getMatugenScheme === "function" && Theme.getMatugenScheme(SettingsData.matugenScheme)) ? (Theme.getMatugenScheme(SettingsData.matugenScheme).description + " (" + SettingsData.matugenScheme + ")") : "Algorithm used to generate the dynamic palette."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        ThemeSyncPaletteGrid {
            width: parent.width
            options: root.matugenSchemePreviewOptions
            currentValue: SettingsData.matugenScheme
            ready: typeof MatugenPreviewService === "undefined" || MatugenPreviewService.ready
            onSelected: function(scheme) {
                if (scheme && scheme !== SettingsData.matugenScheme)
                    SettingsData.setMatugenScheme(scheme);
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.sourceModeAvailable && root.isDynamicTheme
        opacity: (root.customSeed || !Theme.rawWallpaperPath) ? 0.5 : 1

        StyledText {
            text: "Source color"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: root.customSeed ? "Dux is deriving the palette from a custom derived color, so the wallpaper source is ignored until cleared." : (!Theme.rawWallpaperPath ? "No wallpaper image active (using Material wallpaper seed); set an image wallpaper to pick an extraction mode." : "Which wallpaper color the palette is built from. Dux owns the extraction; Theme Sync mirrors and updates the choice.")
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enabled: !root.customSeed && !!Theme.rawWallpaperPath
            currentValue: root.sourceModeLabel
            options: root.sourceModeLabels
            onValueChanged: function(value) {
                for (let i = 0; i < root.sourceModeOptions.length; i++) {
                    if (root.sourceModeOptions[i].label === value && root.sourceModeOptions[i].value !== SettingsData.matugenSourceMode) {
                        SettingsData.setMatugenSourceMode(root.sourceModeOptions[i].value);
                        return;
                    }
                }
            }
        }

    }

    ThemeSyncColorPickerRow {
        width: parent.width
        visible: root.seedColorAvailable && root.isDynamicTheme && typeof Theme !== "undefined" && Theme.matugenAvailable
        text: "Derived color"
        description: root.customSeed ? "Custom builds the palette from a color you pick instead of extracting from the wallpaper." : "Choose 'Custom' to pick any seed color in place of the wallpaper color."
        pickerTitle: "Derived seed color"
        options: [{
            "label": Theme.rawWallpaperPath ? "From wallpaper" : "Material",
            "value": "default",
            "previewColor": root.defaultSeedColor
        }, {
            "label": "Custom",
            "value": "custom"
        }]
        currentMode: root.customSeed ? "custom" : "default"
        customColor: root.customSeed ? SettingsData.matugenSeedColor : root.defaultSeedColor
        defaultColor: root.defaultSeedColor
        showReset: root.customSeed
        resetTooltip: "Use the wallpaper color again"
        onResetRequested: SettingsData.setMatugenSeedColor("")
        onModeSelected: function(mode) {
            if (mode !== "custom") {
                if (SettingsData.matugenSeedColor)
                    SettingsData.setMatugenSeedColor("");
                return;
            }
            if (!SettingsData.matugenSeedColor)
                SettingsData.setMatugenSeedColor(String(root.defaultSeedColor));
        }
        onCustomColorSelected: function(selectedColor) {
            const hex = typeof Theme.withAlpha === "function" ? String(Theme.withAlpha(selectedColor, 1)) : String(selectedColor);
            if (hex !== SettingsData.matugenSeedColor)
                SettingsData.setMatugenSeedColor(hex);
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof Theme !== "undefined" && Theme.matugenAvailable && root.isDynamicTheme
        opacity: visible ? 1 : 0.4

        Item {
            width: parent.width
            height: matugenContrastTitle.implicitHeight

            StyledText {
                id: matugenContrastTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Matugen contrast"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (0%)"
                onClicked: {
                    matugenContrastSlider.value = 0;
                    SettingsData.setMatugenContrast(0);
                }
            }

        }

        StyledText {
            width: parent.width
            text: root.modernSpec ? "Contrast of generated colors (0 standard to 100 maximum for Material 2025 and Bold)" : "Contrast of generated colors (-100 minimum, 0 standard, 100 maximum)"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: matugenContrastSlider

            width: parent.width
            minimum: root.modernSpec ? 0 : -100
            maximum: 100
            unit: "%"
            wheelEnabled: false
            value: Math.round((SettingsData.matugenContrast || 0) * 100)
            onSliderDragFinished: function(finalValue) {
                const clamped = root.modernSpec ? Math.max(0, finalValue) : finalValue;
                if (Math.abs((clamped / 100) - (SettingsData.matugenContrast || 0)) > 0.001)
                    SettingsData.setMatugenContrast(clamped / 100);
                if (clamped !== finalValue)
                    matugenContrastSlider.value = clamped;
            }
        }

    }

    Column {
        readonly property var choices: root.screenChoices()

        width: parent.width
        spacing: Theme.spacingS
        visible: root.targetMonitorAvailable && root.isDynamicTheme && (choices.ids.length > 1 || !!SettingsData.matugenTargetMonitor)

        StyledText {
            text: "Matugen source display"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Theme colors come from this display's wallpaper when separate per-display wallpapers are used."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            options: parent.choices.labels
            optionValues: parent.choices.ids
            currentValue: SettingsData.matugenTargetMonitor || (parent.choices.ids.length > 0 ? parent.choices.ids[0] : "")
            onValueChanged: function(screenId) {
                if (screenId && screenId !== SettingsData.matugenTargetMonitor)
                    SettingsData.setMatugenTargetMonitor(screenId);
            }
        }
    }

    DToggle {
        width: parent.width
        visible: root.generateAtStartupAvailable && typeof Theme !== "undefined" && Theme.matugenAvailable
        text: "Generate theme at startup"
        description: "Regenerate Matugen colors when Dux starts, even if nothing changed."
        checked: root.generateAtStartupAvailable ? SettingsData.generateThemeAtStartup : false
        onToggled: function(isChecked) {
            if (isChecked !== SettingsData.generateThemeAtStartup)
                SettingsData.set("generateThemeAtStartup", isChecked);
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.terminalPaletteAvailable

        StyledText {
            text: "Terminal ANSI palette"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Controls Dux's dank16 ANSI color generator for Kitty, Foot, Alacritty, Ghostty, WezTerm and other terminal templates. 'Tonal' keeps red, green, yellow, blue, magenta and cyan distinct for git diffs and syntax highlighting; 'Vibrant' shifts all ANSI accents toward the primary wallpaper color."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.terminalPaletteOptions, SettingsData.terminalPalette || "default")
            options: root.terminalPaletteLabels
            onValueChanged: function(value) {
                const mode = root.valueForLabel(root.terminalPaletteOptions, value);
                if (mode && mode !== SettingsData.terminalPalette) {
                    if (typeof SettingsData.setTerminalPalette === "function")
                        SettingsData.setTerminalPalette(mode);
                    else
                        SettingsData.set("terminalPalette", mode);
                }
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.terminalOpacityAvailable && typeof Theme !== "undefined" && Theme.matugenAvailable

        Item {
            width: parent.width
            height: terminalOpacityTitle.implicitHeight

            StyledText {
                id: terminalOpacityTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Terminal opacity"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (100%)"
                onClicked: {
                    terminalOpacitySlider.value = 100;
                    if (SettingsData.terminalOpacity !== 100)
                        SettingsData.set("terminalOpacity", 100);
                }
            }
        }

        DSlider {
            id: terminalOpacitySlider

            width: parent.width
            minimum: 10
            maximum: 100
            unit: "%"
            wheelEnabled: false
            value: root.terminalOpacityAvailable ? SettingsData.terminalOpacity : 100
            onSliderDragFinished: function(finalValue) {
                if (finalValue !== SettingsData.terminalOpacity)
                    SettingsData.set("terminalOpacity", finalValue);
            }
        }
    }

    DToggle {
        width: parent.width
        visible: root.terminalsAlwaysDarkAvailable
        text: "Terminals always dark"
        description: "Keep Dux's generated terminal templates in dark mode even when the desktop uses light mode."
        checked: root.terminalsAlwaysDarkAvailable ? SettingsData.terminalsAlwaysDark : false
        onToggled: function(isChecked) {
            if (isChecked !== SettingsData.terminalsAlwaysDark)
                SettingsData.set("terminalsAlwaysDark", isChecked);
        }
    }

    DToggle {
        width: parent.width
        visible: root.syncModeWithPortalAvailable
        text: "Sync mode with desktop portal"
        description: "Keep light and dark mode synchronized with the XDG desktop portal color-scheme."
        checked: root.syncModeWithPortalAvailable ? SettingsData.syncModeWithPortal : false
        onToggled: function(isChecked) {
            if (isChecked !== SettingsData.syncModeWithPortal)
                SettingsData.set("syncModeWithPortal", isChecked);
        }
    }

    SectionHeader {
        text: "Dux shapes & surfaces"
    }

    Flow {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.dux22Icons

        DButton {
            text: "Blur & borders"
            iconName: "blur_on"
            onClicked: PopoutService.openSettingsWithTab("theme_surfaces")
        }

        DButton {
            text: "Panel shadows"
            iconName: "layers"
            onClicked: PopoutService.openSettingsWithTab("surface_shadows")
        }
    }

    DToggle {
        width: parent.width
        visible: typeof SettingsData.scrollShadowsEnabled !== "undefined"
        text: "Scroll shadows"
        description: "Fade the edges of scrollable Dux panels."
        checked: !!SettingsData.scrollShadowsEnabled
        onToggled: value => SettingsData.set("scrollShadowsEnabled", value)
    }

    ShellChoice {
        title: "Dux settings window layout"
        key: "settingsWindowLayout"
        labels: ["Integrated", "Handle", "Hidden"]
        values: ["integrated", "handle", "hidden"]
        enabled: !!SettingsData.floatingWindowTitleBars
    }

    ShellChoice {
        title: "Settings sidebar background"
        key: "settingsWindowSidebarTone"
        labels: ["One tone", "Two tones"]
        values: ["one", "two"]
    }

    ShellChoice {
        title: "Control Center and dashboard editor"
        key: "controlCenterEditLayout"
        labels: ["Docked", "Sheet"]
        values: ["docked", "sheet"]
    }

    DToggle {
        width: parent.width
        visible: typeof SettingsData.switchStateIcons !== "undefined"
        text: "Show switch state icons"
        description: "Mark on and off states on Dux switches so you can tell them apart without relying on color."
        checked: !!SettingsData.switchStateIcons
        onToggled: value => SettingsData.set("switchStateIcons", value)
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.interfaceStyleAvailable

        StyledText {
            text: "Interface style"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Dux 2.1 shell chrome style. 'Expressive' enables pill controls and press shape-morphing; 'Classic' uses standard rounded controls, stacked settings cards and defaults to a fixed corner radius."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: SettingsData.interfaceStyle === "classic" ? "Classic" : "Expressive"
            options: ["Expressive", "Classic"]
            onValueChanged: function(value) {
                const style = value === "Classic" ? "classic" : "expressive";
                if (style !== SettingsData.interfaceStyle) {
                    if (typeof SettingsData.setInterfaceStyle === "function")
                        SettingsData.setInterfaceStyle(style);
                    else
                        SettingsData.set("interfaceStyle", style);
                }
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.densityAvailable

        StyledText {
            text: "Interface density"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Spacing and control height inside Dux 2.1 panels and modals. Does not alter GTK or Qt application padding."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.densityOptions, SettingsData.density || "comfortable")
            options: root.densityLabels
            onValueChanged: function(value) {
                const d = root.valueForLabel(root.densityOptions, value);
                if (d && d !== SettingsData.density) {
                    if (typeof SettingsData.setDensity === "function")
                        SettingsData.setDensity(d);
                    else
                        SettingsData.set("density", d);
                }
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.interfaceStyleAvailable && root.sectionDividerAvailable && SettingsData.interfaceStyle === "classic"

        StyledText {
            text: "Section dividers"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        DSlider {
            width: parent.width
            minimum: 0
            maximum: 40
            unit: "%"
            wheelEnabled: false
            value: Math.round((SettingsData.sectionDividerOpacity !== undefined ? SettingsData.sectionDividerOpacity : 0.12) * 100)
            onSliderDragFinished: function(finalValue) {
                const nextOpacity = finalValue / 100;
                if (typeof SettingsData.setSectionDividerOpacity === "function")
                    SettingsData.setSectionDividerOpacity(nextOpacity);
                else
                    SettingsData.set("sectionDividerOpacity", nextOpacity);
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.radiusAvailable

        StyledText {
            text: "Corner style"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Dux 2.0 can scale Material shapes or pin one radius. These controls write the same settings as Dux Interface style; GTK and Qt keep their own theme radii, so nothing here is exported to applications."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.fixedRadiusMode ? "Fixed radius" : "Material scale"
            options: ["Material scale", "Fixed radius"]
            onValueChanged: function(value) {
                const mode = value === "Fixed radius" ? "fixed" : "scale";
                if (mode !== SettingsData.radiusMode)
                    SettingsData.set("radiusMode", mode);

            }
        }

        Item {
            width: parent.width
            height: radiusStrengthTitle.implicitHeight
            visible: !root.fixedRadiusMode

            StyledText {
                id: radiusStrengthTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Radius strength"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

        }

        DSlider {
            width: parent.width
            visible: !root.fixedRadiusMode
            minimum: 0
            maximum: 100
            unit: "%"
            wheelEnabled: false
            value: SettingsData.radiusStrength
            onSliderDragFinished: function(finalValue) {
                if (finalValue !== SettingsData.radiusStrength)
                    SettingsData.set("radiusStrength", finalValue);

            }
        }

        Item {
            width: parent.width
            height: fixedRadiusTitle.implicitHeight
            visible: root.fixedRadiusMode

            StyledText {
                id: fixedRadiusTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Corner radius"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

        }

        DSlider {
            width: parent.width
            visible: root.fixedRadiusMode
            minimum: 0
            maximum: 32
            unit: "px"
            wheelEnabled: false
            value: SettingsData.fixedRadius
            onSliderDragFinished: function(finalValue) {
                if (finalValue !== SettingsData.fixedRadius)
                    SettingsData.set("fixedRadius", finalValue);

            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.screenCornersAvailable

        DToggle {
            width: parent.width
            text: "Rounded screen corners"
            description: "Draw rounded corner masks at the outer edges of each display (Dux shell overlay; independent of window radii)."
            checked: !!SettingsData.screenCornersEnabled
            onToggled: function(isChecked) {
                if (isChecked !== SettingsData.screenCornersEnabled)
                    SettingsData.set("screenCornersEnabled", isChecked);
            }
        }

        StyledText {
            visible: !!SettingsData.screenCornersEnabled
            text: "Screen corner radius"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DSlider {
            width: parent.width
            visible: !!SettingsData.screenCornersEnabled
            minimum: 4
            maximum: 64
            unit: "px"
            wheelEnabled: false
            value: SettingsData.screenCornerRadius !== undefined ? SettingsData.screenCornerRadius : 16
            onSliderDragFinished: function(finalValue) {
                if (finalValue !== SettingsData.screenCornerRadius)
                    SettingsData.set("screenCornerRadius", finalValue);
            }
        }

        DToggle {
            width: parent.width
            visible: !!SettingsData.screenCornersEnabled && typeof SettingsData.screenCornersOverFullscreen !== "undefined"
            text: "Over fullscreen"
            description: "Keep the rounded screen-corner overlay above fullscreen windows."
            checked: !!SettingsData.screenCornersOverFullscreen
            onToggled: function(isChecked) {
                if (isChecked !== SettingsData.screenCornersOverFullscreen)
                    SettingsData.set("screenCornersOverFullscreen", isChecked);
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SettingsData.containerSaturation !== "undefined"

        Item {
            width: parent.width
            height: containerSaturationTitle.implicitHeight

            StyledText {
                id: containerSaturationTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Container saturation"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (100%)"
                onClicked: {
                    containerSaturationSlider.value = 100;
                    SettingsData.set("containerSaturation", 100);
                }
            }

        }

        StyledText {
            width: parent.width
            text: "Strength of Dux's tinted container surfaces across cards, badges and highlights (0% neutral – 200% vivid)."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: containerSaturationSlider

            width: parent.width
            minimum: 0
            maximum: 200
            step: 5
            unit: "%"
            wheelEnabled: false
            value: SettingsData.containerSaturation
            onSliderDragFinished: function(finalValue) {
                if (finalValue !== SettingsData.containerSaturation)
                    SettingsData.set("containerSaturation", finalValue);
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SettingsData.buttonColorMode !== "undefined"

        StyledText {
            text: "Button color"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Palette role used for primary action buttons across Dux shell surfaces."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.shellButtonColorOptions, SettingsData.buttonColorMode || "primary")
            options: root.shellButtonColorOptions.map(function(o) {
                return o.label;
            })
            optionColorMap: root.colorMapFromOptions(root.shellButtonColorOptions)
            onValueChanged: function(label) {
                const mode = root.valueForLabel(root.shellButtonColorOptions, label);
                if (mode && mode !== SettingsData.buttonColorMode)
                    SettingsData.set("buttonColorMode", mode);
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SettingsData.controlCenterTileColorMode !== "undefined"

        StyledText {
            text: "Control Center tile color"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Palette role used for active tiles inside Dux Control Center."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            currentValue: root.labelForValue(root.shellButtonColorOptions, SettingsData.controlCenterTileColorMode || "primary")
            options: root.shellButtonColorOptions.map(function(o) {
                return o.label;
            })
            optionColorMap: root.colorMapFromOptions(root.shellButtonColorOptions)
            onValueChanged: function(label) {
                const mode = root.valueForLabel(root.shellButtonColorOptions, label);
                if (mode && mode !== SettingsData.controlCenterTileColorMode)
                    SettingsData.set("controlCenterTileColorMode", mode);
            }
        }

    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SettingsData.controlCenterIconScale !== "undefined"

        StyledText {
            text: "Control Center icon size"
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.surfaceText
        }

        DSlider {
            id: ccScale
            width: parent.width
            minimum: 50
            maximum: 150
            step: 5
            unit: "%"
            wheelEnabled: false
            Binding on value {
                when: !ccScale.isDragging
                value: Math.round((SettingsData.controlCenterIconScale || 1) * 100)
            }
            onSliderDragFinished: value => SettingsData.set("controlCenterIconScale", value / 100)
        }
    }

    ThemeSyncColorPickerRow {
        width: parent.width
        visible: typeof SettingsData.widgetIconColor !== "undefined"
        text: "Bar widget icons"
        pickerTitle: "Bar widget icon color"
        defaultColor: Theme.surfaceText
        options: [{label: "Default", value: "default"}, {label: "Primary", value: "primary"},
            {label: "Secondary", value: "secondary"}, {label: "Tertiary", value: "tertiary"}, {label: "Custom", value: "custom"}]
        currentMode: SettingsData.widgetIconColor || "default"
        customColor: SettingsData.widgetIconCustomColor || Theme.surfaceText
        onModeSelected: mode => SettingsData.set("widgetIconColor", mode)
        onCustomColorSelected: color => SettingsData.set("widgetIconCustomColor", color.toString())
    }

    ThemeSyncColorPickerRow {
        width: parent.width
        visible: typeof SettingsData.widgetActiveColor !== "undefined"
        text: "Active bar widgets"
        pickerTitle: "Active widget color"
        options: [{label: "Primary", value: "primary"}, {label: "Secondary", value: "secondary"},
            {label: "Tertiary", value: "tertiary"}, {label: "None", value: "none"}, {label: "Custom", value: "custom"}]
        currentMode: SettingsData.widgetActiveColor || "primary"
        customColor: SettingsData.widgetActiveCustomColor || Theme.primary
        onModeSelected: mode => SettingsData.set("widgetActiveColor", mode)
        onCustomColorSelected: color => SettingsData.set("widgetActiveCustomColor", color.toString())
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.surfaceRolesAvailable

        DButton {
            variant: "tonal"
            iconName: root.showSurfaceRoles ? "expand_less" : "expand_more"
            text: root.showSurfaceRoles ? "Hide surface color roles" : "Customize surface color roles (5)"
            onClicked: root.showSurfaceRoles = !root.showSurfaceRoles
        }

        Column {
            width: parent.width
            spacing: Theme.spacingM
            visible: root.showSurfaceRoles

            ThemeSyncColorPickerRow {
                text: "Host surface"
                description: "Base background role for bars, panels and shell containers."
                options: root.shellSurfaceColorOptions
                currentMode: SettingsData.hostSurfaceColor || "default"
                customColor: Qt.color(SettingsData.hostSurfaceCustomColor || "#6750A4")
                defaultColor: typeof Theme.surfaceLadder !== "undefined" ? Theme.surfaceLadder.host : Theme.surface
                pickerTitle: "Host surface custom color"
                showReset: (SettingsData.hostSurfaceColor || "default") !== "default"
                onModeSelected: function(mode) {
                    SettingsData.set("hostSurfaceColor", mode);
                }
                onCustomColorSelected: function(c) {
                    SettingsData.set("hostSurfaceCustomColor", c.toString());
                }
                onResetRequested: function() {
                    SettingsData.set("hostSurfaceColor", "default");
                }
            }

            ThemeSyncColorPickerRow {
                text: "Card surface"
                description: "Elevated cards inside Dux settings and modal views."
                options: root.shellSurfaceColorOptions
                currentMode: SettingsData.cardSurfaceColor || "default"
                customColor: Qt.color(SettingsData.cardSurfaceCustomColor || "#6750A4")
                defaultColor: typeof Theme.surfaceLadder !== "undefined" ? Theme.surfaceLadder.card : Theme.surfaceContainer
                pickerTitle: "Card surface custom color"
                showReset: (SettingsData.cardSurfaceColor || "default") !== "default"
                onModeSelected: function(mode) {
                    SettingsData.set("cardSurfaceColor", mode);
                }
                onCustomColorSelected: function(c) {
                    SettingsData.set("cardSurfaceCustomColor", c.toString());
                }
                onResetRequested: function() {
                    SettingsData.set("cardSurfaceColor", "default");
                }
            }

            ThemeSyncColorPickerRow {
                text: "Chip surface"
                description: "Dropdown triggers, fields and secondary control fills."
                options: root.shellSurfaceColorOptions
                currentMode: SettingsData.chipSurfaceColor || "default"
                customColor: Qt.color(SettingsData.chipSurfaceCustomColor || "#6750A4")
                defaultColor: typeof Theme.surfaceLadder !== "undefined" ? Theme.surfaceLadder.chip : Theme.surfaceContainerHigh
                pickerTitle: "Chip surface custom color"
                showReset: (SettingsData.chipSurfaceColor || "default") !== "default"
                onModeSelected: function(mode) {
                    SettingsData.set("chipSurfaceColor", mode);
                }
                onCustomColorSelected: function(c) {
                    SettingsData.set("chipSurfaceCustomColor", c.toString());
                }
                onResetRequested: function() {
                    SettingsData.set("chipSurfaceColor", "default");
                }
            }

            ThemeSyncColorPickerRow {
                visible: typeof SettingsData.chipSurfaceNestedColor !== "undefined"
                text: "Nested chip surface"
                description: "Chips nested inside elevated surface cards."
                options: root.shellSurfaceColorOptions
                currentMode: SettingsData.chipSurfaceNestedColor || "default"
                customColor: Qt.color(SettingsData.chipSurfaceNestedCustomColor || "#6750A4")
                defaultColor: typeof Theme.surfaceLadder !== "undefined" && Theme.surfaceLadder.chipNested !== undefined ? Theme.surfaceLadder.chipNested : Theme.surfaceContainerHighest
                pickerTitle: "Nested chip custom color"
                showReset: (SettingsData.chipSurfaceNestedColor || "default") !== "default"
                onModeSelected: function(mode) {
                    SettingsData.set("chipSurfaceNestedColor", mode);
                }
                onCustomColorSelected: function(c) {
                    SettingsData.set("chipSurfaceNestedCustomColor", c.toString());
                }
                onResetRequested: function() {
                    SettingsData.set("chipSurfaceNestedColor", "default");
                }
            }

            ThemeSyncColorPickerRow {
                visible: typeof SettingsData.tooltipSurfaceColor !== "undefined"
                text: "Tooltip surface"
                description: "Floating tooltips and rich hover popups."
                options: root.shellSurfaceColorOptions
                currentMode: SettingsData.tooltipSurfaceColor || "default"
                customColor: Qt.color(SettingsData.tooltipSurfaceCustomColor || "#6750A4")
                defaultColor: Theme.inverseSurface
                pickerTitle: "Tooltip surface custom color"
                showReset: (SettingsData.tooltipSurfaceColor || "default") !== "default"
                onModeSelected: function(mode) {
                    SettingsData.set("tooltipSurfaceColor", mode);
                }
                onCustomColorSelected: function(c) {
                    SettingsData.set("tooltipSurfaceCustomColor", c.toString());
                }
                onResetRequested: function() {
                    SettingsData.set("tooltipSurfaceColor", "default");
                }
            }

        }

    }


    component ShellChoice: Column {
        id: choice

        required property string title
        required property string key
        required property var labels
        required property var values

        width: parent.width
        spacing: Theme.spacingS
        visible: typeof SettingsData[key] !== "undefined"

        StyledText {
            text: choice.title
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.surfaceText
        }

        DButtonGroup {
            width: parent.width
            fillWidth: true
            model: choice.labels
            currentIndex: choice.values.indexOf(SettingsData[choice.key])
            onSelectionChanged: function(index, selected) {
                const next = choice.values[index];
                if (selected && next && next !== SettingsData[choice.key])
                    SettingsData.set(choice.key, next);
            }
        }
    }

    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
