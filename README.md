# Dux Theme Sync

**One source of truth for a Linux desktop that otherwise has none.**

Linux does not have one theme system. GTK 2, GTK 3, GTK 4/libadwaita, Qt 5,
Qt 6, KDE Frameworks, Kvantum, Fontconfig, XSettings, desktop portals,
Flatpak, and the session environment all make independent decisions. A valid
setting in one layer may be ignored in the next, and most failures end in a
silent fallback rather than a useful error.

[Dux Theme Sync](https://github.com/arqueon/dms-theme-sync) makes
[Dux Shell](https://duxlabs.dev/docs) the
appearance authority and carries its decisions to as many of those layers as
possible. It then reads the system back, repairs unambiguous drift, and reports
what it could not safely fix.

It does not pretend to solve Linux theming. It makes the existing fragmentation
more predictable.

The plugin runs as a background **daemon**, provides an optional **bar widget**,
and includes a standalone **configuration dialog**.

<img width="809" height="930" alt="Dux Theme Sync configuration dialog" src="https://github.com/user-attachments/assets/14829950-5538-4334-8222-ec9ca35233c2" />

## Contents

- [Why this plugin exists](#why-this-plugin-exists)
- [Dolphin: the problem in miniature](#dolphin-the-problem-in-miniature)
- [What it synchronizes](#what-it-synchronizes)
- [How synchronization works](#how-synchronization-works)
- [Hot reload for running applications](#hot-reload-for-running-applications)
- [Install](#install)
- [Configure](#configure)
- [Dux 2.0, 2.1, and 2.2 compatibility](#dux-20-21-and-22-compatibility)
- [Qt synchronization](#qt-synchronization)
- [Optional integrations](#optional-integrations)
- [Backups and restore](#backups-and-restore)
- [Files and settings the plugin manages](#files-and-settings-the-plugin-manages)
- [Optional packages](#optional-packages)
- [Limits](#limits)

## Why this plugin exists

The difficulty is not choosing a pleasant theme. It is getting every
application to interpret that choice consistently:

- **Each toolkit has its own authority.** GTK may read `settings.ini` and
  GSettings, Qt may depend on a platform-theme plugin before it even looks at
  `qt5ct.conf`, and KDE applications may use a cached copy of a color scheme in
  `kdeglobals`.
- **Precedence is often invisible.** A theme name, cursor name, or widget style
  can be written correctly while the required asset or plugin is missing. The
  application quietly falls back.
- **Several tools may write the same setting.** Appearance utilities, wallpaper
  scripts, compositors, and desktop portals can overwrite one another without
  sharing state.
- **Applications do not all reload alike.** KDE and qtct expose supported
  change notifications, GTK receives desktop setting changes through its
  backend, and any toolkit or application may still retain private caches.
- **Sandboxes and session variables form separate boundaries.** Flatpak
  applications cannot see every host theme file, and compositor environment
  changes do not automatically reach already-running processes.

Dux Theme Sync follows four rules:

1. **Dux decides; the plugin propagates.** Canonical Dux settings are changed
   through Dux's own API, never behind its back.
2. **Write, then verify.** A successful file write is not treated as proof that
   the setting took effect.
3. **Repair only what is unambiguous.** Conflicts that require a user decision
   are reported with the relevant tool or file instead of being overwritten.
4. **Take a snapshot first.** Every normal apply can be rolled back.

Configuration files may be managed by GNU Stow, lnk, chezmoi, or another
dotfile manager. When a managed path is a symbolic link, the plugin writes
through to its writable target and preserves the link itself. A dangling or
unwritable link is reported and left untouched.

## Dolphin: the problem in miniature

Dolphin is one of the clearest examples of the Linux theming problem. Its
Details view can paint alternating rows even when the rest of the desktop looks
unified. Dolphin has no switch to disable the stripes, and the color can come
from different places depending on the active Qt route.

The common fixes are unreliable:

1. A `QAbstractItemView` stylesheet does not reach Dolphin's custom
   `KItemListView`.
2. Making `AlternateBase` equal to `Base` still leaves stripes under Kvantum
   themes with `transparent_dolphin_view=true`: normal rows show the window
   color while alternate rows are still painted.
3. Deriving a scheme whose name still begins with `DankMatugen` lets Dux treat
   it as its own and reapply the original striped scheme during a palette
   refresh.
4. A uniform `kdeglobals` is not enough either: KDE remembers a color scheme
   **per application** (picking one in Dolphin's Settings → Color Scheme writes
   `ColorScheme=DankMatugen` into `dolphinrc`), and a pinned app reads Dux's
   scheme file directly. Each view captures its palette when it is created, so
   new tabs, split panes, and new windows stripe again even while older views
   sit uniform.

The plugin's **Uniform list backgrounds** option handles every supported Qt
route:

- it derives a separate `DankUniform.colors` scheme for the KColorScheme route;
- it unpins `ColorScheme=Dank*` from per-application KDE configs (`~/.config/*rc`
  such as `dolphinrc` and `okularrc`) so `KColorSchemeManager` follows `System
  Default` (`kdeglobals`) and never freezes a running window on a cached scheme
  file;
- it equalizes the View alternate inside Dux's own `DankMatugen*.colors`
  exports, so apps that still read them directly stay uniform too (Dux
  regenerates these on every wallpaper or mode change; the plugin re-patches
  them at the same cadence, and turning the toggle off lets the next
  regeneration restore the stripes);
- it makes the alternate color fully transparent in the generated
  `DankMatugen` Kvantum output;
- when a same-author Kvantum pair is active, it creates a marked user-level
  shadow of that theme and changes only the alternate color.

Transparency is the important detail: it becomes a no-op whether Dolphin is
showing the base color or the window color underneath. Plugin-created shadows
carry a marker and are removed when no longer needed; an unmarked theme copy
made by the user is never edited.

After applying the correction, the plugin broadcasts the supported KDE and Qt
palette, font, cursor, and icon notifications. Windows that honor those
notifications can refresh in place; changing the Qt widget style or
platform-theme route, or an application keeping its own private palette cache,
still requires recreating the view or restarting the application. This focused
fix illustrates the plugin's larger purpose:
understand which layer owns the visible result, change only that layer, and
verify that another writer did not immediately undo it.

## What it synchronizes

| Area | What receives the Dux decision |
| --- | --- |
| **GTK** | GTK 2, GTK 3, GTK 4 settings, and the safe Matugen color import |
| **GNOME** | GSettings for theme, color scheme, icons, cursor, cursor size, and fonts |
| **Qt 5/6** | `qt5ct`/`qt6ct` style, icons, fonts, and the Dux KColorScheme palette |
| **Kvantum** | A matching GTK/Kvantum pair when installed, or an optional theme rendered from the Dux palette |
| **KDE** | `kdeglobals`, `kcminputrc`, and synchronized KColorScheme data |
| **Fontconfig** | `sans-serif`, `serif`, and `monospace` aliases |
| **X11/XWayland** | XSettings and XCursor defaults |
| **Flatpak** | Optional GTK configuration mounts plus icon and cursor overrides; appearance mode follows the portal |
| **Icons** | Dux Icons generations, native recoloring for compatible packs, and optional Papirus folder accents |
| **Cursor** | Optional Bibata-Material variant matched to the current Matugen accent |
| **Terminals** | Optional font includes for kitty, Alacritty, and Ghostty |
| **Niri borders** | Optional softening of the focused border and focus-ring: Dux's exported primary reused with ~70% alpha |
| **Session environment** | Live systemd user environment plus persistent compositor/session configuration |

The configuration dialog also mirrors Dux appearance controls—color theme,
light/dark mode, Matugen scheme and contrast, fonts, icons, cursor, and cursor
size—so the canonical settings and the plugin-specific choices are available
in one place. The terminal ANSI palette mirror offers Dux's full intensity
ladder (Tonal, Soft, Medium, Vibrant), and the optional **Scale app fonts
with Dux's font scale** toggle multiplies the three point sizes by Dux's UI
scale (rounded to whole points) before applying them everywhere.

## How synchronization works

```mermaid
flowchart LR
  A[Dux appearance settings] --> B[Theme Sync daemon]
  B --> C[Restorable snapshot]
  C --> D[Apply to supported layers]
  D --> E[GTK and GSettings]
  D --> F[Qt, Kvantum, and KDE]
  D --> G[Fonts, icons, Flatpak, and session]
  E --> H[Reconcile and report]
  F --> H
  G --> H
```

The daemon watches a signature containing the active colors, mode, fonts,
sizes, icons, cursor, and plugin options. A wallpaper change, a stock theme
change, or a downloaded/custom Dux theme therefore triggers a new apply
automatically. No wallpaper-manager hook is required.

Two details keep generated color data current:

- Dux does not always regenerate its GTK export for custom/downloaded themes,
  so the plugin asks Dux to refresh that export through Dux's own theme API.
- the plugin keeps the Matugen import in GTK 3 and GTK 4's user CSS, including
  the symlink case where `gtk.css` is already the generated palette itself.
  GTK loads that user provider once per process, so this benefits new launches;
  it is not presented as a hot-reload channel.

After applying, reconciliation checks the result. Among other things, it:

- reports dangling GTK theme symlinks without removing user-managed links;
- reasserts and reads back relevant GSettings values;
- verifies generic fonts with `fc-match`;
- checks that named themes and Qt style plugins actually exist;
- detects Qt combinations in which the selected style or palette will be
  ignored;
- refreshes and compares KDE's embedded KColorScheme sections;
- reports other appearance tools that may overwrite the result.

Anything safe and deterministic is repaired. Anything that implies ownership
of a user-maintained configuration is reported instead.

> [!IMPORTANT]
> Dux generates the dynamic colors. In Dux versions with template controls,
> enable **Run DMS templates** (Wallpaper & colors → App theming), then **GTK** for `dank-colors.css`,
> **KColorScheme** for `DankMatugen.colors`, and **Niri** if you use the
> optional border color. The **qt5ct** and **qt6ct** exports are separate
> template outputs; they do not replace KColorScheme. Theme Sync consumes
> these exports without launching a second Matugen process. Disabled templates
> can leave older files behind; a successful apply does not prove those files
> were regenerated.

## Hot reload for running applications

After every successful apply or restore, the plugin runs
`scripts/reload-application-theme.sh`. The helper and the apply pipeline combine
the notification and cache-invalidation steps required for running applications
to update in place:

| Stack | Live notification and cache handling | Practical coverage |
| --- | --- | --- |
| **KDE Frameworks** | Unpins `ColorScheme=Dank*` in `~/.config/*rc`, copies the active `.colors` sections into `kdeglobals`, and emits `KGlobalSettings.notifyChange` (`PaletteChanged=0`, `FontChanged=1`, `CursorChanged=5`) plus all six `KIconLoader.iconChanged` groups | Open `dolphin`, `krusader`, `okular`, and other KDE windows follow `System Default` (`kdeglobals`) and repaint in hot on every Matugen change. |
| **Qt 5/6 through qt5ct/qt6ct-kde** | Stages a content-hashed scheme file at `~/.local/share/color-schemes/.dms-live/<scheme>-<sha8>.colors`, maintains a hidden color-tagged icon alias symlink (`.Papirus-Dark-DankFolders-<color> -> Papirus-Dark-DankFolders`) for `qt5ct.conf`/`qt6ct.conf` `icon_theme=`, touches `qtXct.conf`, and pulses a transient file (`.dms-reload-$$`) in `~/.config/qt5ct` and `~/.config/qt6ct` | Changing the `.colors` filename busts `KSharedConfig::openConfig`'s per-thread path cache in `qt6ct-kde`, changing `QIcon::themeName()` via the hidden color-tagged alias clears `QIconLoader` and Krusader's static `IconEngine` `QCache`, and the directory pulse fires `QFileSystemWatcher::directoryChanged` even when `qtXct.conf` is a dotfile symlink. |
| **GTK 4.22+** | Briefly toggles the reduced-motion setting to refresh colors. Older Dux versions also get an icon-theme refresh for active Papirus overlays. | Dux 2.2 owns the icon-theme key. Some GTK applications may cache Papirus folder artwork until restarted. |
| **GTK on Wayland** | Real desktop-setting changes arrive through the settings portal | Theme name, font, icon-theme name, cursor, and light/dark preference update when their value actually changes. |
| **GTK on X11/XWayland** | `xsettingsd` reloads the synchronized XSettings values | The same settings can update in running applications that consume XSettings. |
| **Zotero 10 (`zotero-dux-theme`)** | When `dux-theme@arqueon.org*` is installed in a local Zotero profile, `reload-application-theme.sh` sends `POST http://127.0.0.1:23119/dux-theme/reload`; the add-on also polls `IOUtils.stat()` every `1200 ms` on `dms-colors.json`, `plugin_settings.json`, and `dms-typography.json` | Open Zotero 10 windows and built-in PDF/EPUB/snapshot readers repaint Matugen colors, light/dark mode, list striping, and font metadata in hot without restarting. |

### Why Qt/KDE hot reload required four coordinated fixes

Even when `QT_QPA_PLATFORMTHEME=qt6ct` and `qt6ct-kde` are active and `kdeglobals`
is updated, open Qt/KDE applications normally fail to change colors in hot when
Matugen rewrites `DankMatugen*.colors` under the same filename. Four mechanisms
in the plugin work together to solve this:

1. **Busting `KSharedConfig`'s per-thread path cache (`GlobalSharedConfigList`)**:
   Both `qt6ct-kde` (`Qt6CT::loadColorScheme`) and `KColorSchemeManager` load
   `.colors` files via `KSharedConfig::openConfig(path)`. `KConfig` caches
   parsed configurations per thread by canonical file path and never calls
   `reparseConfiguration()` when the file is overwritten in place. By staging
   `~/.local/share/color-schemes/.dms-live/<scheme>-<sha8>.colors` and updating
   `color_scheme_path=` in `qt5ct.conf`/`qt6ct.conf` (pruning older hashes for
   the same stem), every palette change presents a new path to `openConfig()`.
2. **Unpinning per-app `ColorScheme=Dank*` overrides**: If a KDE application has
   `ColorScheme=DankMatugen` saved in `~/.config/<app>rc` (for example
   `dolphinrc` or `okularrc`), `KColorSchemeManager` activates that named file
   directly instead of following `kdeglobals` (`System Default`), hitting the
   same `KSharedConfig` cache. `apply-theme.sh` removes `ColorScheme=Dank*`
   lines from `~/.config/*rc` when `syncKde` is enabled so apps track
   `kdeglobals` live.
3. **Triggering `QFileSystemWatcher::directoryChanged` across dotfile symlinks**:
   `qt5ct` and `qt6ct` watch `~/.config/qt5ct` and `~/.config/qt6ct` with
   `addPath(dir)` (`directoryChanged`), not `fileChanged` on `qtXct.conf`. When
   `qt6ct.conf` is a symlink into a dotfile repo (`lnk`, Stow, chezmoi),
   modifying or touching the target does not modify the directory entry in
   `~/.config/qt6ct`. `reload-application-theme.sh` creates and removes a
   transient `.dms-reload-$$` file inside each directory so `inotify` (`IN_CREATE`
   + `IN_DELETE`) always wakes the watcher.
4. **Synchronizing with Dux's asynchronous `matugen` worker**: Dux updates
   `Theme.*` in QML before its `matugen` subprocess finishes writing
   `dank-colors.css` and `DankMatugen*.colors`. `apply-theme.sh` reads the live
   primary accent directly from `--kvantum-colors` (`Theme.primary`), waits
   briefly (`wait_for_dms_matugen_export`) until the exported files match, and
   `ThemeSyncService.qml` listens to `Theme.matugenCompleted` (with a fallback
   retry timer) so a late export still triggers a follow-up pass.
5. **Busting Krusader's static `IconEngine` `QCache` and `QIconLoader` on folder accent changes**:
   Krusader wraps every icon in its own `QIconEngine` subclass (`IconEngine`)
   backed by a process-wide static `QCache` (`s_cache`) that ignores both
   `KIconLoader.iconChanged` and `QEvent::PaletteChange`, clearing `s_cache`
   only when `QIcon::themeName()` changes to a different string. When
   `syncFolderColor` is active, `apply-theme.sh` maintains a dot-prefixed
   symlink `~/.local/share/icons/.<overlay>-<color> -> <overlay>` (invisible to
   icon theme pickers and Dux's drift check) and writes `icon_theme=.<overlay>-<color>`
   into `qt5ct.conf`/`qt6ct.conf` while folding the overlay signature into the
   `.dms-live` `.colors` hash and re-emitting `KIconLoader.iconChanged` around
   `qt6ct`'s 3000 ms `QTimer` window. Both Dolphin and Krusader therefore
   hot-reload their accent-colored folder icons in place.

GTK 3 (and GTK 4 versions prior to 4.22) still load `$XDG_CONFIG_HOME/gtk-3.0/gtk.css`
once per process unless the GTK theme name changes.

A live Matcha → Fusion → Breeze test showed the boundary at the
widget-style level: Krusader repainted most shared controls, while one Dolphin window
adopted Fusion and then remained pixel-identical through Breeze and the Matcha
restore. The process had loaded both style plugins; the window simply did not
rebuild again. The helper therefore does not broadcast `StyleChanged` as a safe
hot reload. `apply-theme.sh` reports `QT_RESTART_REQUIRED:style` when it writes
a different Qt widget style, and a manual apply tells the user to restart open
Qt applications. Changing the Qt platform-theme plugin remains a process-startup
boundary too.

## Install

Requirements:

- Dux Shell **2.0.0 or newer** (`requires_dms: >=2.0.0`; tested with Dux 2.1.2 and 2.2.0)
- Bash and `dbus-send`

The plugin is available from the Dux plugin registry. Open
*Dux Settings → Plugins → Browse*, install **Dux Theme Sync**, and enable it.

For a manual installation:

```bash
git clone https://github.com/arqueon/dms-theme-sync.git \
  ~/.config/dms/plugins/dmsThemeSync   # pre-2.0: ~/.config/DankMaterialShell/plugins
dms restart
```

Then enable **Dux Theme Sync** in *Dux Settings → Plugins*. Optionally add its
widget from *Dux Settings → Bar → Add Widget*.

## Configure

Open the movable, resizable floating window in any of these ways:

- **Bar widget:** left-click toggles the floating window; right-click applies immediately.
- **Control Center:** add the optional Theme Sync tile to open the same dialog. Its subtitle shows whether synchronization is automatic or manual.
- **IPC or key binding:** `dms ipc call dmsThemeSync configure`.
- **Dux Settings:** *Plugins → Dux Theme Sync*.

Settings are organized into six tabs (**Appearance**, **Typography**, **Icons & cursor**, **GTK & Qt**, **System & targets**, and **Sync & backups**), pinned below the draggable window header in standalone mode and shown inline inside *Dux Settings → Plugins*. Controls mirrored from Dux update the canonical Dux settings. The plugin stores only its own choices, including the per-mode GTK theme, font sizes, Qt route, optional integrations, auto-apply behavior, and backup policy.

### Dux Desktop 2.2

The [2.2 release](https://duxlabs.dev/blog/v2-2-release) adds a separate
[Dux Icons generator](https://github.com/duxlabs-dev/dux-icons/tree/v2.2.0).
Install the optional `dux-icons` command on your PATH or in `~/.local/bin`.
Open **Icons & cursor → Refresh packs**, then select **Dux Icons** for one
or both modes. The shell generates the files. The preview reads application,
folder and file icons from the active generation. A pack selected only for
the inactive mode may need a mode switch before the artwork is available.

- **Appearance** opens Dux's profile picker, profile manager, wallpaper
  presets and folders. Use **Lock screen preview** to see the wallpaper
  while adjusting its blur and dimming. **Blur & borders** and **Panel
  shadows** open the matching controls for your compositor.
  A Dux profile can include plugin settings such as automatic sync.
  The daemon waits for the switch to settle before applying changes. File
  backups remain separate under **Sync & backups**.
- **Pure black** affects Dux panels in dark mode. **Surface tint** is available
  for the dynamic Bold palette. Select **Dux default** in **GTK & Qt → App
  background tint** to follow that palette without a second tint adjustment.
- **Appearance** also controls widget colors, switch indicators, scroll shadows,
  the settings window layout and sidebar, and Control Center icon scale and
  editor layout. **Typography** opens the native font previews.
- **System & targets** exposes Dux's switches for Equicord, BetterDiscord,
  Zen and Material Fox profiles, and Chromium-family browser policy. The
  Chromium policy requires admin rights and locks the browser color picker.
  Opening the tab leaves these choices unchanged.

The Material palette selector is available when Dux exposes the specification
API. **Standard (2021)**, **Expressive (2025)** and **Bold (Dux 2025)** select the generation
specification. This is independent of the **Matugen scheme**: a scheme named
Expressive is not the same setting as the 2025 specification. The contrast range
is −100 to 100 for Standard and 0 to 100 for Expressive and Bold, matching Dux.

These controls affect generated palettes. Stock and downloaded themes can
supply their own colors. A fixed GTK/Kvantum pair also keeps its authored
palette; selecting Expressive does not recolor every application unconditionally.
See [Dux 2.0, 2.1, and 2.2 compatibility](#dux-20-21-and-22-compatibility) for the boundaries.

The main IPC commands are:

```bash
dms ipc call dmsThemeSync apply
dms ipc call dmsThemeSync configure
dms ipc call dmsThemeSync status

dms ipc call dmsThemeSync backup
dms ipc call dmsThemeSync backupNamed "before-experiments"
dms ipc call dmsThemeSync nameSnapshot SNAPSHOT_ID "known good"
dms ipc call dmsThemeSync restoreLatest
dms ipc call dmsThemeSync restore SNAPSHOT_ID
```

`status` returns formatted JSON. Environment changes affect newly launched
applications; existing Qt/KDE applications may need a restart, and persistent
session changes may require logging out and back in.

## Dux 2.0, 2.1, and 2.2 compatibility

Theme Sync 0.20.0 was tested with **Dux Shell 2.1.2 and 2.2.0**. All plugin QML surfaces use Dux 2.0+ `D*`, `DFloatingWindow`,
`DWindowHeader`, and `FloatingWindowControls` components (`requires_dms: >=2.0.0`), while newer Dux 2.1/2.2 controls are probed
dynamically and rendered only when exposed by the running shell.

| Dux capability | Theme Sync coverage and boundary |
| --- | --- |
| Theme category, registry themes, Material spec, Matugen scheme & contrast | *Color theme* switches cleanly between Dynamic, Generic themes, and installed Registry themes/flavors. *Material palette* offers Standard (2021), Expressive (2025), and Bold (Dux 2025). *Matugen palette* renders live swatch tiles (`MatugenPreviewService.schemeOptions`) alongside contrast controls, while **App backgrounds** (*Dark surface depth* + *App background tint*) let you adjust dark-mode surface lightness (`Balanced` / `Charcoal` / `Deep`) and tint source (`Neutral` / `Subtle` / `Expressive` / `Secondary` / `Tertiary`) across GTK 3/4, Flatpak, Qt 5/6, KDE, and Kvantum without modifying Dux Shell. |
| Wallpaper, source color, seed and smart mode | Dux owns extraction. Theme Sync provides interactive color swatch pickers (`PopoutService.colorPickerModal`) for *Source color* (custom wallpaper seed) and *Derived color*, plus automatic mode control (Manual / Schedule / Location / Wallpaper smart mode). |
| Terminal ANSI palette (`dank16`) | Mirrors `SettingsData.terminalPalette` (*Tonal* = `"default"`, *Soft* = `"low"`, *Medium* = `"medium"`, *Vibrant* = `"high"`), plus `terminalOpacity` and `terminalsAlwaysDark`. |
| Dux 2.1/2.2 shapes, surfaces and rounded screen corners | Mirrors `interfaceStyle`, `density`, `sectionDividerOpacity`, `radiusMode`/`radiusStrength`/`fixedRadius`, plus probed `containerSaturation`, `buttonColorMode`, `controlCenterTileColorMode`, collapsible 5-role *Surface colors* (`host`, `card`, `chip`, `chipNested`, `tooltip`), and *Rounded screen corners* (`screenCornersEnabled`/`screenCornerRadius`/`screenCornersOverFullscreen`). These configure Dux shell surfaces only; GTK/Qt keep their own theme geometry. |
| Dux 2.1 GTK 4.22+ live refresh and GTK theme preservation | Dux 2.1 removed `HighContrastInverse` and pulses `org.gnome.desktop.a11y.interface reduced-motion` when `matugen` finishes so GTK 4.22+ apps reload `dank-colors.css` in hot; `reload-application-theme.sh` pulses the same key on manual applies and restores. Dux 2.1 also leaves `org.gnome.desktop.interface gtk-theme` untouched when set to a custom theme (such as `Breeze-Dark`, `Matcha`, or `WhiteSur`). |
| Dux Icons | Seven tile shapes, Color, Tinted, Themed, Monochrome, and Glass when supported. The generator probe controls the available finishes and strength slider. Dux also owns tile color, color source, tile style, and file and folder artwork. |
| Dux 2.1 icon-theme backup (`icon-theme.dms-backup`) | Dux 2.1 records the pre-Dux GSettings icon theme in `~/.config/gtk-3.0/icon-theme.dms-backup` and restores it when `"System Default"` is chosen. Theme Sync strips any `-DankFolders` suffix from that backup file so restoring `"System Default"` after disabling folder-color sync always lands on the real base theme. |
| Dux 2.1 `Theme.matugenCompleted` signal | Connects to `Theme.onMatugenCompleted(mode, result)` so if an apply pass raced Dux's asynchronous `matugen` worker, the follow-up synchronization runs immediately when the worker exits. |
| Separate light/dark icon themes | Mirrors both choices and keeps separate Papirus overlay bases. An overlay is generated when its mode is applied, and rebuilding is skipped when `X-DmsThemeSync-Signature` already matches. |
| Per-template export switches | Warns about disabled GTK/KColorScheme exports when Matugen colors are enabled, and about a disabled Niri export when focused-border styling is enabled, with direct buttons to enable each missing template on demand. Does not mutate Dux settings automatically. |
| Qt and KDE colour ownership | Dux 2.0/2.1's qt5ct/qt6ct templates only write `colors/matugen.conf`; they never point `qtXct.conf` at a palette, so Theme Sync keeps setting it (using content-hashed `.dms-live/<scheme>-<sha8>.colors` copies so `qt6ct-kde` reloads in hot). When Dux's `qtengine` is active or configured (`~/.config/qtengine/config.json`), Theme Sync merges `theme.font`, `theme.fontFixed`, `theme.style`, `theme.iconTheme`, and any plugin-derived scheme (`DankUniform` / `DankThemeSync`), deferring `theme.colorScheme` to Dux otherwise. KDE colours always stay with the plugin. |
| Fonts and typography | Unified **Typography** tab with live preview and effective-point-size readout. Mirrors Dux's `fontFamily`, `monoFontFamily`, `displayFontFamily`, `fontWeight` (100–900, mapped to Qt's 0–99 legacy scale for `qt5ct`/`qt6ct`/`kdeglobals` and OpenType/`-1` for `qtengine`), and `fontScale` (75–150%), alongside global point-size sliders (`regularFontSize`, `monoFontSize`, `documentFontSize`) propagated across GTK 2/3/4, GSettings, Qt 5/6 (`qt5ct`, `qt6ct`, `qtengine`), KDE (`kdeglobals`, with `smallestReadableFont` at `max(7, size - 2)`), XSettings, Fontconfig, and opt-in terminals. With `applyFontScale` enabled, app point sizes multiply by Dux's `fontScale` (rounded to whole points). |
| Qt engine and other new app templates | Dux owns its Qt engine export. Theme Sync has no dedicated Qt engine route and defers the Qt palette while the Qt engine is the active platform theme. Avoid assigning the same Qt settings to competing managers. |

`status` includes the active Material specification, scheme, contrast, source
mode, seed, smart mode, corner settings, terminal options, app surface
customization (`appSurfaceDepth`, `appSurfaceTint`, `appSurfacesActive`),
configurable Niri border settings (`niriBorderMode`, `niriBorderOpacity`,
`niriBorderRole`, `niriBorderGradientTo`), `activeProfile`, `profileSwitching`, `matugenSurfaceTint`,
`darkSurfaceStyle`, `dms22Icons`, `iconGenerationPending`, `iconFinish`,
`iconFinishStrength`, `folderColorDeferred`,
`cursorColorDeferred` (`false`), and Dux GTK/KColorScheme/Niri template flags.
Stale Dux exports (including `niri/dms/colors.kdl` when border customization is
active) are flagged in `staleExport`.

## Qt synchronization

Qt is where apparently valid settings most often become inert. A widget style
in `qt5ct.conf` matters only when a compatible Qt platform theme reads that
file; a KDE `.colors` palette matters only when the selected route can parse
it; a Kvantum style matters only when the Kvantum plugin and a usable Kvantum
theme are present.

The plugin reduces those interdependent choices to one **GTK ↔ Qt
synchronization route**:

| Route | Result |
| --- | --- |
| **Manual** *(default)* | Preserve the separate platform-theme and widget-style choices. Use this when the session already owns them. |
| **Automatic — visual fidelity with GTK** | Re-evaluate the best route on every apply: complete native Qt pair → same-author Kvantum pair → generated Dux Kvantum theme → Dux palette through `qt6ct-kde` → follow GTK. |
| **GTK–Qt twin theme** | Use the selected GTK theme's native Qt style (Breeze) or its installed Kvantum half, including Matcha, Qogir, Lavanda, WhiteSur, Orchis, Catppuccin, and adw-gtk3/KvLibadwaita. |
| **Kvantum from Dux** | Render and select a Kvantum theme from the live Dux palette. |
| **Dynamic wallpaper colors — Fusion** | Use `DankMatugen.colors` through `qt6ct-kde`; choose this when live wallpaper colors matter more than preserving a fixed Matcha/Qogir design. |
| **Follow GTK** | Use the `gtk3` platform theme so Qt colors follow the selected GTK theme. |

Every route except **Manual** chooses the platform theme and widget style as a
working pair. The settings page uses the same detection functions as the apply
helper, so it only offers routes and assets the current system can actually
load. Palette-only updates under an unchanged Fusion or Breeze style have the
best chance of reaching live windows. Changing the widget style writes the new
configuration immediately but requires restarting open Qt applications for a
complete, consistent result.

### Breeze as a native Qt pair

Breeze does not need a Kvantum imitation. Its GTK half is `breeze-gtk`, while
Qt loads the native `Breeze` QStyle from `breeze` (Qt 6) and `breeze5` (Qt 5).
Automatic and paired modes select this route only when both style plugins are
installed. A partial install is reported and the resolver continues to the next
safe route instead of leaving one Qt generation to fall back silently to
Fusion. `--probe-qt` exposes `native-pair` and `native-missing` for the settings
page and diagnostics.

### Why stock qt6ct is not enough

Dux exports `DankMatugen.colors` as a KDE KColorScheme with sections such as
`[Colors:Window]` and `[Colors:View]`. Stock `qt6ct` expects its own
`[ColorScheme]` array format and silently retains a default palette.
[`qt6ct-kde`](https://aur.archlinux.org/packages/qt6ct-kde) adds native
KColorScheme support and is therefore the recommended non-Kvantum route.
Package names vary outside Arch-based distributions.

### Kvantum and same-author pairs

Kvantum draws widgets from its own `.kvconfig` and SVG files; it does not use
the qtXct palette for those colors. Selecting the `kvantum` style without a
matching theme can therefore remove the Dux palette rather than improve it.

When enabled, the plugin either:

- selects an installed Kvantum counterpart from the same design as the GTK
  theme; or
- renders `DankMatugen.kvconfig` and `DankMatugen.svg` from the current Dux
  Material roles.

The templates are vendored under `assets/kvantum/`, so applying a theme does not
depend on the network. Missing roles or an unavailable Kvantum style are
reported rather than replaced with an invalid fallback.

## Optional integrations

### Flatpak

Sandboxed applications do not see every host theme file. **Synchronize
Flatpak** grants read-only access to the relevant GTK and theme directories and
creates user-level overrides for `ICON_THEME` and `XCURSOR_THEME`. Light/dark
mode continues to come from the desktop portal. The plugin deliberately unsets
`GTK_THEME`: GTK treats it as a debugging override, and using a GTK 3 theme
there can break the spacing and controls of GTK 4/libadwaita applications.
GTK 4 receives only the host CSS files (including the Matugen color import),
not `settings.ini`; libadwaita therefore keeps its own widget metrics and style
manager while still receiving the generated palette.

Upgrading also removes the legacy global `GTK_THEME` value written by older
plugin versions. If Flatpak synchronization is already off, the migration runs
only when the remaining override has the plugin's GTK/icon signature; unrelated
user overrides are left intact.

The settings page also has a read-only per-application diagnostic. It lists
Flatpak applications that still carry their own non-empty `GTK_THEME` override,
but never removes or rewrites those rules automatically. Review any finding in
Flatseal or with `flatpak override --user --show APP_ID`.

### Folder accent

The folder-color option creates a small user-level overlay that inherits from
Papirus and replaces only folder icons. It chooses the nearest hue to the
Matugen accent without copying the complete icon theme.

The settings page distinguishes three states: Papirus installed, Papirus
selected as Dux's canonical icon theme, and the generated overlay active. If
Papirus is installed while Dux still uses another theme, the option explains
why it is blocked and offers an explicit **Use Papirus-Dark** button. Icon-theme
selection is verified after writing to `SettingsData`; a rejected or reverted
choice is reported instead of silently snapping back. IPC `status` exposes the
discovered themes, folder base, capability, and blocking reason.

On Dux versions with separate light and dark icon themes, Theme Sync mirrors
that setting in its own panel and derives one overlay per mode (for example,
`Papirus-DankFolders` and `Papirus-Dark-DankFolders`). Each base is remembered
independently; disabling folder-color sync restores both Dux preferences, even
when one of the modes is not currently visible. Older Dux versions continue to
use the single effective icon-theme contract.

When the GTK theme is Catppuccin and
[`papirus-folders-catppuccin`](https://github.com/catppuccin/papirus-folders)
is installed, the plugin selects the matching flavor and accent instead of a
plain nearest-color approximation.

**Dux 2.2** checks each pack with `dms matugen icon-folders --probe`.
Native folder colors take precedence while enabled. Leave them off to keep
the optional Papirus overlay, including on systems where Dux cannot recolor
Papirus. The inactive mode keeps its overlay when the other mode changes.
Use **Manage icon packs** and **Manage cursor packs** to install or remove
packs through Dux.

Dux publishes the applied name as `<pack>-dms-<hash>`. Theme Sync preserves
application icon settings while a Dux Icons generation is missing and reads
the new name when it arrives. The Dux portal owns the GSettings icon key.
A temporary switch to the base theme would cause Dux to discard both
light and dark selections.

### Cursor accent

The cursor-color option applies the same idea to the pointer. Build the
[material-bibata-cursor](https://github.com/SakibShahariar/material-bibata-cursor)
packs once (28 `Bibata-Material-*` variants, each recolored around one
Material accent, installed to `~/.icons`); on every apply the plugin maps the
Matugen accent onto the nearest installed variant by CIE hue and hands the
choice to Dux's own cursor setting, which propagates it everywhere the cursor
theme is already synchronized (GTK, Qt, KDE, XResources, compositor, Flatpak).
A neutral accent selects a neutral variant (Grey, Slate, Cloud…) instead of
landing on an arbitrary hue. The plugin never builds cursors itself and only
chooses among variants that are actually installed; turning the option off
returns the cursor to the theme recorded before the first switch.

Even alongside Dux 2.2+'s cursor installer (`dms cursor-theme install|remove`),
`syncCursorColor` remains active when opted in so existing `Bibata-Material-*`
accents continue to follow wallpaper hue changes automatically.

**KDE color-scheme overlap (Dux 2.2+).** Dux's own matugen Qt template run can
now write `ColorScheme=DankMatugen` and the icon-theme name into `kdeglobals`.
Theme Sync writes the same scheme name plus fonts, menu/toolBar fonts, full
`[Colors:*]`/`[ColorEffects:*]` sections and its `DankUniform` scheme, so both
writers converge on the same palette: the plugin stays the reconciliation
authority (it writes strictly more), and a template run that interleaves with
an apply can only re-state values the plugin will restate on the next apply.
`reconcile` reports kdeglobals drift the same way either way.

### Focused-border contrast (Niri)

**Niri focused border** replaces only the focused `border` and `focus-ring`
active directives inside `~/.config/niri/dms-theme-sync.kdl` (preserving border
width, inactive/urgent colors, tabs, icons, and text):

- **Dux default (`off`):** removes the plugin's active border block on the next
  apply so Dux's pure primary takes effect.
- **Softened Dux primary (`soften`):** reuses Dux's exported `primary` from
  `dms/colors.kdl` (with `--kvantum-colors` / `dms-colors.json` fallback) at
  configurable alpha (`30%–100%`, default `70%` → `#RRGGBBAA`).
- **Palette role (`role`):** picks a live `secondary`, `tertiary`, `outline`,
  `primary_container`, or `surface_variant` color from `dms-colors.json` (plus
  fallbacks) at the selected opacity.
- **Dynamic palette gradient (`gradient`):** emits `active-gradient from="..."
  to="..." angle=45` blending `primary` into `secondary`, `tertiary`,
  `primary_container`, or `outline` at the selected opacity.

Legacy `dimNiriBorder` remains synchronized automatically when a non-`off` mode
is selected. Both `wait_for_dms_matugen_export()` and `staleExport` track
`niri/dms/colors.kdl`, and the settings panel provides direct buttons if Dux's
Niri template export is disabled.

The override lives in `dms-theme-sync.kdl`, after Dux's color include and before
user overrides on a fresh configuration. If your personal Niri `layout.kdl`
defines `active-gradient` or `inactive-gradient` under `focus-ring`/`border`,
remove or comment those static gradients because Niri gives `active-gradient`
precedence over `active-color`. The combined configuration is validated with
`niri validate`; invalid writes are rolled back. Other compositors are
unaffected.

To inspect a suspected failure, compare `~/.config/niri/dms/colors.kdl` and
`~/.cache/dms/dms-colors.json` with the active directives in
`~/.config/niri/dms-theme-sync.kdl`, then check the `niri-border:` line in
`dms ipc call dmsThemeSync status`.

### Terminal fonts

Terminal emulators use their own configuration syntax, so toolkit
synchronization alone cannot reliably set their font. **Synchronize terminal
fonts** generates:

```text
~/.config/dms-theme-sync/kitty.conf
~/.config/dms-theme-sync/alacritty.toml
~/.config/dms-theme-sync/ghostty.conf
```

Reference the appropriate file once from the terminal's own configuration:

```conf
# kitty
include ~/.config/dms-theme-sync/kitty.conf

# Ghostty
config-file = ~/.config/dms-theme-sync/ghostty.conf
```

```toml
# Alacritty
[general]
import = ["~/.config/dms-theme-sync/alacritty.toml"]
```

The plugin generates only these includes; it does not inject them into the
terminal's configuration.

For terminal colors, Dux's built-in templates (`kitty`, `foot`, `alacritty`,
`ghostty`, `wezterm`) use its `dank16` ANSI palette generator. The **Terminal
ANSI palette** dropdown under *Dux appearance* switches `SettingsData.terminalPalette`
between **Tonal** (`"default"`, which preserves distinct red, green, yellow,
blue, magenta, and cyan hues for git diffs and TUI tools) and **Vibrant**
(`"high"`, which shifts all ANSI accents toward the primary wallpaper color).

### Companion Matugen integrations (terminals, launchers, browsers, file managers, notes and documents)

Apps outside GTK/Qt/KDE can participate in the same live Matugen cycle through
Dux's `~/.config/matugen/config.toml` hooks or native toolkit bridges. Ready-made
templates for several of them live under [`assets/`](assets/README.md), each with
its own setup notes:

- **Herdr (`0.9.5+`)** (`assets/herdr/`): merge the `[theme]` + `[theme.custom]`
  block from `herdr-theme.toml` into a Matugen template of `~/.config/herdr/config.toml`
  with `post_hook = "herdr server reload-config >/dev/null 2>&1 || true"`; it maps
  M3 surfaces to panels and selection and uses `{{dank16.color*.default.hex}}` for
  accents so TUI apps keep distinct ANSI colors and reload live. The herdr desktop
  app gets `herdr-app-theme.json` (`~/.config/herdr-app/themes/matugen.json`).
- **Fuzzel** (`assets/fuzzel/`): `fuzzel-colors.ini` writes `~/.config/fuzzel/colors.ini`;
  include it from `fuzzel.ini` and the next launch uses the new palette.
- **Firefox (Pywalfox)**: enable Dux's **Pywal** template (`~/.cache/wal/colors.json`),
  install `python-pywalfox` (`pipx install pywalfox && pywalfox install`) plus
  the Pywalfox Firefox add-on, and add `post_hook = "pywalfox update >/dev/null 2>&1 || true"`
  to a Matugen hook so open Firefox windows update in hot.
- **Google Chrome / Chromium / Brave**: open `chrome://settings/appearance` and
  click **Use GTK** (`system_theme: 1`); Chromium's `GtkUi` platform observer
  tracks the GTK 3/4 theme and Matugen accent colors automatically in hot.
- **Strata** ([`lgse/strata`](https://github.com/lgse/strata) + [`arqueon/strata-extras`](https://github.com/arqueon/strata-extras), template bundled at `assets/strata/strata-theme.toml`): copy or link the template to `~/.config/matugen/templates/strata-theme.toml`, configure `output_path = '~/.config/strata/themes/matugen.toml'` in `~/.config/matugen/config.toml`, and select **Matugen** once in Strata; Strata watches its `themes/` directory directly and updates on every wallpaper or theme change without needing any action from `apply-theme.sh`.
- **Plannotator** (`assets/plannotator/`): `plannotator-theme.css` writes
  `~/.plannotator/matugen.css` for dark and light; a Bun preload
  (`matugen-preload.js`, started by `plannotator-wrapper.sh`) injects it into every
  review page and repaints open pages within seconds of a palette change.
- **Quarto** (`assets/quarto/`): `quarto-matugen.scss`, `-light` and `-dark` give
  HTML documents and Reveal.js slides the current palette at render time.
- **Trilium Notes (`0.106+`)** (`assets/trilium/`): `trilium-theme.css` maps M3
  tokens onto Trilium's Next theme and `trilium-matugen-sync` uploads it through
  ETAPI to a per-machine theme note (`#appTheme=dux-matugen-<host>`), with a
  frontend script that reloads the stylesheet live; select the theme once in
  **Options → Appearance**.
- **Orca** ([`arqueon/orca-dux-matugen`](https://github.com/arqueon/orca-dux-matugen),
  see `assets/orca/`): run its `scripts/setup.sh` once; app, syntax and terminal
  colors follow every palette change.
- **Zotero 10 (`zotero-dux-theme`)** ([`arqueon/zotero-dux-theme`](https://github.com/arqueon/zotero-dux-theme)): download `dux-theme@arqueon.org.xpi` from the [GitHub releases](https://github.com/arqueon/zotero-dux-theme/releases) and install it in Zotero (**Tools → Add-ons → Install Add-on From File…**); `reload-application-theme.sh` notifies `http://127.0.0.1:23119/dux-theme/reload` only when the add-on is present in a local Zotero profile, and the add-on also watches `dms-colors.json` directly.

### Compositor and session environment

Cursor variables and an optional Qt platform theme must reach the process
environment. The plugin updates the live systemd user environment and persists
the values according to the detected session:

| Session | Persistent state |
| --- | --- |
| **Niri** | Generated `dms-theme-sync.kdl` plus one top-level include in `config.kdl`; changes are validated and rolled back on failure |
| **Hyprland** | Generated hyprlang or Lua include, matching the existing main config |
| **labwc** | A delimited plugin block in labwc's environment file |
| **Other systemd/uwsm sessions** | `~/.config/environment.d/90-dms-theme-sync.conf` |

The generated include is placed before user override layers when possible, so a
deliberate user setting can still win. Existing applications and compositor
startup commands need a new session to inherit persistent changes.

## Backups and restore

Backups are enabled by default. Before each apply, the plugin snapshots:

- its managed configuration files recorded in the snapshot manifest;
- niri and Hyprland main configs and generated includes, the Kvantum selection and generated DankMatugen theme, and the generated KDE color schemes;
- the content behind writable dotmanager symlinks, while preserving the link;
- the user-wide Flatpak override changed by the sandbox integration;
- whether plugin-created files previously existed;
- relevant GSettings values;
- the cursor and Qt session environment.

A dynamically named Kvantum shadow made for a paired theme is outside the
snapshot. Restoring a snapshot may leave that shadow in place; inspect
`~/.config/Kvantum/` if a paired theme still looks different after restore.

The plugin creates the snapshot **before** applying changes. If backup creation
fails, synchronization stops without editing the theme. A successful apply logs
both the snapshot ID and the exact `dms ipc` restore command.

Snapshots live at:

```text
~/.local/state/dms/plugins/dmsThemeSync/backups/
```

Pre-2.0 DMS kept the same snapshots under `~/.local/state/DankMaterialShell`;
Dux migrates that directory and leaves a symlink, which the plugin still accepts.

Retention is configurable from **1 to 30** snapshots and defaults to **10**.
Named snapshots are pinned: they are neither counted nor deleted by normal
rotation. Restoring disables auto-apply first so the recovered state is not
immediately overwritten.

Dux also creates `~/.Xresources.backup<TIMESTAMP>` before changing cursor
resources. These are separate from Theme Sync snapshots. While the plugin is
loaded, it retains the same configured number of these copies (default 10),
checking shortly after startup and every minute. This maintenance also runs
when auto-apply or snapshot creation is disabled, because cursor changes made
in Dux can still create copies. A new copy can temporarily exceed the limit
until the next pass. Disabling the plugin stops this maintenance.

Only regular files directly in the home directory with the exact
`.Xresources.backup` prefix and a numeric Unix timestamp of at least ten digits
are rotated, newest timestamp first. The live `.Xresources`, symlinks, folders,
manual names and named Theme Sync snapshots are untouched. To retain a cursor
copy indefinitely, give it a nonnumeric suffix, such as `.backup-manual`.
`status` reports `xresourcesBackupCleanup` and its exit code separately from
application-theme synchronization. For a read-only preview, run
`scripts/prune-xresources-backups.sh --keep 10 --dry-run` from the plugin folder.

Use the dialog's backup selector, the IPC commands above, or the helper:

```bash
scripts/theme-snapshot.sh list
scripts/theme-snapshot.sh backup --retention 10 --label manual
scripts/theme-snapshot.sh backup --name "before-experiments"
scripts/theme-snapshot.sh name --snapshot SNAPSHOT_ID --name "known good"
scripts/theme-snapshot.sh restore --snapshot latest
```

Replace `SNAPSHOT_ID` with an ID returned by `list` or shown in the dialog.
For example:

```bash
dms ipc call dmsThemeSync restore 20260806-220050
```

Restoration recovers the captured files, symlink-target contents, Flatpak
override, GSettings, and session variables. It also disables automatic sync so
the recovered state remains in place. It does not uninstall theme packages or
restart already-running applications.

## Files and settings the plugin manages

The helper makes key-level, idempotent edits to existing GTK, Qt, KDE, and
session files; it does not replace those files wholesale. Depending on enabled
options, it may also create:

- `~/.config/fontconfig/conf.d/99-dms-theme-sync.conf`
- `~/.local/share/icons/<base>-DankFolders/`
- `~/.config/gtk-3.0/dms-theme-sync-surfaces.css` and
  `~/.config/gtk-4.0/dms-theme-sync-surfaces.css` (imported in `gtk.css` right
  after `dank-colors.css` when **App backgrounds** adjustments are active)
- `~/.local/share/color-schemes/DankUniform.colors` and
  `~/.local/share/color-schemes/DankThemeSync.colors` (derived schemes with
  optional uniform lists and `View < Window/Header < Button/Card` hierarchy)
- `~/.local/share/color-schemes/.dms-live/<scheme>-<sha8>.colors` (content-hashed
  live copy pointed to by `qt5ct.conf` and `qt6ct.conf` so `qt6ct-kde` reloads
  changed palettes without hitting `KSharedConfig`'s path cache)
- an equalized View alternate inside Dux's `DankMatugen*.colors` exports
  (while **Uniform list backgrounds** is on; Dux's next regeneration restores
  the original values once the option is off)
- removal of pinned `ColorScheme=Dank*` lines in per-app `~/.config/*rc` files
  when `syncKde` is enabled, and stripping of `-DankFolders` from Dux 2.1's
  `~/.config/gtk-3.0/icon-theme.dms-backup`
- `~/.config/Kvantum/DankMatugen/`
- a marked `~/.config/Kvantum/<paired-theme>/` shadow for uniform Dolphin lists
- `~/.config/environment.d/90-dms-theme-sync.conf`
- `~/.config/niri/dms-theme-sync.kdl`
- `~/.config/hypr/dms-theme-sync.conf` or `dms-theme-sync.lua`
- a delimited block in `~/.config/labwc/environment`
- `~/.config/dms-theme-sync/{kitty.conf,alacritty.toml,ghostty.conf}`

Generated overlays, derived schemes, and marked Kvantum shadows are removed
when their option is disabled or they become stale. Unmarked user-created
Kvantum themes are never modified.

For isolated inspection and tests, the apply helper supports:

```text
--dry-run       list intended writes
--no-runtime    write only to the target HOME/XDG paths; do not call runtime services
```

## Optional packages

The plugin degrades gracefully when a toolkit is absent. Install only the
components used by the desktop:

| Package or command | Purpose |
| --- | --- |
| `gsettings` / `dconf` | GNOME settings and portal hints |
| `qt5ct` and `qt6ct-kde` | Qt configuration and native Dux KColorScheme support |
| `qt6-tools` / `qtdiag` | Detect loadable Qt platform themes and styles |
| `breeze`, `breeze5`, and `breeze-gtk` | Complete native Breeze pair for Qt 6, Qt 5, and GTK |
| `kvantum` | SVG-drawn Qt widgets and same-author theme pairs |
| `xsettingsd` | Legacy X11/XWayland applications |
| `dux-icons` | Dux 2.2 app, folder and file icons generated from the active Material palette |
| `papirus-icon-theme` | Generated folder-color overlay |
| `papirus-folders-catppuccin` | Exact Catppuccin folder variants |
| [material-bibata-cursor](https://github.com/SakibShahariar/material-bibata-cursor) builds | Accent-matched cursor variants (`Bibata-Material-*`) |
| Selected GTK theme and engine | Structural GTK appearance; GTK 2 themes may need Murrine |
| Matching Kvantum theme packages | Matcha, Qogir, Lavanda, WhiteSur, Orchis, Catppuccin, or KvLibadwaita pairing |
| [`zotero-dux-theme`](https://github.com/arqueon/zotero-dux-theme/releases) (optional separate download) | Live Matugen palette, mode, reader page themes, and typography for Zotero 10 |
| [`strata`](https://github.com/lgse/strata) + [`strata-extras`](https://github.com/arqueon/strata-extras) (`assets/strata/strata-theme.toml`) | Matugen template (`~/.config/strata/themes/matugen.toml`) watched natively by Strata |
| [`fuzzel`](https://codeberg.org/dnkl/fuzzel) (`assets/fuzzel/`) | Matugen launcher colors |
| [`herdr`](https://herdr.dev) and `herdr-app` (`assets/herdr/`) | Matugen + `dank16` theme for the TUI and the desktop app |
| [Plannotator](https://github.com/backnotprop/plannotator) (`assets/plannotator/`) | Live Matugen palette in review pages through a Bun preload |
| [Quarto](https://quarto.org) (`assets/quarto/`) | Matugen SCSS themes for HTML and Reveal.js |
| [Trilium Notes](https://github.com/TriliumNext/Trilium) `0.106+` (`assets/trilium/`) | Live Matugen theme uploaded through ETAPI |
| [`orca-dux-matugen`](https://github.com/arqueon/orca-dux-matugen) (separate repository) | Live Matugen app, syntax and terminal theme for Orca |

## Limits

- GTK 4/libadwaita does not honor arbitrary `GTK_THEME` widget themes. Dux's
  generated GTK 4 CSS remains the color source; fonts, icons, cursor, and the
  light/dark preference can still be synchronized.
- Running **GTK 4.22+** applications reload `~/.config/gtk-4.0/gtk.css` in hot
  when `org.gnome.desktop.a11y.interface reduced-motion` is pulsed (performed by
  both Dux 2.1 and `reload-application-theme.sh`). **GTK 3** still loads
  `~/.config/gtk-3.0/gtk.css` once per process, so a same-name Matugen CSS
  update in GTK 3 requires restarting that GTK 3 application.
- Running **Qt 5/6 (`qt6ct-kde`) and KDE Frameworks** applications reload
  palettes, fonts, cursors, and icons in hot. Changing the Qt widget style
  (`Fusion` ↔ `Breeze` ↔ `kvantum`) or platform-theme route still requires
  restarting open Qt applications.
- Persistent environment changes may require logging out and back in.
- Flatpak synchronization is opt-in, and not every Electron or Java
  application follows the same host-theme conventions.
- A missing theme, style plugin, or toolkit cannot be synthesized. The plugin
  falls back where it can and reports the missing component.
- Another appearance manager can still overwrite shared settings. Reconciliation
  identifies known conflicts, but it does not seize ownership of unrelated
  user configuration.

Linux theming remains fragmented. The goal is narrower and practical: make one
decision travel farther, make silent failures visible, and make the result
recoverable.

## Availability

Source: <https://github.com/arqueon/dms-theme-sync>

Bundled companion assets live under [`assets/`](assets/README.md): Kvantum
templates (`assets/kvantum/`) used by the plugin, and Matugen templates for
fuzzel, herdr, Plannotator, Quarto, Strata and Trilium. `assets/orca/` and
`assets/zotero/` explain how to get the Orca theme and the Zotero add-on, which
live in their own repositories.

The plugin is listed in the
[Dux plugin registry](https://plugins.duxlabs.dev/) and can be installed from
*Dux Settings → Plugins*.

The plugin id stays `dmsThemeSync`, and so does the IPC target
(`dms ipc call dmsThemeSync …`). Dux 2.0 migrated the config and state
directories to `dms`, and keeping the id preserves existing plugin settings,
bar layouts and scripts across the rename.

## License

[GPL-3.0-or-later](LICENSE)
