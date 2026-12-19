# Optional integrations

[Back to Dux Theme Sync](../README.md)

## Choose an integration

Dux handles built-in templates such as Zed. The [desktop-assets catalogue](https://github.com/arqueon/desktop-assets/tree/d410a9aed68eaacfd68c841735f9f6ef637d342c/matugen) includes the Dux 2.2 sources, a Zed settings fragment and application-specific guides. Register a user template only if you need a separate output. The plugin does not install these applications or upload Trilium notes.

## Flatpak

Sandboxed applications do not see host theme files by default. **Synchronize Flatpak applications** grants read-only access to GTK, KDE/Qt and font configuration directories (`xdg-config/gtk-3.0:ro`, managed GTK 4 CSS files, `xdg-config/kdeglobals:ro`, `xdg-data/color-schemes:ro`, `xdg-config/fontconfig:ro`, `xdg-config/Kvantum:ro` when Kvantum is active, plus theme and icon roots) and
creates user-level overrides for `ICON_THEME` and `XCURSOR_THEME`. Light/dark
mode and portal `accent-color` continue to come from the desktop portal. The plugin deliberately unsets
`GTK_THEME` (and strips any residual empty `GTK_THEME=` assignment): GTK treats it as a debugging override, and using a GTK 3 theme
there can break the spacing and controls of GTK 4/libadwaita applications.
GTK 4 receives only the active host CSS files (`dank-colors.css`, `gtk.css`, `dms-theme-sync-gtk.css`, and `dms-theme-sync-surfaces.css` while custom surfaces are enabled), automatically revoking stale mounts such as retired `colors.css` or disabled surface files, and never exposing `gtk-4.0/settings.ini`.

Turning **Synchronize Flatpak applications** off also cleans any ephemeral generated `ICON_THEME=*-dms-<hash>` override so Flatpak apps do not point at a pruned directory after subsequent wallpaper changes, while unrelated user overrides are left intact.

The settings page also has a read-only per-application diagnostic. It lists
Flatpak applications that still carry their own non-empty `GTK_THEME` override,
but never removes or rewrites those rules automatically. Review any finding in
Flatseal or with `flatpak override --user --show APP_ID`.

## Dux Icons

Dux generates application, folder and file artwork using its own Material
palette. Theme Sync forwards the result and leaves the installed packs and
the desktop's original icon preference backup alone. Inactive modes do not
show the active mode's preview. For the native pack manager, choose
**Manage icon packs** or **Manage cursor packs**.

Dux publishes the applied name as `<pack>-dms-<hash>`. Theme Sync preserves
application icon settings while a Dux Icons generation is missing and reads
the new name when it arrives. The Dux portal owns the GSettings icon key.
A temporary switch to the base theme would cause Dux to discard both
light and dark selections.

## Cursor accent

The cursor-color option works independently of the icon pack. Build the
[material-bibata-cursor](https://github.com/SakibShahariar/material-bibata-cursor)
packs once (28 `Bibata-Material-*` variants, each recolored around one
Material accent, installed in a user or system icon directory); on every apply the plugin maps the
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

## Focused-border contrast (Niri)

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

## Terminal fonts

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

For terminal colors, Dux's native templates use its `dank16` ANSI palette. The four intensity levels are Tonal, Soft, Medium and Vibrant. Choose Tonal if you need to distinguish red and green in diffs and terminal applications.

## Companion Matugen integrations

Dux has two paths for application templates. Enable **Run DMS templates** and the application's switch for a built-in theme such as Zed. For additional outputs, enable **Run user templates** and register each template in `~/.config/matugen/config.toml`. Avoid writing the same file from both paths.

The [application guides](../assets/README.md) describe setup and reload behavior for individual tools. [Desktop-assets](https://github.com/arqueon/desktop-assets/tree/d410a9aed68eaacfd68c841735f9f6ef637d342c/matugen) packages those integrations alongside the native Dux templates. The catalogue installs under `/usr/share/desktop-assets/matugen/` and leaves the user's settings unchanged.

- **Zed** reads the generated `dank-zed-theme.json`. Select the DankShell Light and Dark variants in system mode.
- **Herdr** needs a complete source configuration with the theme block merged into it. Herdr App reads a separate JSON theme. See [Herdr](../assets/herdr/README.md).
- **Trilium** stores a theme in notes. Its optional helper uses ETAPI and can install a frontend startup script. Select the generated theme separately in each client. See [Trilium](../assets/trilium/README.md).
- **Browsers** can use Dux's own integration, a supported GTK appearance setting or an extension such as Pywalfox. Check for a managed browser policy first. A browser's UI theme and the icons it embeds can behave independently.
- **Orca and Zotero** use [an Orca plugin](../assets/orca/README.md) and [a Zotero add-on](../assets/zotero/README.md). Theme Sync can notify an installed Zotero integration. It never installs those extensions.

## Compositor and session environment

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
