# Fuzzel Matugen colors

`fuzzel-colors.ini` gives the [fuzzel](https://codeberg.org/dnkl/fuzzel)
launcher the Dux palette: surface background, primary prompt, matches and
border, and a primary-container selection.

## Setup

1. Copy (or link) `fuzzel-colors.ini` to `~/.config/matugen/templates/fuzzel-colors.ini`.
2. Add to `~/.config/matugen/config.toml`:

   ```toml
   [templates.fuzzel]
   input_path = '~/.config/matugen/templates/fuzzel-colors.ini'
   output_path = '~/.config/fuzzel/colors.ini'
   ```

3. Include the generated file from `~/.config/fuzzel/fuzzel.ini`:

   ```ini
   include=~/.config/fuzzel/colors.ini
   ```

fuzzel reads its configuration on every launch, so the next invocation already
uses the new colors.
