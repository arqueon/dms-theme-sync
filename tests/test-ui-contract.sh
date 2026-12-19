#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
settings="$ROOT/ThemeSyncSettings.qml"
dialog="$ROOT/ThemeSyncDialog.qml"
tabbar="$ROOT/ThemeSyncTabBar.qml"
service="$ROOT/ThemeSyncService.qml"
settings_ui=("$ROOT"/ThemeSyncSettings.qml "$ROOT"/ThemeSync*Tab.qml)

if grep -rnE '\bDank(Button|TextField|ActionButton|Dropdown|Slider|Toggle|Icon|Modal)\b' "$ROOT"/*.qml >/dev/null; then
    printf 'Deprecated Dank* or DankModal widget reference found in QML\n' >&2
    exit 1
fi

# Window must be a movable, resizable DFloatingWindow rather than an immobile DModal
if grep -rnE '\bDModal\b' "$dialog" >/dev/null; then
    printf 'ThemeSyncDialog.qml still uses fixed DModal instead of DFloatingWindow\n' >&2
    exit 1
fi
grep -Fq 'DFloatingWindow {' "$dialog"
grep -Fq 'DWindowHeader {' "$dialog"
grep -Fq 'FloatingWindowControls {' "$dialog"
grep -Fq 'ThemeSyncTabBar {' "$dialog"

# All 6 modular tabs must be wired into the tab bar and settings host
for tab_id in appearance typography icons toolkits targets sync; do
    grep -Fq "\"id\": \"$tab_id\"" "$tabbar"
done
for tab_comp in ThemeSyncAppearanceTab ThemeSyncTypographyTab ThemeSyncIconsCursorTab ThemeSyncToolkitsTab ThemeSyncTargetsTab ThemeSyncBackupsTab; do
    [[ -f "$ROOT/$tab_comp.qml" ]] || { printf 'Missing %s.qml\n' "$tab_comp" >&2; exit 1; }
    grep -Fq "$tab_comp {" "$settings"
    grep -Fq 'function loadValue()' "$ROOT/$tab_comp.qml"
done

grep -Fq 'names = ["blue", "purple", "green", "orange", "red", "cyan", "pink", "amber", "coral", "monochrome"]' "${settings_ui[@]}"
grep -Fq 'function selectIconTheme(value, lightMode)' "${settings_ui[@]}"
grep -Fq 'id: iconThemeVerifyTimer' "${settings_ui[@]}"
grep -Fq 'Dux kept ' "${settings_ui[@]}"
grep -Fq 'SettingsData.setIconThemeForMode(value, targetLight)' "${settings_ui[@]}"
grep -Fq 'text: "Separate light and dark themes"' "${settings_ui[@]}"
grep -Fq '"discoveredIconThemes": root.discoveredIconThemes' "$service"
grep -Fq '"iconThemePerMode": root.iconThemePerMode' "$service"
grep -Fq 'function parseFlatpakDiagnostic(text)' "${settings_ui[@]}"
grep -Fq 'text: root.flatpakDiagnosticBusy ? "Checking…" : "Check per-app Flatpak overrides"' "${settings_ui[@]}"
grep -Fq 'nothing was changed.' "${settings_ui[@]}"

# DSlider assigns to its own value while dragging, which replaces the
# declarative value binding. Reset actions must therefore restore both the
# visible slider and the backing setting, as Dux SettingsSliderRow does.
grep -Fq 'matugenContrastSlider.value = 0;' "${settings_ui[@]}"
grep -Fq 'duxFontWeightSlider.value = Font.Normal;' "${settings_ui[@]}"
grep -Fq 'duxFontScaleSlider.value = 100;' "${settings_ui[@]}"
grep -Fq 'cursorSizeSlider.value = 24;' "${settings_ui[@]}"
grep -Fq 'regularFontSizeSlider.value = 11;' "${settings_ui[@]}"
grep -Fq 'monoFontSizeSlider.value = 12;' "${settings_ui[@]}"
grep -Fq 'documentFontSizeSlider.value = 11;' "${settings_ui[@]}"
grep -Fq 'backupRetentionSlider.value = 10;' "${settings_ui[@]}"
grep -Fq 'niriBorderOpacitySlider.value = 70;' "${settings_ui[@]}"
grep -Fq 'appSurfaceDepthValue' "${settings_ui[@]}"
grep -Fq 'appSurfaceTintValue' "${settings_ui[@]}"
grep -Fq 'text: "Dark surface depth"' "${settings_ui[@]}"
grep -Fq 'text: "App background tint"' "${settings_ui[@]}"
grep -Fq 'Double surface tint active:' "${settings_ui[@]}"
grep -Fq 'probeQt6ctLoadable' "${settings_ui[@]}"
grep -Fq 'reloadAllTabToggles()' "$settings"
grep -Fq 'function cursorSizes(name)' "$ROOT/ThemeSyncIconPacks.qml"
grep -Fq 'function nearestCursorSize(sizes, requested)' "$ROOT/ThemeSyncIconPacks.qml"
grep -Fq 'root.packs.nearestCursorSize(' "$ROOT/ThemeSyncIconsCursorTab.qml"
grep -Fq 'isUserSelectableIconPack' "$service"
grep -Fq -- '--sync-mode-with-portal' "$service"
grep -Fq '"doubleSurfaceTint": root.doubleSurfaceTint' "$service"
grep -Fq 'ThemeSyncPaletteGrid' "${settings_ui[@]}"
grep -Fq 'ThemeSyncColorPickerRow' "${settings_ui[@]}"
grep -Fq 'text: "Terminal ANSI palette"' "${settings_ui[@]}"
grep -Fq 'text: "Dux shell surfaces & layout"' "${settings_ui[@]}"
grep -Fq 'text: "Companion assets"' "${settings_ui[@]}"
grep -Fq 'text: "Niri focused border"' "${settings_ui[@]}"
# Internal Dux shell-chrome controls and isolated Discord toggles must remain
# delegated to Dux Settings ("Dux commands, Theme Sync propagates").
for pruned_label in \
    'text: "Scroll shadows"' \
    'title: "Dux settings window layout"' \
    'title: "Control Center and dashboard editor"' \
    'text: "Bar widget icons"' \
    'text: "Active bar widgets"' \
    'text: "Rounded screen corners"' \
    'text: "Equicord"' \
    'text: "BetterDiscord"'; do
    if grep -Fq "$pruned_label" "${settings_ui[@]}"; then
        printf 'Pruned internal Dux control %s reappeared in plugin UI\n' "$pruned_label" >&2
        exit 1
    fi
done
grep -Fq 'niriBorderModeValue' "${settings_ui[@]}"
grep -Fq 'function onMatugenCompleted(mode, result)' "$service"
grep -Fq 'resolveAppliedIconTheme' "$service"
grep -Fq '"uniformListBg": root.uniformListBg' "$service" 2>/dev/null || true
grep -Fq '"appSurfaceDepth": root.appSurfaceDepth' "$service"
grep -Fq '"appSurfaceTint": root.appSurfaceTint' "$service"
grep -Fq '"appSurfacesActive": root.appSurfacesActive' "$service"
grep -Fq '"dms21": root.dms21' "$service"
grep -Fq '"dms22Icons": root.dms22Icons' "$service"
grep -Fq 'readonly property bool cursorColorDeferred: false' "$service"
grep -Fq '"cursorColorDeferred": root.cursorColorDeferred' "$service"
grep -Fq '"applyFontScale": root.applyFontScale' "$service"
grep -Fq '"effectiveRegularFontSize": root.effectiveRegularSize' "$service"
grep -Fq '"effectiveMonoFontSize": root.effectiveMonoSize' "$service"
grep -Fq -- '--opentype-weight' "$service"
grep -Fq 'settingKey: "applyFontScale"' "$ROOT/ThemeSyncTypographyTab.qml"
grep -Fq 'settingKey: "syncTerminalFonts"' "$ROOT/ThemeSyncTypographyTab.qml"
grep -Fq 'SettingsData.displayFontFamily' "$ROOT/ThemeSyncTypographyTab.qml"
grep -Fq '"value": "low"' "${settings_ui[@]}"
grep -Fq '"value": "medium"' "${settings_ui[@]}"
grep -Fq 'readonly property bool dux22TiledAppIcons:' "${settings_ui[@]}"
grep -Fq 'visible: typeof SettingsData.iconTileColor !== "undefined" && root.dux22TiledAppIcons' "${settings_ui[@]}"
grep -Fq 'SettingsData.iconColorSource' "${settings_ui[@]}"
grep -Fq 'SettingsData.iconTileStyle' "${settings_ui[@]}"
for key in iconFinish iconFinishStrength iconFileStyle iconAppStyle iconShape matugenSurfaceTint darkSurfaceStyle; do
    grep -Fq "SettingsData.$key" "${settings_ui[@]}"
    grep -Fq "\"$key\":" "$service"
done
for key in matugenChromiumPolicy matugenBrowserProfiles; do
    grep -Fq "SettingsData.$key" "${settings_ui[@]}"
done
for status_key in widgetIconColor widgetActiveColor switchStateIcons; do
    grep -Fq "SettingsData.$status_key" "$service"
done
grep -Fq 'value: root.editedIconTheme' "${settings_ui[@]}"
grep -Fq 'text: "Use Dux Icons"' "${settings_ui[@]}"
grep -Fq 'root.iconThemePerMode && root.editLightIcons' "${settings_ui[@]}"
grep -Fq 'root.editingActiveMode' "${settings_ui[@]}"
grep -Fq 'SettingsData.removePluginSetting(root.pluginId, key)' "$service"
if grep -Ei 'Papirus|syncFolderColor|iconFolderRecolor' "$ROOT/ThemeSyncIconsCursorTab.qml" ||
   grep -Ei 'Papirus|DankFolders|folder[_-]overlay|sync-folder-color' "$ROOT"/scripts/{apply-theme,reload-application-theme}.sh; then
    printf 'Retired folder recoloring code is still active\n' >&2
    exit 1
fi
packs="$ROOT/ThemeSyncIconPacks.qml"
for option in app-style-glass highlight finish-strength self-colored --probe; do
    grep -Fq -- "$option" "$packs"
done
grep -Fq 'ticket !== packs.revision' "$packs"
grep -Fq 'PopoutService.toggleProfilePicker()' "${settings_ui[@]}"
for page in personalization wallpaper_folders lock_screen profiles theme_surfaces surface_shadows theme_icons theme_cursor theme_fonts theme_apps; do
    grep -Fq "PopoutService.openSettingsWithTab(\"$page\")" "${settings_ui[@]}"
done
grep -Fq 'onProfileSwitchingChanged:' "$service"
grep -Fq 'root.runningSignature === root.configSignature' "$service"
grep -Fq 'onCcWidgetToggled:' "$ROOT/ThemeSyncWidget.qml"
grep -Fq '"control-center"' "$ROOT/plugin.json"
if grep -Eq 'SettingsData.icon(Gradient|OwnTone|TileTone)\b' "$ROOT"/*.qml; then
    printf 'Found a pre-release icon setting removed in Dux 2.2.0\n' >&2
    exit 1
fi
grep -Fq '"iconColorSource":' "$service"

printf 'ui capability contract: ok\n'
