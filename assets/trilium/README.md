# Trilium Matugen theme

A [Trilium Notes](https://github.com/TriliumNext/Trilium) theme (`0.106+`)
that takes its colors and fonts from Dux Shell and updates open windows live.

| File | Role |
| --- | --- |
| `trilium-theme.css` | Matugen template: M3 tokens mapped to the variables of Trilium's **Next** theme, for light and dark |
| `trilium-matugen-sync` | Matugen `post_hook`: adds Dux typography and uploads the theme through ETAPI |

Trilium keeps themes as notes, not files, so the hook writes the CSS into a
code note labelled `#appTheme=dux-matugen-<host>` and `#appThemeBase=next`
(one per machine, under a **Dux · Matugen themes** note). It also creates a
frontend startup script (`#run=frontendStartup`) that checks the theme note
every 3 s and reloads the stylesheet when it changes, so no restart is needed
after the first selection.

## Setup

1. Copy `trilium-theme.css` to `~/.config/matugen/templates/` and
   `trilium-matugen-sync` to `~/.local/bin/` (executable).
2. Add to `~/.config/matugen/config.toml`:

   ```toml
   [templates.trilium]
   input_path = '~/.config/matugen/templates/trilium-theme.css'
   output_path = '~/.cache/trilium-matugen/colors.css'
   post_hook = '~/.local/bin/trilium-matugen-sync hook >/dev/null 2>&1 || true'
   ```

3. Give the hook credentials, one of:
   - an ETAPI token (Trilium → **Options → ETAPI → Create new ETAPI token**)
     saved in `~/.config/trilium-matugen/token` with mode `600`, or exported
     as `TRILIUM_ETAPI_TOKEN`;
   - `TRILIUM_MATUGEN_PASSWORD_CMD`, a command that prints the Trilium
     password (for example `rbw get trilium`). The hook then opens a
     short-lived ETAPI session and logs out.
4. Optionally set `TRILIUM_MATUGEN_SERVERS` (comma separated, tried in order).
   The default is the desktop app on `http://127.0.0.1:37840`. Adding your
   sync server lets the hook update the theme while the desktop app is closed;
   the note then arrives by sync.
5. Run `trilium-matugen-sync push --force` once, then choose
   **Dux · matugen (&lt;host&gt;)** in **Options → Appearance → Theme** and restart
   Trilium. From then on every wallpaper or mode change in Dux reaches Trilium
   by itself.

`trilium-matugen-sync status` shows the note ids, the last upload and the last
log lines (`~/.cache/trilium-matugen/push.log`).

## Notes

- Light and dark follow the Dux mode through `prefers-color-scheme`, which
  Electron reads from the desktop portal.
- Variables are declared on `:root:root` because Trilium loads the Next base
  theme after the custom theme; with plain `:root` the base theme would win.
- Each machine gets its own theme note, so two computers with different
  wallpapers do not overwrite each other through sync.
