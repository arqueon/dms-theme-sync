# IPC, managed files and recovery

[Back to Dux Theme Sync](../README.md)

## IPC commands

Open a terminal in the running user session. The commands below are individual operations. Pick the one you want. Replace `SNAPSHOT_ID` with an ID from **Sync & backups**. Commands that schedule work can return `busy`. Wait for the current operation to finish and check `status`.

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

## Backups and restore

With backups enabled (the default), the snapshot includes the following items.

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

When backup is enabled, the plugin creates the snapshot **before** applying changes. If backup creation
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

Pre-2.2 Dux releases created `~/.Xresources.backup<TIMESTAMP>` before changing
cursor resources (Dux 2.2+ maintains a single `~/.Xresources.bak` natively).
These are separate from Theme Sync snapshots. On pre-2.2 shells, the plugin
retains the configured number of timestamped copies (default 10) after cursor
changes through a one-shot debounce, even when auto-apply or snapshot creation
is disabled. Disabling the plugin stops this maintenance.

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

The list covers supported targets. Which ones are written depends on the settings and installed software. The snapshot manifest is authoritative for each restore. When a managed path is a writable symbolic link, the helper updates its target and preserves the link. Check the log for dangling or unwritable targets.

Flatpak uses the user-level global override. GSettings, desktop portals and the live systemd user environment are separate from the configuration files below. A restore cannot install missing applications or recreate a deleted icon package.

The helper makes key-level, idempotent edits to existing GTK, Qt, KDE, and
session files; it does not replace those files wholesale. Depending on enabled
options, it may also create:

- `~/.config/fontconfig/conf.d/99-dms-theme-sync.conf`
- `~/.config/gtk-3.0/dms-theme-sync-gtk.css` and
  `~/.config/gtk-4.0/dms-theme-sync-gtk.css` (bridging Dux Matugen / OKLab
  surface roles into GTK 3 `@theme_*` and `breeze-gtk` `*_breeze` variables when
  Matugen colors are active, while retiring frozen `kde-gtk-config` `colors.css`
  exports)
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
- removal of pinned `[UiSettings] ColorScheme=Dank*` lines in per-app
  `~/.config/*rc` files and `kdeglobals` when `syncKde` is enabled
- `~/.config/Kvantum/DankMatugen/`
- a marked `~/.config/Kvantum/<paired-theme>/` shadow for uniform Dolphin lists
- `~/.config/environment.d/90-dms-theme-sync.conf`
- `~/.config/niri/dms-theme-sync.kdl`
- `~/.config/hypr/dms-theme-sync.conf` or `dms-theme-sync.lua`
- a delimited block in `~/.config/labwc/environment`
- `~/.config/dms-theme-sync/{kitty.conf,alacritty.toml,ghostty.conf}`

Derived schemes and marked Kvantum shadows are removed
when their option is disabled or they become stale. Unmarked user-created
Kvantum themes are never modified.

For isolated inspection and tests, the apply helper supports:

```text
--dry-run       list intended writes
--no-runtime    write only to the target HOME/XDG paths; do not call runtime services
```
