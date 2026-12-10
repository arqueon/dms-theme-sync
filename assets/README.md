# Companion assets

Matugen templates and helpers that bring the Dux palette to applications
outside GTK, Qt and KDE. `dms-theme-sync` does not install them: each folder
explains how to register its template in `~/.config/matugen/config.toml`, and
Dux then regenerates the output on every wallpaper or light/dark change.

| Folder | Application | Live update |
| --- | --- | --- |
| [`fuzzel/`](fuzzel/) | fuzzel launcher | next launch |
| [`herdr/`](herdr/) | herdr TUI and herdr desktop app | `herdr server reload-config` hook (TUI) |
| [`plannotator/`](plannotator/) | Plannotator review pages | Bun preload polls the CSS every 2.5 s |
| [`quarto/`](quarto/) | Quarto HTML and Reveal.js | on the next render |
| [`strata/`](strata/) | Strata file manager | Strata watches its themes folder |
| [`trilium/`](trilium/) | Trilium Notes `0.106+` | ETAPI upload + frontend reload script |
| [`kvantum/`](kvantum/) | Kvantum Qt style (used by the plugin itself) | applied by `apply-theme.sh` |
| [`orca/`](orca/) | Orca (separate repository) | Orca reloads the theme |
| [`zotero/`](zotero/) | Zotero 10 (separate add-on) | add-on reload endpoint |

All templates read Matugen's `colors.*` tokens; herdr also uses Dux's `dank16`
terminal palette, which Dux passes to Matugen when **Run user templates** is on.
