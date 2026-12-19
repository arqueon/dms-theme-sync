import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.Services

PluginComponent {
    id: root

    property bool applying: false
    property bool pendingApply: false
    property bool manualRequest: false
    property string currentAction: "idle"
    property string appliedSignature: ""
    property string runningSignature: ""
    property string matugenExportRetrySignature: ""
    property bool ready: false
    property int lastExitCode: -1
    property string lastOutput: "Not applied yet"
    readonly property bool autoSync: pluginData.autoSync !== undefined ? pluginData.autoSync : true
    readonly property string regularFont: SettingsData.fontFamily || "sans-serif"
    readonly property string monoFont: SettingsData.monoFontFamily || "monospace"
    // Not SettingsData.displayFontFamily: in Dux 2.0 that is the headline face
    // (default "DM Serif Display", loaded from the shell's own assets and not
    // installed for fontconfig), so it is neither a body font nor resolvable by
    // GTK/Qt. The settings panel promises "Same as regular font".
    readonly property string documentFont: pluginData.documentFontFamily || regularFont
    readonly property real fontScale: Number(SettingsData.fontScale || 1)
    // Optional coupling (approved 2026-11-24): apply Dux's UI scale to
    // application font sizes too. Off by default — the plugin's sliders stay
    // absolute points unless the user opts in. The helper rounds the scaled
    // sizes to whole points because Qt's font strings and several parsers
    // expect integers.
    readonly property bool applyFontScale: pluginData.applyFontScale !== undefined ? pluginData.applyFontScale : false
    readonly property real fontScaleEffective: applyFontScale ? fontScale : 1
    // Dux publishes the OpenType weight (100-900); Qt's legacy QFont string
    // stores 0-99, where 50 is normal. Passing 400 straight through makes Qt6
    // clamp it to Black, so convert instead of copying. The scale is not
    // linear: use Qt's own table (qfont.cpp convertWeights), which is also
    // what Qt applies, nearest-match, when it reads the 10-field string back.
    readonly property int qtFontWeight: {
        const weight = Number(SettingsData.fontWeight || 400);
        if (!isFinite(weight))
            return 50;
        const table = [[100, 0], [200, 12], [300, 25], [400, 50], [500, 57], [600, 63], [700, 75], [800, 81], [900, 87]];
        let legacy = 50;
        let closest = Infinity;
        for (let i = 0; i < table.length; i++) {
            const dist = Math.abs(table[i][0] - weight);
            if (dist < closest) {
                closest = dist;
                legacy = table[i][1];
            }
        }
        return legacy;
    }
    readonly property int openTypeFontWeight: {
        const weight = Number(SettingsData.fontWeight || 400);
        if (!isFinite(weight))
            return 400;
        return Math.max(100, Math.min(900, Math.round(weight)));
    }
    readonly property int regularSize: Number(pluginData.regularFontSize || 11)
    readonly property int monoSize: Number(pluginData.monoFontSize || 12)
    readonly property int documentSize: Number(pluginData.documentFontSize || 11)
    readonly property int effectiveRegularSize: Math.round(regularSize * fontScaleEffective)
    readonly property int effectiveMonoSize: Math.round(monoSize * fontScaleEffective)
    readonly property int effectiveDocumentSize: Math.round(documentSize * fontScaleEffective)
    readonly property string logicalIconTheme: SettingsData.iconTheme || "System Default"
    readonly property string appliedIconTheme: (typeof SettingsData.resolveAppliedIconTheme === "function" ? SettingsData.resolveAppliedIconTheme() : "") || logicalIconTheme
    readonly property string iconFolderStateApplied: (typeof SettingsData.iconFolderState !== "undefined" && SettingsData.iconFolderState && SettingsData.iconFolderState.applied) ? String(SettingsData.iconFolderState.applied) : ""
    // dux-icons is a generator, not an installed theme. Preserve toolkit
    // values until Dux publishes a generation belonging to this selection.
    readonly property bool iconGenerationPending: dms22Icons && logicalIconTheme === "dux-icons" && appliedIconTheme === logicalIconTheme
    readonly property string iconTheme: {
        if (iconGenerationPending)
            return "System Default";
        if (!syncFolderColorRequested && logicalIconTheme.endsWith(overlaySuffix))
            return folderBaseTheme;
        return dms22Icons ? appliedIconTheme : logicalIconTheme;
    }
    readonly property string activeProfile: typeof SessionData.activeConfigProfile === "string" ? SessionData.activeConfigProfile : ""
    readonly property bool profileSwitching: typeof ConfigProfileService !== "undefined" && ConfigProfileService.switching
    readonly property string surfaceTint: typeof SettingsData.matugenSurfaceTint === "string" ? SettingsData.matugenSurfaceTint : ""
    readonly property string darkSurfaceStyle: typeof SettingsData.darkSurfaceStyle === "string" ? SettingsData.darkSurfaceStyle : ""
    readonly property bool iconThemePerMode: typeof SettingsData.iconThemePerMode !== "undefined" ? SettingsData.iconThemePerMode : false
    readonly property string iconThemeDark: typeof SettingsData.iconThemeDark !== "undefined" ? SettingsData.iconThemeDark : logicalIconTheme
    readonly property string iconThemeLight: typeof SettingsData.iconThemeLight !== "undefined" ? SettingsData.iconThemeLight : logicalIconTheme
    readonly property bool hasDmsIconThemes: typeof SettingsData !== "undefined" && Array.isArray(SettingsData.availableIconThemes) && SettingsData.availableIconThemes.some(function(name) {
        return name && name !== "System Default";
    })
    property var fallbackIconThemes: []
    readonly property var discoveredIconThemes: hasDmsIconThemes ? SettingsData.availableIconThemes.filter(function(name) {
        return name && name !== "System Default";
    }) : fallbackIconThemes
    readonly property string cursorTheme: (SettingsData.cursorSettings && SettingsData.cursorSettings.theme) || "System Default"
    readonly property int cursorSize: Number((SettingsData.cursorSettings && SettingsData.cursorSettings.size) || 24)
    readonly property string colorMode: Theme.isLightMode ? "light" : "dark"
    readonly property bool lightIconMode: iconThemePerMode && colorMode === "light"
    readonly property string gtkThemeLight: pluginData.gtkThemeLight || "auto"
    readonly property string gtkThemeDark: pluginData.gtkThemeDark || "auto"
    readonly property string qtPlatformTheme: pluginData.qtPlatformTheme || "preserve"
    readonly property string qtStyle: pluginData.qtStyle || "Fusion"
    // "manual" keeps the two knobs above authoritative; every other mode hands
    // the helper a coherent route (native/Kvantum pair, generated Kvantum,
    // kcolorscheme, gtk3, auto).
    readonly property string qtSyncMode: pluginData.qtSyncMode || "manual"
    readonly property bool applyMatugenColors: pluginData.applyMatugenColors !== undefined ? pluginData.applyMatugenColors : true
    readonly property bool syncKde: pluginData.syncKde !== undefined ? pluginData.syncKde : true
    readonly property bool syncXsettingsd: pluginData.syncXsettingsd !== undefined ? pluginData.syncXsettingsd : true
    readonly property bool syncTerminalFonts: pluginData.syncTerminalFonts !== undefined ? pluginData.syncTerminalFonts : false
    // Folder recolouring only exists for Papirus, whose ~80 colour variants the
    // helper maps onto the Matugen accent. Any other icon theme: leave it alone.
    readonly property string overlaySuffix: "-DankFolders"
    // Once the overlay is applied it *is* SettingsData.iconTheme, so the base to
    // derive from has to be remembered rather than inferred.
    readonly property string savedFolderBaseTheme: lightIconMode ? (pluginData.folderColorBaseThemeLight || pluginData.folderColorBaseTheme || "") : (pluginData.folderColorBaseThemeDark || pluginData.folderColorBaseTheme || "")
    readonly property string folderBaseTheme: logicalIconTheme.endsWith(overlaySuffix) ? (savedFolderBaseTheme || logicalIconTheme.slice(0, -overlaySuffix.length)) : logicalIconTheme
    readonly property string folderBaseThemeDark: iconThemeDark.endsWith(overlaySuffix) ? (pluginData.folderColorBaseThemeDark || iconThemeDark.slice(0, -overlaySuffix.length)) : iconThemeDark
    readonly property string folderBaseThemeLight: iconThemeLight.endsWith(overlaySuffix) ? (pluginData.folderColorBaseThemeLight || iconThemeLight.slice(0, -overlaySuffix.length)) : iconThemeLight
    readonly property bool iconThemeSupportsFolderColor: folderBaseTheme.indexOf("Papirus") === 0
    readonly property bool papirusInstalled: discoveredIconThemes.some(function(name) {
        return name.indexOf("Papirus") === 0;
    })
    readonly property string folderColorCapability: nativeFolderRecolor || logicalIconTheme === "dux-icons" ? "native" : (iconThemeSupportsFolderColor ? "ready" : "blocked")
    readonly property string folderColorReason: folderColorCapability === "native" ? "Dux controls folder colors" : (iconThemeSupportsFolderColor ? "Papirus selected" : (papirusInstalled ? "Papirus installed but Dux uses " + logicalIconTheme : "Papirus not installed"))
    readonly property bool syncFolderColorRequestedRaw: pluginData.syncFolderColor !== undefined ? pluginData.syncFolderColor : false
    // Merely having a native pipeline does not mean it is on or that
    // the selected Papirus variant has recolorable folders.
    readonly property bool dms22Icons: typeof SettingsData.iconFolderRecolor !== "undefined"
    readonly property bool nativeFolderRecolor: dms22Icons && !!SettingsData.iconFolderRecolor
    readonly property bool folderColorDeferred: syncFolderColorRequestedRaw && nativeFolderRecolor
    readonly property bool syncFolderColorRequested: syncFolderColorRequestedRaw && !nativeFolderRecolor
    readonly property string inactiveIconTheme: lightIconMode ? iconThemeDark : iconThemeLight
    readonly property string keepFolderOverlay: syncFolderColorRequested && inactiveIconTheme.endsWith(overlaySuffix) ? inactiveIconTheme : ""
    readonly property bool syncFolderColor: syncFolderColorRequested && iconThemeSupportsFolderColor
    readonly property string folderOverlayTheme: folderBaseTheme + overlaySuffix
    // Cursor accent variants only exist for material-bibata-cursor's
    // Bibata-Material-* packs; the helper maps the Matugen accent onto the
    // nearest installed one. As with the folder overlay, once a variant is
    // applied it *is* SettingsData's cursor theme, so the theme to fall back
    // to has to be remembered rather than inferred.
    readonly property string materialCursorPrefix: "Bibata-Material-"
    readonly property string cursorBaseTheme: cursorTheme.indexOf(materialCursorPrefix) === 0 ? (pluginData.cursorColorBaseTheme || "System Default") : cursorTheme
    // Dux 2.2 adds cursor theme install/remove management only; it does not
    // recolor cursors by Matugen accent, so syncCursorColor stays active.
    readonly property bool syncCursorColorRequestedRaw: pluginData.syncCursorColor !== undefined ? pluginData.syncCursorColor : false
    readonly property bool cursorColorDeferred: false
    readonly property bool syncCursorColor: syncCursorColorRequestedRaw
    // Configurable focused-border override for Niri: off (Dux pure primary),
    // soften (primary with adjustable alpha), role (secondary/tertiary/outline/
    // primary_container/surface_variant), or gradient (primary -> target role).
    // Preserves backwards compatibility with dimNiriBorder when niriBorderMode
    // has not been stored explicitly.
    readonly property bool dimNiriBorder: pluginData.dimNiriBorder !== undefined ? pluginData.dimNiriBorder : false
    readonly property string niriBorderMode: pluginData.niriBorderMode !== undefined && pluginData.niriBorderMode !== "" ? String(pluginData.niriBorderMode) : (dimNiriBorder ? "soften" : "off")
    readonly property int niriBorderOpacity: {
        const v = Number(pluginData.niriBorderOpacity);
        return isFinite(v) && v >= 30 && v <= 100 ? Math.round(v) : 70;
    }
    readonly property string niriBorderRole: pluginData.niriBorderRole ? String(pluginData.niriBorderRole) : "secondary"
    readonly property string niriBorderGradientTo: pluginData.niriBorderGradientTo ? String(pluginData.niriBorderGradientTo) : "secondary"
    readonly property bool syncFlatpak: pluginData.syncFlatpak !== undefined ? pluginData.syncFlatpak : false
    // Only the user's toggle. Whether Kvantum actually applies is the helper's
    // call: it resolves an "auto" style first, and gating here on
    // qtStyle === "kvantum" made auto skip the render — the style landed in
    // qt6ct.conf but the theme was never rendered or selected, so Qt painted
    // whatever kvantum.kvconfig last pointed at (Celestial, with bold text).
    readonly property bool syncKvantum: pluginData.syncKvantum !== undefined ? pluginData.syncKvantum : false
    // No file-manager exposes a toggle for the alternating list stripes; they
    // follow QPalette::AlternateBase, whose source depends on the Qt route. The
    // helper equalises it on every surface the plugin owns (derived .colors,
    // DankMatugen render, pair-theme shadow copy) and reports the rest.
    readonly property bool uniformListBg: pluginData.uniformListBg !== undefined ? pluginData.uniformListBg : false
    readonly property string appSurfaceDepth: (pluginData.appSurfaceDepth === "balanced" || pluginData.appSurfaceDepth === "charcoal" || pluginData.appSurfaceDepth === "deep") ? pluginData.appSurfaceDepth : "dux"
    readonly property string appSurfaceTint: (pluginData.appSurfaceTint === "neutral" || pluginData.appSurfaceTint === "subtle" || pluginData.appSurfaceTint === "expressive" || pluginData.appSurfaceTint === "secondary" || pluginData.appSurfaceTint === "tertiary") ? pluginData.appSurfaceTint : "dux"
    readonly property bool appSurfacesActive: applyMatugenColors && (appSurfaceTint !== "dux" || (appSurfaceDepth !== "dux" && colorMode === "dark"))

    // The Kvantum templates want 12 Material roles. Theme exposes most of them
    // as properties; the rest live on currentThemeData, and the fallbacks below
    // mirror what Dux itself does in Theme.buildMatugenColorsFromTheme().
    function hex6(c) {
        const s = String(c);                 // QML colors serialise as #aarrggbb
        return s.length === 9 ? "#" + s.slice(3) : s;
    }
    readonly property string kvantumColors: {
        const td = Theme.currentThemeData || {};
        const pick = (...cs) => hex6(cs.find(c => c) || Theme.surface);
        const roles = {
            primary: Theme.primary,
            secondary: Theme.secondary,
            tertiary: Theme.tertiary,
            // surfaceText, not the onSurface alias: in the running shell that
            // alias can sit frozen at opaque black while surfaceText is correct
            // (seen live: onSurface=#000000, surfaceText=#f9dcd5). surfaceText
            // is what Dux paints its own bar text with, so it cannot drift.
            on_surface: pick(td.surfaceText, Theme.surfaceText),
            surface: Theme.surface,
            surface_variant: Theme.surfaceVariant,
            surface_container_low: Theme.surfaceContainerLow,
            surface_container: Theme.surfaceContainer,
            surface_container_high: Theme.surfaceContainerHigh,
            surface_container_highest: Theme.surfaceContainerHighest,
            surface_bright: pick(td.surfaceBright, Theme.surfaceContainerHighest),
            surface_dim: pick(td.surfaceDim, Theme.background),
            inverse_on_surface: pick(td.inverseOnSurface, Theme.background),
            inverse_primary: pick(td.inversePrimary, Theme.primary),
            primary_fixed_dim: pick(td.primaryFixedDim, Theme.primary),
            tertiary_fixed_dim: pick(td.tertiaryFixedDim, Theme.tertiary, Theme.secondary)
        };
        return Object.keys(roles).map(k => k + "=" + hex6(roles[k])).join(";");
    }
    readonly property bool backupEnabled: pluginData.backupEnabled !== undefined ? pluginData.backupEnabled : true
    readonly property int backupRetention: Number(pluginData.backupRetention || 10)
    // Dux 2.0 ("dux") moved Qt and KDE colour export into the shell. Probing for
    // a settings key introduced in 2.0 keeps this loadable on 1.5/1.6.
    readonly property bool dms20: typeof SettingsData.containerSaturation !== "undefined" || typeof Theme.selectedContainer !== "undefined"
    // Dux 2.1 added interfaceStyle ("expressive"/"classic"), density,
    // sectionDividerOpacity, tooltipSurfaceColor, and Theme.matugenCompleted.
    readonly property bool dms21: typeof SettingsData.interfaceStyle !== "undefined" || typeof SettingsData.density !== "undefined"
    // Dux 2.0 can write qt5ct/qt6ct/qtengine colour files itself, on every palette
    // regeneration. Its qtXct templates only produce colors/matugen.conf (the
    // [Appearance] palette keys are written only by its manual "Apply Qt colors"
    // button), so report what Dux is configured to write rather than assume a clash.
    readonly property bool dmsQtTemplates: typeof SettingsData.runDmsMatugenTemplates !== "undefined" && SettingsData.runDmsMatugenTemplates && (SettingsData.matugenTemplateQt5ct !== false || SettingsData.matugenTemplateQt6ct !== false || SettingsData.matugenTemplateQtengine !== false)
    readonly property bool dmsKdeTemplate: typeof SettingsData.runDmsMatugenTemplates !== "undefined" && SettingsData.runDmsMatugenTemplates && SettingsData.matugenTemplateKcolorscheme !== false
    // One owner per palette. Dux 2.0's qt5ct/qt6ct templates only write
    // colors/matugen.conf and never point qtXct.conf at a palette, and its
    // KColorScheme step re-applies the scheme only when the mode changes, so
    // deferring on those templates left Qt without colours and kdeglobals stale.
    // Only an active Qt engine, which replaces qtXct.conf, takes the Qt palette;
    // KDE colours always stay with the plugin. Uniform lists need the plugin's
    // own scheme and keep ownership in every case.
    readonly property bool deferQtColors: qtengineActive && !uniformListBg && !appSurfacesActive
    readonly property bool deferKdeColors: false
    readonly property string qtColorOwner: deferQtColors ? "dms" : "plugin"
    readonly property string kdeColorOwner: deferKdeColors ? "dms" : "plugin"
    readonly property bool qtengineActive: typeof SettingsData.qtengineActive !== "undefined" && SettingsData.qtengineActive
    readonly property string materialSpec: typeof SettingsData.matugenSpec !== "undefined" ? (SettingsData.matugenSpec || "2021") : "2021"

    Process {
        running: !root.hasDmsIconThemes
        command: ["sh", "-c", "for base in \"$HOME/.icons\" \"$HOME/.local/share/icons\" /usr/local/share/icons /usr/share/icons; do [ -d \"$base\" ] || continue; for dir in \"$base\"/*; do [ -f \"$dir/index.theme\" ] || continue; grep -q '^Directories=' \"$dir/index.theme\" || continue; basename \"$dir\"; done; done | grep -vxE 'default|hicolor|locolor' | LC_ALL=C sort -fu"]

        stdout: StdioCollector {
            onStreamFinished: root.fallbackIconThemes = (text || "").split("\n").map(function(name) {
                return name.trim();
            }).filter(function(name) {
                return name !== "";
            })
        }
    }
    readonly property string configSignature: JSON.stringify([regularFont, monoFont, documentFont, regularSize, monoSize, documentSize, fontScaleEffective, qtFontWeight, openTypeFontWeight, activeProfile, surfaceTint, darkSurfaceStyle, nativeFolderRecolor, logicalIconTheme, iconTheme, iconFolderStateApplied, iconThemeDark, iconThemeLight, iconThemePerMode, cursorTheme, cursorSize, colorMode, gtkThemeLight, gtkThemeDark, qtPlatformTheme, qtStyle, qtSyncMode, applyMatugenColors, syncKde, syncXsettingsd, syncTerminalFonts, syncFolderColorRequested, syncCursorColor, niriBorderMode, niriBorderOpacity, niriBorderRole, niriBorderGradientTo, syncFlatpak, syncKvantum, uniformListBg, appSurfaceDepth, appSurfaceTint, materialSpec, deferQtColors, deferKdeColors, dms22Icons, kvantumColors])

    // The helper only builds the overlay; it never decides the icon theme. Dux
    // does, through setIconTheme(), which is also what marks lastAppliedIconTheme.
    // Writing the overlay straight into gsettings would look like an outside
    // change to Dux's own checkIconThemeDrift() and get the theme unmanaged.
    function setIconThemeForMode(themeName, light) {
        if (typeof SettingsData.setIconThemeForMode === "function")
            SettingsData.setIconThemeForMode(themeName, light);
        else if (light === lightIconMode)
            SettingsData.setIconTheme(themeName);
    }

    function reconcileIconTheme(output) {
        if (syncFolderColorRequested) {
            if (!syncFolderColor)
                return;
            if (output.indexOf("folder-color: accent") === -1)
                return;
            if (SettingsData.iconTheme !== folderOverlayTheme) {
                if (pluginService)
                    pluginService.savePluginData(pluginId, lightIconMode ? "folderColorBaseThemeLight" : "folderColorBaseThemeDark", folderBaseTheme);
                setIconThemeForMode(folderOverlayTheme, lightIconMode);
            }
            return;
        }

        if (iconThemeDark.endsWith(overlaySuffix))
            setIconThemeForMode(folderBaseThemeDark, false);
        if (iconThemeLight.endsWith(overlaySuffix))
            setIconThemeForMode(folderBaseThemeLight, true);
        if (pluginService) {
            pluginService.savePluginData(pluginId, "folderColorBaseThemeDark", "");
            pluginService.savePluginData(pluginId, "folderColorBaseThemeLight", "");
            pluginService.savePluginData(pluginId, "folderColorBaseTheme", "");
        }
    }

    // Same contract for the cursor: the helper chooses a Bibata-Material-*
    // variant, Dux applies it through setCursorTheme() (which also updates
    // XResources and the compositor cursor). The saved base is cleared after a
    // restore so a variant the user later picks by hand is never overridden.
    function reconcileCursorTheme(output) {
        if (syncCursorColor) {
            const match = output.match(/cursor-color: accent #[0-9a-fA-F]{6} -> (\S+)/);
            if (!match)
                return;
            const variant = match[1];
            if (cursorTheme === variant)
                return;
            if (pluginService)
                pluginService.savePluginData(pluginId, "cursorColorBaseTheme", cursorBaseTheme);
            SettingsData.setCursorTheme(variant);
            root.scheduleXresourcesPrune();
        } else if (cursorTheme.indexOf(materialCursorPrefix) === 0 && pluginData.cursorColorBaseTheme) {
            const base = pluginData.cursorColorBaseTheme;
            if (pluginService)
                pluginService.savePluginData(pluginId, "cursorColorBaseTheme", "");
            SettingsData.setCursorTheme(base);
            root.scheduleXresourcesPrune();
        }
    }

    function helperPath() {
        return Paths.strip(Qt.resolvedUrl("scripts/apply-theme.sh").toString());
    }

    function snapshotHelperPath() {
        return Paths.strip(Qt.resolvedUrl("scripts/theme-snapshot.sh").toString());
    }

    function themeReloadHelperPath() {
        return Paths.strip(Qt.resolvedUrl("scripts/reload-application-theme.sh").toString());
    }

    property string xresourcesBackupCleanup: "Not run yet"
    property int xresourcesBackupCleanupExitCode: -1

    function pruneXresourcesBackups() {
        if (xresourcesCleanupProcess.running)
            return;
        xresourcesCleanupProcess.command = [Paths.strip(Qt.resolvedUrl("scripts/prune-xresources-backups.sh").toString()), "--keep", String(backupRetention)];
        xresourcesCleanupProcess.running = true;
    }

    // Prune stale .Xresources backups only after cursor changes on pre-2.2
    // shells instead of polling on a repeating background timer.
    function scheduleXresourcesPrune() {
        if (!root.dms22Icons)
            xresourcesPruneTimer.restart();
    }

    Timer {
        id: xresourcesPruneTimer
        interval: 5000
        repeat: false
        onTriggered: root.pruneXresourcesBackups()
    }

    Process {
        id: xresourcesCleanupProcess
        onExited: function(exitCode) {
            root.xresourcesBackupCleanupExitCode = exitCode;
            root.xresourcesBackupCleanup = ((xresourcesCleanupOutput.text || "") + (xresourcesCleanupError.text || "")).trim();
            if (exitCode !== 0)
                console.warn("Xresources backup cleanup:", root.xresourcesBackupCleanup);
        }
        stdout: StdioCollector { id: xresourcesCleanupOutput }
        stderr: StdioCollector { id: xresourcesCleanupError }
    }

    function buildCommand(dryRun) {
        const args = [helperPath(), "--font", regularFont, "--mono-font", monoFont, "--document-font", documentFont, "--font-size", String(regularSize), "--mono-size", String(monoSize), "--document-size", String(documentSize), "--font-scale", String(fontScaleEffective), "--font-weight", String(qtFontWeight), "--opentype-weight", String(openTypeFontWeight), "--icon-theme", iconTheme, "--cursor-theme", cursorTheme, "--cursor-size", String(cursorSize), "--mode", colorMode, "--gtk-theme-light", gtkThemeLight, "--gtk-theme-dark", gtkThemeDark, "--qt-platform-theme", qtPlatformTheme, "--qt-style", qtStyle, "--qt-sync-mode", qtSyncMode, "--compositor", CompositorService.compositor || "", "--apply-matugen-colors", applyMatugenColors ? "true" : "false", "--sync-kde", syncKde ? "true" : "false", "--sync-xsettingsd", syncXsettingsd ? "true" : "false", "--sync-terminal-fonts", syncTerminalFonts ? "true" : "false", "--sync-folder-color", syncFolderColor ? "true" : "false", "--folder-base-theme", folderBaseTheme, "--keep-folder-overlay", keepFolderOverlay, "--sync-cursor-color", syncCursorColor ? "true" : "false", "--dim-niri-border", niriBorderMode !== "off" ? "true" : "false", "--niri-border-mode", niriBorderMode, "--niri-border-opacity", String(niriBorderOpacity), "--niri-border-role", niriBorderRole, "--niri-border-gradient-to", niriBorderGradientTo, "--sync-flatpak", syncFlatpak ? "true" : "false", "--sync-kvantum", syncKvantum ? "true" : "false", "--uniform-list-bg", uniformListBg ? "true" : "false", "--app-surface-depth", appSurfaceDepth, "--app-surface-tint", appSurfaceTint, "--defer-qt-colors", deferQtColors ? "true" : "false", "--defer-kde-colors", deferKdeColors ? "true" : "false", "--kvantum-colors", kvantumColors, "--backup-enabled", backupEnabled ? "true" : "false", "--backup-retention", String(backupRetention)];
        if (dms22Icons)
            args.push("--portal-icons");
        if (dryRun)
            args.push("--dry-run");

        return args;
    }

    // Dux regenerates its Matugen templates (dank-colors.css, DankMatugen.colors)
    // for the dynamic theme and for stock themes — but not for custom/downloaded
    // ones: pick a registry theme and the bar goes red while GTK keeps painting
    // the previous palette, because the export never ran. Ask Dux to export
    // through its own machinery, exactly the call its stock-theme path makes.
    // No matugen loop: for custom themes Theme.* reads theme.json, not the
    // generated files, so the regeneration cannot re-trigger this.
    function maybeExportDmsColors() {
        if (Theme.currentTheme !== "custom")
            return ;

        // Dux 2.0 exports custom and registry themes itself: its theme
        // generation already builds the palette from the theme's own colours
        // and writes dank-colors.css. Forcing a second matugen run here only
        // duplicates work and races the shell. Legacy shells still need it.
        if (dms20)
            return ;

        if (!Theme.currentThemeData || typeof Theme.setDesiredTheme !== "function" || typeof Theme.buildMatugenColorsFromTheme !== "function")
            return ;

        const td = Theme.currentThemeData;
        const stockColors = Theme.buildMatugenColorsFromTheme(td, td);
        Theme.setDesiredTheme("hex", hex6(Theme.primary), Theme.isLightMode, SettingsData.iconTheme || "System Default", td.matugen_type || "scheme-tonal-spot", stockColors);
    }

    function requestApply(showResult) {
        if (!showResult && configSignature === appliedSignature)
            return ;

        maybeExportDmsColors();
        manualRequest = showResult;
        if (applying) {
            pendingApply = true;
            return ;
        }
        applyDebounce.restart();
    }

    function runApply() {
        if (profileSwitching) {
            pendingApply = true;
            return;
        }
        if (applying) {
            pendingApply = true;
            return ;
        }
        applying = true;
        currentAction = "apply";
        runningSignature = configSignature;
        applyProcess.command = buildCommand(false);
        applyProcess.running = true;
    }

    // extra: for "backup", an optional name — a named snapshot is pinned and
    // retention never rotates it away. For "name", the new name for `snapshot`
    // (empty unpins, returning it to the rotation).
    function runSnapshotAction(action, snapshot, extra) {
        if (applying)
            return false;

        if (action === "restore") {
            if (pluginService && pluginService.savePluginData)
                pluginService.savePluginData(pluginId, "autoSync", false);

            applyProcess.command = [snapshotHelperPath(), "restore", "--snapshot", snapshot || "latest"];
        } else if (action === "name") {
            applyProcess.command = [snapshotHelperPath(), "name", "--snapshot", snapshot, "--name", extra || ""];
        } else {
            applyProcess.command = [snapshotHelperPath(), "backup", "--retention", String(backupRetention), "--label", "manual"];
            if (extra)
                applyProcess.command = applyProcess.command.concat(["--name", extra]);
        }
        currentAction = action;
        manualRequest = true;
        applying = true;
        applyProcess.running = true;
        return true;
    }

    // Direct child rather than a Loader: the lazy version never opened the
    // modal (the layer surface needs parentWidget before its first frame). The
    // "graphical object was not placed in the graphics scene" warning Dux 2.0
    // logs here is emitted for every daemon plugin, not for this dialog.
    function openConfiguration() {
        configDialog.openCentered();
    }

    pluginId: "dmsThemeSync"
    onCursorThemeChanged: {
        if (ready)
            scheduleXresourcesPrune();
    }
    onCursorSizeChanged: {
        if (ready)
            scheduleXresourcesPrune();
    }
    onProfileSwitchingChanged: {
        if (!profileSwitching && !applying && pendingApply) {
            pendingApply = false;
            if (autoSync || manualRequest)
                applyDebounce.restart();
        }
    }
    onConfigSignatureChanged: {
        if (autoSync && ready)
            requestApply(false);

    }
    onAutoSyncChanged: {
        if (autoSync && ready)
            requestApply(false);
        else if (!autoSync && !manualRequest) {
            applyDebounce.stop();
            pendingApply = false;
        }
    }
    Component.onCompleted: {
        startupTimer.start();

    }

    Timer {
        id: startupTimer

        interval: 4500
        repeat: false
        onTriggered: {
            root.ready = true;
            if (root.autoSync)
                root.requestApply(false);
        }
    }

    Timer {
        id: applyDebounce

        interval: 250
        repeat: false
        onTriggered: root.runApply()
    }

    // KDE and Qt applications keep process-local appearance state. After a
    // successful apply (or restore), broadcast KDE's global and icon-group
    // notifications and nudge qt5ct/qt6ct's ThemeChange watchers. A short
    // delay lets SettingsData finish its writes.
    Timer {
        id: applicationThemeReloadTimer

        interval: 250
        repeat: false
        onTriggered: Quickshell.execDetached(root.dms22Icons
            ? [root.themeReloadHelperPath(), "--portal-icons"]
            : [root.themeReloadHelperPath()])
    }

    Timer {
        id: matugenExportRetryTimer

        interval: 1500
        repeat: false
        onTriggered: {
            if (root.autoSync && !root.applying)
                root.runApply();
        }
    }

    // Dux 2.1 emits Theme.matugenCompleted(mode, result) as soon as its async
    // matugen worker finishes writing dank-colors.css and DankMatugen*.colors.
    // If an apply pass noticed stale export files and scheduled a retry, fire
    // it immediately instead of waiting for the fallback timer.
    Connections {
        target: Theme
        ignoreUnknownSignals: true

        function onMatugenCompleted(mode, result) {
            if (result !== "success" || !root.autoSync || !root.ready)
                return;
            if (matugenExportRetryTimer.running) {
                matugenExportRetryTimer.stop();
                if (!root.applying)
                    root.runApply();
                else
                    root.pendingApply = true;
            }
        }
    }

    Process {
        id: applyProcess

        running: false
        onExited: function(exitCode) {
            root.lastExitCode = exitCode;
            const output = ((stdoutCollector.text || "") + (stderrCollector.text || "")).trim();
            const qtStyleRestartRequired = output.indexOf("QT_RESTART_REQUIRED:style:") !== -1;
            const staleExport = output.indexOf("Dux's exported GTK palette") !== -1 || output.indexOf("Dux's exported Niri palette") !== -1 || output.indexOf("KDE apps are painting a stale palette") !== -1;
            root.lastOutput = output || (exitCode === 0 ? "Theme synchronized" : "Theme synchronization failed");
            root.applying = false;
            if (exitCode === 0 && root.currentAction === "apply") {
                root.appliedSignature = root.runningSignature;
                // A late result from the previous profile must not change
                // the new profile's icon or cursor choices.
                if (!root.profileSwitching && root.runningSignature === root.configSignature) {
                    root.reconcileIconTheme(output);
                    root.reconcileCursorTheme(output);
                }
                applicationThemeReloadTimer.restart();
                if (staleExport && root.matugenExportRetrySignature !== root.runningSignature) {
                    root.matugenExportRetrySignature = root.runningSignature;
                    matugenExportRetryTimer.restart();
                }
            } else if (exitCode === 0 && root.currentAction === "restore") {
                applicationThemeReloadTimer.restart();
            }

            if (root.manualRequest) {
                if (exitCode === 0) {
                    if (root.currentAction === "backup")
                        ToastService.showInfo("Dux Theme Sync", "Backup created");
                    else if (root.currentAction === "restore")
                        ToastService.showInfo("Dux Theme Sync", "Backup restored; automatic sync disabled");
                    else if (qtStyleRestartRequired)
                        ToastService.showInfo("Dux Theme Sync", "Themes synchronized; restart open Qt applications to finish the widget-style change");
                    else
                        ToastService.showInfo("Dux Theme Sync", "Application themes synchronized");
                } else {
                    ToastService.showError("Dux Theme Sync", root.lastOutput);
                }
                root.manualRequest = false;
            }
            root.currentAction = "idle";
            if (root.pendingApply) {
                root.pendingApply = false;
                applyDebounce.restart();
            }
        }

        stdout: StdioCollector {
            id: stdoutCollector
        }

        stderr: StdioCollector {
            id: stderrCollector
        }

    }

    ThemeSyncDialog {
        id: configDialog

        parentWidget: root
    }

    // Dux re-creates every daemon plugin each time another one finishes
    // loading during the startup scan, and Quickshell 0.3.0 keeps the IPC
    // registration of the destroyed generations — the next call to a stale
    // entry segfaults the whole shell (Dux #1956). Registering only after the
    // scan has settled keeps the short-lived generations out of the registry.
    property bool ipcSettled: false

    Timer {
        interval: 8000
        running: true
        onTriggered: root.ipcSettled = true
    }

    IpcHandler {
        enabled: root.ipcSettled

        function apply() : string {
            root.requestApply(true);
            return root.applying ? "queued" : "scheduled";
        }

        function status() : string {
            return JSON.stringify({
                "applying": root.applying,
                "autoSync": root.autoSync,
                "backupEnabled": root.backupEnabled,
                "backupRetention": root.backupRetention,
                "xresourcesBackupCleanup": root.xresourcesBackupCleanup,
                "xresourcesBackupCleanupExitCode": root.xresourcesBackupCleanupExitCode,
                "currentAction": root.currentAction,
                "lastExitCode": root.lastExitCode,
                "mode": root.colorMode,
                "font": root.regularFont,
                "monoFont": root.monoFont,
                "documentFont": root.documentFont,
                "regularFontSize": root.regularSize,
                "monoFontSize": root.monoSize,
                "documentFontSize": root.documentSize,
                "effectiveRegularFontSize": root.effectiveRegularSize,
                "effectiveMonoFontSize": root.effectiveMonoSize,
                "effectiveDocumentFontSize": root.effectiveDocumentSize,
                "iconTheme": root.iconTheme,
                "logicalIconTheme": root.logicalIconTheme,
                "appliedIconTheme": root.appliedIconTheme,
                "iconFolderStateApplied": root.iconFolderStateApplied,
                "iconThemePerMode": root.iconThemePerMode,
                "iconThemeDark": root.iconThemeDark,
                "iconThemeLight": root.iconThemeLight,
                "discoveredIconThemes": root.discoveredIconThemes,
                "folderBaseTheme": root.folderBaseTheme,
                "folderBaseThemeDark": root.folderBaseThemeDark,
                "folderBaseThemeLight": root.folderBaseThemeLight,
                "folderColorCapability": root.folderColorCapability,
                "folderColorReason": root.folderColorReason,
                "cursorTheme": root.cursorTheme,
                "cursorSize": root.cursorSize,
                "dimNiriBorder": root.niriBorderMode !== "off",
                "niriBorderMode": root.niriBorderMode,
                "niriBorderOpacity": root.niriBorderOpacity,
                "niriBorderRole": root.niriBorderRole,
                "niriBorderGradientTo": root.niriBorderGradientTo,
                "dms22Icons": root.dms22Icons,
                "activeProfile": root.activeProfile,
                "profileSwitching": root.profileSwitching,
                "matugenSurfaceTint": root.surfaceTint || null,
                "darkSurfaceStyle": root.darkSurfaceStyle || null,
                "iconGenerationPending": root.iconGenerationPending,
                "iconFolderRecolor": root.nativeFolderRecolor,
                "syncFolderColor": root.syncFolderColor,
                "widgetIconColor": SettingsData.widgetIconColor ?? null,
                "widgetActiveColor": SettingsData.widgetActiveColor ?? null,
                "switchStateIcons": SettingsData.switchStateIcons ?? null,
                "controlCenterIconScale": SettingsData.controlCenterIconScale ?? null,
                "controlCenterEditLayout": SettingsData.controlCenterEditLayout ?? null,
                "iconAppStyle": SettingsData.iconAppStyle ?? null,
                "iconShape": SettingsData.iconShape ?? null,
                "iconFinish": SettingsData.iconFinish ?? null,
                "iconFinishStrength": SettingsData.iconFinishStrength ?? null,
                "iconTileColor": SettingsData.iconTileColor ?? null,
                "iconFileStyle": SettingsData.iconFileStyle ?? null,
                "iconColorSource": typeof SettingsData.iconColorSource !== "undefined" ? SettingsData.iconColorSource : null,
                "iconTileStyle": typeof SettingsData.iconTileStyle !== "undefined" ? SettingsData.iconTileStyle : null,
                "folderColorDeferred": root.folderColorDeferred,
                "cursorColorDeferred": root.cursorColorDeferred,
                "applyFontScale": root.applyFontScale,
                "fontScaleEffective": root.fontScaleEffective,
                "materialSpec": root.materialSpec,
                "matugenScheme": SettingsData.matugenScheme,
                "matugenContrast": SettingsData.matugenContrast,
                "matugenSourceMode": typeof SettingsData.matugenSourceMode !== "undefined" ? SettingsData.matugenSourceMode : null,
                "matugenSeedColor": typeof SettingsData.matugenSeedColor !== "undefined" ? SettingsData.matugenSeedColor : null,
                "matugenSmartMode": typeof SettingsData.matugenSmartMode !== "undefined" ? SettingsData.matugenSmartMode : null,
                "radiusMode": typeof SettingsData.radiusMode !== "undefined" ? SettingsData.radiusMode : null,
                "radiusStrength": typeof SettingsData.radiusStrength !== "undefined" ? SettingsData.radiusStrength : null,
                "fixedRadius": typeof SettingsData.fixedRadius !== "undefined" ? SettingsData.fixedRadius : null,
                "terminalOpacity": typeof SettingsData.terminalOpacity !== "undefined" ? SettingsData.terminalOpacity : null,
                "terminalPalette": typeof SettingsData.terminalPalette !== "undefined" ? SettingsData.terminalPalette : null,
                "dmsTemplatesEnabled": typeof SettingsData.runDmsMatugenTemplates !== "undefined" ? SettingsData.runDmsMatugenTemplates : null,
                "dmsQtTemplates": root.dmsQtTemplates,
                "qtengineActive": root.qtengineActive,
                "qtColorOwner": root.qtColorOwner,
                "kdeColorOwner": root.kdeColorOwner,
                "dms20": root.dms20,
                "dms21": root.dms21,
                "interfaceStyle": typeof SettingsData.interfaceStyle !== "undefined" ? SettingsData.interfaceStyle : null,
                "density": typeof SettingsData.density !== "undefined" ? SettingsData.density : null,
                "sectionDividerOpacity": typeof SettingsData.sectionDividerOpacity !== "undefined" ? SettingsData.sectionDividerOpacity : null,
                "tooltipSurfaceColor": typeof SettingsData.tooltipSurfaceColor !== "undefined" ? SettingsData.tooltipSurfaceColor : null,
                "fontWeight": typeof SettingsData.fontWeight !== "undefined" ? SettingsData.fontWeight : null,
                "qtFontWeight": root.qtFontWeight,
                "fontScale": typeof SettingsData.fontScale !== "undefined" ? SettingsData.fontScale : null,
                "gtkExportEnabled": typeof SettingsData.matugenTemplateGtk !== "undefined" ? SettingsData.matugenTemplateGtk : null,
                "kColorSchemeExportEnabled": typeof SettingsData.matugenTemplateKcolorscheme !== "undefined" ? SettingsData.matugenTemplateKcolorscheme : null,
                "niriExportEnabled": typeof SettingsData.matugenTemplateNiri !== "undefined" ? SettingsData.matugenTemplateNiri : null,
                "gtkTheme": root.colorMode === "light" ? root.gtkThemeLight : root.gtkThemeDark,
                "qtPlatformTheme": root.qtPlatformTheme,
                "qtSyncMode": root.qtSyncMode,
                "applyMatugenColors": root.applyMatugenColors,
                "uniformListBg": root.uniformListBg,
                "appSurfaceDepth": root.appSurfaceDepth,
                "appSurfaceTint": root.appSurfaceTint,
                "appSurfacesActive": root.appSurfacesActive,
                "lastOutput": root.lastOutput
            }, null, 2);
        }

        function backup() : string {
            return root.runSnapshotAction("backup", "", "") ? "scheduled" : "busy";
        }

        // A named backup is pinned: retention neither counts nor deletes it.
        function backupNamed(name: string) : string {
            return root.runSnapshotAction("backup", "", name) ? "scheduled" : "busy";
        }

        // Pin (or rename) an existing snapshot; an empty name unpins it.
        function nameSnapshot(snapshot: string, name: string) : string {
            return root.runSnapshotAction("name", snapshot, name) ? "scheduled" : "busy";
        }

        function restoreLatest() : string {
            return root.runSnapshotAction("restore", "latest") ? "scheduled; automatic sync disabled" : "busy";
        }

        function restore(snapshot: string) : string {
            return root.runSnapshotAction("restore", snapshot) ? "scheduled; automatic sync disabled" : "busy";
        }

        function configure() : string {
            Qt.callLater(root.openConfiguration);
            return "scheduled";
        }

        target: "dmsThemeSync"
    }

}
