# Herdr Matugen themes

Two templates for [herdr](https://herdr.dev):

| File | Target | Output |
| --- | --- | --- |
| `herdr-theme.toml` | herdr TUI (`0.9.5+`) | theme block of `~/.config/herdr/config.toml` |
| `herdr-app-theme.json` | herdr desktop app (`herdr-app`) | `~/.config/herdr-app/themes/matugen.json` |

## herdr TUI

`herdr-theme.toml` is a `[theme]` + `[theme.custom]` block: M3 surfaces for
panels, sidebar and selection, and `dank16` ANSI accents (red, green, yellow,
mauve, peach) so diffs and TUI tools keep distinct hues.

Matugen writes whole files, so keep your herdr configuration in a template
(for example `~/.config/matugen/templates/herdr-config.toml`) that contains
this block plus your other settings, then add:

```toml
[templates.herdr]
input_path = '~/.config/matugen/templates/herdr-config.toml'
output_path = '~/.config/herdr/config.toml'
post_hook = 'herdr server reload-config >/dev/null 2>&1 || true'
```

The `post_hook` reloads running herdr sessions in place.

## herdr desktop app

Copy `herdr-app-theme.json` to `~/.config/matugen/templates/` and add:

```toml
[templates.herdr_app]
input_path = '~/.config/matugen/templates/herdr-app-theme.json'
output_path = '~/.config/herdr-app/themes/matugen.json'
```

Choose **matugen** once in the app's theme picker. The file maps the M3
surface ladder to `canvas` … `popover`, agent states to primary, error,
tertiary and secondary, and fills the 16-color terminal palette.
