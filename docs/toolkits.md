# Toolkit integration and live updates

[Back to Dux Theme Sync](../README.md)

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

### Breeze as a native Qt and GTK pair

Breeze does not need a Kvantum imitation. Its GTK half is `breeze-gtk`, while
Qt loads the native `Breeze` QStyle from `breeze` (Qt 6) and `breeze5` (Qt 5).
Outside a KDE Plasma session (`kde-gtk-config`), `breeze-gtk` would otherwise
ignore libadwaita's `@window_bg_color` / `@accent_bg_color` variables (or stay
frozen on an old `~/.config/gtk-{3,4}.0/colors.css` left by Plasma). When
**Apply Dux Matugen colors** is enabled, Theme Sync generates
`~/.config/gtk-{3,4}.0/dms-theme-sync-gtk.css` mapping both GTK 3 `@theme_*`
and `breeze-gtk` `*_breeze` color variables to the live palette (and retires
frozen `kde-gtk-config` `colors.css` imports), keeping GTK `Breeze` /
`Breeze-Dark` in live chromatic parity with Qt `Breeze`.
Automatic and paired modes select this route only when both style plugins are
installed. A partial install is reported and the resolver continues to the next
safe route instead of leaving one Qt generation to fall back silently to
Fusion. `--probe-qt` exposes `native-pair`, `native-missing`, and
`qt6ct-loadable` (verifying via `qtplugininfo` that `libqt6ct.so` matches the
running `libQt6Core.so.6` minor ABI) for the settings page and diagnostics.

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

## Hot reload for running applications

After a successful apply or restore, the plugin runs
`scripts/reload-application-theme.sh`. The helper and the apply pipeline combine
the notification and cache-invalidation steps required for running applications
to update in place:

| Stack | Live notification and cache handling | Practical coverage |
| --- | --- | --- |
| **KDE Frameworks** | Unpins `[UiSettings] ColorScheme=Dank*` in `~/.config/*rc` and `kdeglobals`, syncs `[KDE] widgetStyle`, copies the active `.colors` (`[Colors:*]`, `[ColorEffects:*]` and `[WM]`) into `kdeglobals` while clearing stale `ColorSchemeHash`, and emits `KGlobalSettings.notifyChange` (`PaletteChanged=0`, `FontChanged=1`, `CursorChanged=5`) plus all six `KIconLoader.iconChanged` groups | Open `dolphin`, `krusader`, `okular`, and other KDE windows follow `System Default` (`kdeglobals`) and repaint without restarting on every Matugen change. |
| **Qt 5/6 through qt5ct/qt6ct-kde** | Write the generated icon name and a content-hashed palette path. Notify KDE icon groups around the qt6ct reload. | The application controls when to discard cached images. |
| **GTK 4.22+** | Briefly toggle reduced motion to refresh colors. | The Dux 2.2 portal owns the icon-theme setting. |
| **GTK on Wayland** | Real desktop-setting changes arrive through the settings portal | Theme name, font, icon-theme name, cursor, and light/dark preference update when their value actually changes. |
| **GTK on X11/XWayland** | `xsettingsd` reloads the synchronized XSettings values | The same settings can update in running applications that consume XSettings. |
| **Zotero 10 (`zotero-dux-theme`)** | When `dux-theme@arqueon.org*` is installed in a local Zotero profile, `reload-application-theme.sh` sends `POST http://127.0.0.1:23119/dux-theme/reload`; the add-on also polls `IOUtils.stat()` every `1200 ms` on `dms-colors.json`, `plugin_settings.json`, and `dms-typography.json` | Open Zotero 10 windows and built-in PDF/EPUB/snapshot readers repaint Matugen colors, light/dark mode, list striping, and font metadata without restarting without restarting. |

### How Qt and KDE refresh a running application

Even when `QT_QPA_PLATFORMTHEME=qt6ct` and `qt6ct-kde` are active and `kdeglobals`
is updated, open Qt/KDE applications normally fail to change colors without restarting when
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

GTK 3 and older GTK 4 releases can load the CSS in their respective configuration directories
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

## How Dolphin chooses alternating row colors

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

After the correction, the plugin sends KDE and Qt notifications for the palette, fonts, cursors and icons. Some views repaint immediately. After a style or platform change, reopen the affected application to make sure the process loads the right integration.

See [diagnostics](diagnostics.md) for tests of the effective icon theme.
