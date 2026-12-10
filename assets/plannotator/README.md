# Plannotator Matugen theme

`plannotator-theme.css` overrides the [Plannotator](https://github.com/backnotprop/plannotator)
design tokens with the Dux palette, for both dark mode (default) and light mode
(`.light`): surfaces, cards, popovers, focus ring, success and warning blended
with the palette, code blocks, Mermaid diagrams and the built-in terminal.

| File | Role |
| --- | --- |
| `plannotator-theme.css` | Matugen template, output `~/.plannotator/matugen.css` |
| `matugen-preload.js` | Bun preload that injects the CSS into every page Plannotator serves and polls `/__matugen.css` every 2.5 s for live updates |
| `plannotator-wrapper.sh` | launcher that adds the preload to `BUN_OPTIONS` and runs the real binary |

Plannotator's own `theme add` command takes static VS Code, base16 or
Plannotator JSON themes; the preload is what lets the palette change while a
review is open.

## Setup

1. Copy (or link) `plannotator-theme.css` to `~/.config/matugen/templates/plannotator-theme.css`.
2. Add to `~/.config/matugen/config.toml`:

   ```toml
   [templates.plannotator]
   input_path = '~/.config/matugen/templates/plannotator-theme.css'
   output_path = '~/.plannotator/matugen.css'
   ```

3. Copy `matugen-preload.js` to `~/.config/plannotator/matugen-preload.js`.
4. Install `plannotator-wrapper.sh` as `plannotator` in a directory that comes
   before `~/.local/bin` in `PATH` (for example `~/.bin/plannotator`). It
   expects the real binary at `~/.local/bin/plannotator`; edit the last line
   if yours lives elsewhere.
5. Set Plannotator's mode to **system** so it follows the Dux light/dark
   switch.

Open review pages repaint within a few seconds of a palette change.
