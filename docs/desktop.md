# Dux controls and version compatibility

[Back to Dux Theme Sync](../README.md)

## Dux Desktop 2.2 and 2.2.1

The [2.2 release](https://github.com/duxlabs-dev/dux-shell/releases/tag/v2.2.0) introduced the
[Dux Icons generator](https://github.com/duxlabs-dev/dux-icons/tree/v2.2.0), and **Dux 2.2.1+** embeds Dux Icons directly inside `dms` so no separate `dux-icons` command is required (install `dux-icons` on `PATH` or `~/.local/bin` only on Dux 2.2.0 or for standalone `--from-dms` builds on 2.0/2.1).
Open **Icons & cursor → Refresh packs** and choose **Use Dux Icons**.
For separate packs, enable **Separate light and dark themes** and select the
mode to edit. Both modes share Dux Icons style settings. The shell generates the files. The preview reads application,
folder and file icons from the active generation. A pack selected only for
the inactive mode may need a mode switch before the artwork is available.

- **Appearance** opens Dux's profile picker, profile manager, wallpaper
  presets and folders. Use **Lock screen preview** to see the wallpaper
  while adjusting its blur and dimming. **Blur & borders** and **Panel
  shadows** jump directly to Dux's own shell surface pages — internal shell
  chrome (bar widget colors, Control Center layout, panel shadows, corner
  radii, and shell surface roles) stays owned by Dux Settings rather than
  duplicated inside Theme Sync.
  A Dux profile can include plugin settings such as automatic sync; switching
  profiles refreshes all plugin controls and toggles live. File backups remain
  separate under **Sync & backups**.
- **Pure black** affects Dux panels in dark mode. **Surface tint** (`matugenSurfaceTint`) is available
  for the dynamic Bold palette and reaches native Dux apps (`dux-files`, `dux-mail`, `dux-calendar`). Select **Dux default** in **GTK & Qt → App
  background tint** to follow that palette across GTK, Qt and KDE without applying a second OKLab tint override.
- **System & targets** exposes Dux's switches for Zen and Material Fox browser
  profiles and Chromium-family browser policy, plus **Manage Dux app templates**
  to configure Dux's 25 built-in templates (Discord clients, editors, terminals,
  Fcitx5). The Chromium policy requires admin rights and locks the browser color
  picker. Opening the tab leaves these choices unchanged.

The Material palette selector is available when Dux exposes the specification
API. **Standard (2021)**, **Expressive (2025)** and **Bold (Dux 2025)** select the generation
specification. This is independent of the **Matugen scheme**: a scheme named
Expressive is not the same setting as the 2025 specification. The contrast range
is −100 to 100 for Standard and 0 to 100 for Expressive and Bold, matching Dux.

These controls affect generated palettes. Stock and downloaded themes can
supply their own colors. A fixed GTK/Kvantum pair also keeps its authored
palette; selecting Expressive does not recolor every application unconditionally.

## Dux 2.0, 2.1, and 2.2 compatibility

Theme Sync 0.22.0 was tested with **Dux Shell 2.2.0** and validated against **2.2.1**. All plugin QML surfaces use Dux 2.0+ `D*`, `DFloatingWindow`,
`DWindowHeader`, and `FloatingWindowControls` components (`requires_dms: >=2.0.0`), while newer Dux 2.1/2.2 controls are probed
dynamically and rendered only when exposed by the running shell.

| Dux capability | Theme Sync coverage and boundary |
| --- | --- |
| Theme category, registry themes, Material spec, Matugen scheme & contrast | *Color theme* switches cleanly between Dynamic, Generic themes, and installed Registry themes/flavors. *Material palette* offers Standard (2021), Expressive (2025), and Bold (Dux 2025). *Matugen palette* renders live swatch tiles (`MatugenPreviewService.schemeOptions`) alongside contrast controls, while **App backgrounds** (*Dark surface depth* + *App background tint*) let you adjust dark-mode surface lightness (`Balanced` / `Charcoal` / `Deep`) and tint source (`Neutral` / `Subtle` / `Expressive` / `Secondary` / `Tertiary`) across GTK 3/4, Flatpak, Qt 5/6, KDE, and Kvantum without modifying Dux Shell. |
| Wallpaper, source color, seed and smart mode | Dux owns extraction. Theme Sync provides interactive color swatch pickers (`PopoutService.colorPickerModal`) for *Source color* (custom wallpaper seed) and *Derived color*, plus automatic mode control (Manual / Schedule / Location / Wallpaper smart mode). |
| Terminal ANSI palette (`dank16`) | Mirrors `SettingsData.terminalPalette` (*Tonal* = `"default"`, *Soft* = `"low"`, *Medium* = `"medium"`, *Vibrant* = `"high"`), plus `terminalOpacity` and `terminalsAlwaysDark`. |
| Dux 2.1/2.2 shapes and internal shell surfaces | Owned directly by Dux Settings (*Blur & borders* / *Panel shadows*). Theme Sync links to Dux's native pages instead of duplicating shell-only controls that do not propagate to GTK, Qt, KDE or Flatpak. |
| Portal light/dark & accent synchronization | Respects `SettingsData.syncModeWithPortal` (leaving `color-scheme` and `gtk-application-prefer-dark-theme` untouched when disabled) and writes `'default'` in light mode to match Dux 2.2's `matugen` worker. Snapshots also capture and restore `org.gnome.desktop.interface accent-color`. |
| Dux 2.1 GTK 4.22+ live refresh and GTK theme preservation | Dux 2.1 removed `HighContrastInverse` and pulses `org.gnome.desktop.a11y.interface reduced-motion` when `matugen` finishes so GTK 4.22+ apps reload `dank-colors.css` without restarting; `reload-application-theme.sh` pulses the same key on manual applies and restores. Dux 2.1 also leaves `org.gnome.desktop.interface gtk-theme` untouched when set to a custom theme (such as `Breeze-Dark`, `Matcha`, or `WhiteSur`). |
| Dux Icons | Seven tile shapes, Color, Tinted, Themed, Monochrome, and Glass when supported. The generator probe controls the available finishes and strength slider. Dux also owns tile color, color source, tile style, and file and folder artwork. |
| Dux 2.1 `Theme.matugenCompleted` signal | Connects to `Theme.onMatugenCompleted(mode, result)` so if an apply pass raced Dux's asynchronous `matugen` worker, the follow-up synchronization runs immediately when the worker exits. |
| Separate light/dark icon themes | Choose the mode to edit without switching the desktop. Preview the generated artwork in the active mode. |
| Per-template export switches | Warns about disabled GTK/KColorScheme exports when Matugen colors are enabled, and about a disabled Niri export when focused-border styling is enabled, with direct buttons to enable each missing template on demand. Does not mutate Dux settings automatically. |
| Qt and KDE colour ownership | Dux 2.0/2.1's qt5ct/qt6ct templates only write `colors/matugen.conf`; they never point `qtXct.conf` at a palette, so Theme Sync keeps setting it (using content-hashed `.dms-live/<scheme>-<sha8>.colors` copies so `qt6ct-kde` reloads without restarting). When Dux's `qtengine` is active or configured (`~/.config/qtengine/config.json`), Theme Sync merges `theme.font`, `theme.fontFixed`, `theme.style`, `theme.iconTheme`, and any plugin-derived scheme (`DankUniform` / `DankThemeSync`), deferring `theme.colorScheme` to Dux otherwise. When KDE sync is enabled, the plugin also updates KDE color sections. |
| Fonts and typography | Unified **Typography** tab with live preview and effective-point-size readout. Mirrors Dux's `fontFamily`, `monoFontFamily`, `displayFontFamily`, `fontWeight` (100–900, mapped to Qt's 0–99 legacy scale for `qt5ct`/`qt6ct`/`kdeglobals` and OpenType/`-1` for `qtengine`), and `fontScale` (75–150%), alongside global point-size sliders (`regularFontSize`, `monoFontSize`, `documentFontSize`) propagated across GTK 2/3/4, GSettings, Qt 5/6 (`qt5ct`, `qt6ct`, `qtengine`), KDE (`kdeglobals`, with `smallestReadableFont` at `max(7, size - 2)`), XSettings, Fontconfig, and opt-in terminals. With `applyFontScale` enabled, app point sizes multiply by Dux's `fontScale` (rounded to whole points). |
| Qt engine and other new app templates | With qtengine active, Dux supplies the default palette. Enabling uniform list backgrounds or custom application surfaces can require a plugin-derived scheme. Check `qtColorOwner` and `kdeColorOwner` in the status output. Avoid assigning the same Qt settings to competing managers. |

`status` includes the active Material specification, scheme, contrast, source
mode, seed, smart mode, corner settings, terminal options, app surface
customization (`appSurfaceDepth`, `appSurfaceTint`, `appSurfacesActive`),
configurable Niri border settings (`niriBorderMode`, `niriBorderOpacity`,
`niriBorderRole`, `niriBorderGradientTo`), `activeProfile`, `profileSwitching`, `matugenSurfaceTint`,
`darkSurfaceStyle`, `dms22Icons`, `iconGenerationPending`, `iconFinish`,
`iconFinishStrength`, `iconFolderRecolor`,
`cursorColorDeferred` (`false`), and Dux GTK/KColorScheme/Niri template flags.

For warnings about stale GTK, KDE or Niri exports, check `lastOutput` and the template switches. See [diagnostics](diagnostics.md) for the difference between a selected icon pack and the generated name an application receives.

## What happens during an apply

When automatic synchronization is on, the daemon watches the palette, fonts, mode, icons, cursor and plugin settings. After a profile switch it waits for the new settings. It takes a snapshot if enabled and passes the effective settings to the helper. The helper updates selected targets, reads back supported values and reports problems in `lastOutput`. The service then sends application reload notifications.

Dux generates the palettes. A late Matugen export can trigger a follow-up apply. A stale export can remain on disk when its template is disabled. Check **Run DMS templates** and the individual GTK, KColorScheme or Niri switches. The qt5ct and qt6ct exports serve a different purpose from KColorScheme.

The helper checks GSettings, font aliases, named themes, Qt style plugins and KDE color sections where available. A successful lookup of a file cannot tell whether an application accepted a platform plugin or repainted its existing windows. The [diagnostic guide](diagnostics.md) covers those checks.
