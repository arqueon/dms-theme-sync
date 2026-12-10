# Quarto Matugen themes

Three SCSS themes for [Quarto](https://quarto.org) HTML documents and Reveal.js
slides:

| File | Output | Use |
| --- | --- | --- |
| `quarto-matugen.scss` | `~/.config/quarto/themes/matugen.scss` | follows the active Dux mode |
| `quarto-matugen-light.scss` | `~/.config/quarto/themes/matugen-light.scss` | light variant |
| `quarto-matugen-dark.scss` | `~/.config/quarto/themes/matugen-dark.scss` | dark variant |

They set Bootstrap colors, links, selection, table of contents, callouts, code
blocks and Reveal.js heading and bullet colors from the palette.

## Setup

1. Copy the three files to `~/.config/matugen/templates/`.
2. Add to `~/.config/matugen/config.toml`:

   ```toml
   [templates.quarto]
   input_path = '~/.config/matugen/templates/quarto-matugen.scss'
   output_path = '~/.config/quarto/themes/matugen.scss'

   [templates.quarto_dark]
   input_path = '~/.config/matugen/templates/quarto-matugen-dark.scss'
   output_path = '~/.config/quarto/themes/matugen-dark.scss'

   [templates.quarto_light]
   input_path = '~/.config/matugen/templates/quarto-matugen-light.scss'
   output_path = '~/.config/quarto/themes/matugen-light.scss'
   ```

3. Reference them from a document:

   ```yaml
   format:
     html:
       theme:
         light: ~/.config/quarto/themes/matugen-light.scss
         dark: ~/.config/quarto/themes/matugen-dark.scss
     revealjs:
       theme: ~/.config/quarto/themes/matugen.scss
   ```

   To write `theme: matugen` by name instead, link the generated files into
   Quarto's bundled theme folders with a `post_hook` on `[templates.quarto]`:

   ```toml
   post_hook = 'for d in ~/.local/opt/quarto-*/share/formats/html/bootstrap/themes ~/.local/opt/quarto-*/share/formats/revealjs/themes; do [ -d "$d" ] && for t in matugen.scss matugen-dark.scss matugen-light.scss; do ln -sf "$HOME/.config/quarto/themes/$t" "$d/$t"; done; done 2>/dev/null || true'
   ```

   Adjust the glob to where Quarto is installed.

The colors are baked in at render time: re-render (or let `quarto preview`
rebuild) after a palette change.
