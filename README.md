# Dux Theme Sync

Dux Theme Sync carries the appearance you choose in [Dux Desktop](https://duxlabs.dev/docs) into GTK, Qt, KDE and other Linux applications. It can also synchronize Flatpak settings, fonts, cursors and terminal preferences. It records what it changed, checks for common configuration conflicts and can restore a previous configuration.

**Use it when** your Dux panels already look right but Dolphin, GTK applications, a terminal or a sandboxed app still uses different colors, icons or fonts. If you only want a wallpaper, a palette, a profile or a new icon pack, start in Dux settings. Dux provides those controls itself.

[Set up](#set-up) · [Choose what to sync](#choose-what-to-sync) · [Dux Icons](#dux-icons) · [Check an application](#check-an-application) · [Restore](#restore-a-configuration) · [Reference](#reference)

## What the plugin adds to Dux 2.2

[Dux 2.2](https://github.com/duxlabs-dev/dux-shell/releases/tag/v2.2.0) manages profiles, generates the desktop palette and can build icon themes. Theme Sync connects those decisions to the settings that applications actually read.

| You choose | Dux Desktop handles | Theme Sync handles |
| --- | --- | --- |
| Colors and profiles | Wallpaper, extraction, Material specification, scheme, contrast, mode and profile switching | Waits for profile changes and exports to settle. Applies supported colors to GTK, Qt, KDE and Kvantum. |
| Icons | Installed packs, light and dark choices, Dux Icons shapes, finishes, files and folders | Propagates the active generated name. Keeps the previous app settings while the new pack is pending. |
| Typography | Shell fonts, weight and scale | Maps application sizes, document and monospace fonts, Fontconfig aliases and optional terminal includes. |
| Cursors | Pack installation, selection and size | Writes application and session settings. Can select an installed Bibata Material variant near the current accent. |
| Apps and integrations | Native Matugen templates, browser settings and desktop portals | Offers optional Flatpak overrides, toolkit settings, reload notifications, diagnostics and snapshots. |

Dux controls shown in the plugin change the same settings as the shell. The plugin stores its own choices separately. A Dux profile can change these choices. A Theme Sync snapshot covers the managed files and settings listed in its manifest.

## Set up

The plugin declares Dux Shell **2.0 or newer**, Bash and `dbus-send`. The current release was exercised on Dux 2.1.2, 2.2.0 and 2.2.1. Dux 2.2.1+ includes Dux Icons built in; on Dux 2.2.0 (or standalone `--from-dms` builds on 2.0/2.1), install [`dux-icons`](https://github.com/duxlabs-dev/dux-icons/tree/v2.2.0). Other dependencies depend on the applications you use.

> [!IMPORTANT]
> Automatic synchronization and backups are enabled by default. Enabling the plugin can immediately update application configuration, GSettings, font aliases and session files. Read the [managed files and recovery guide](docs/recovery.md) before enabling it on a desktop managed by another theme tool.

1. In **Dux Settings → Plugins → Browse**, install **Dux Theme Sync**. For the exact code on this development branch, use the manual installation below.
2. In Dux's app theming settings, enable **Run DMS templates** and the exports you need. GTK colors require **GTK**. The Qt and KDE palette uses **KColorScheme**. Enable **Niri** if you use the optional focused-border treatment.
3. Enable **Dux Theme Sync**. Open its settings from Plugins, the bar widget, the optional Control Center tile or the command below.
4. Choose the targets you use. Open **Sync & backups** to switch to manual synchronization or adjust retention.

```sh
dms ipc call dmsThemeSync configure
```

<details>
<summary>Manual installation of this branch</summary>

Use this on a fresh installation. If the plugin directory already exists, update it through its existing installation method to preserve local changes.

```sh
git clone --branch feat/dux-2.2-release https://github.com/arqueon/dms-theme-sync.git \
  "$HOME/.config/dms/plugins/dmsThemeSync"
dms ipc call plugin-scan rescan dmsThemeSync
```

The repository is named `dms-theme-sync`. Its directory, widget ID and IPC target use `dmsThemeSync`. Keeping that ID preserves existing settings and shortcuts. The running daemon watches appearance changes. The bar widget and Control Center tile are optional.

</details>

## Choose what to sync

| Tab | What to do here |
| --- | --- |
| **Appearance** | Switch Dux profiles, adjust the palette or wallpaper, and jump to Dux's shell surface pages. |
| **Typography** | Set application font sizes and check the effective sizes after scaling. |
| **Icons & cursor** | Choose a shared pack or edit each mode separately. Preview Dux Icons and snap cursor sizes to nominal pack sizes. |
| **GTK & Qt** | Choose GTK themes, a Qt integration (with `qt6ct-kde` ABI checks) and application backgrounds. |
| **System & targets** | Enable Flatpak (GTK, Qt/KDE & Fontconfig), KDE, XSettings, terminal and compositor options. |
| **Sync & backups** | Apply, inspect the last result, name a snapshot or restore a previous configuration. |

If two applications disagree, first identify the toolkit each one uses. A GTK style, a Qt widget style and a KDE color scheme are separate choices. A fixed theme pair may keep its own colors even when the Dux palette changes. The [toolkit guide](docs/toolkits.md) explains the routes and includes a Dolphin example.

## Dux Icons

Open **Icons & cursor → Refresh packs**. If another pack is selected, choose **Use Dux Icons**. With **Separate light and dark themes** enabled, choose Dux Icons in both selectors to use it throughout the day. Editing the inactive mode keeps the current desktop appearance. Switch modes to see that mode's actual artwork.

![Dux Icons selected in the Icons and cursor tab, showing the icon preview, shape, Glass style and tile finish](assets/screenshot.png)

The logical choice is `dux-icons`. Dux 2.2 builds a palette-specific theme such as `dux-icons-dms-1234abcd`. Applications use that generated name. A change of suffix after a palette change is expected. Keep the logical name in your Dux settings. The plugin leaves the portal's icon setting to Dux and preserves application settings while generation is pending.

On Dux 2.0 and 2.1, the plugin accepts a standalone `dux-icons` theme with an installed `index.theme`. Running `dux-icons --from-dms` builds one from the current palette. On those releases, changing the palette requires a new build to recolor the artwork. Native generation starts when the 2.2 shell is running.

Theme Sync no longer builds Papirus folder overlays. Select Dux Icons before removing an old pack. Package removal is a separate system administration step. Keep the fallback themes required by GTK, KDE and your distribution. An application may still supply its own toolbar artwork or a fixed launcher icon.

## Check an application

Run these commands in the graphical session. Synchronization runs asynchronously. Wait until `currentAction` returns to `idle` and check `lastExitCode`, `lastOutput` and `iconGenerationPending`.

```sh
dms ipc call dmsThemeSync apply
dms ipc call dmsThemeSync status
gsettings get org.gnome.desktop.interface icon-theme
```

Compare the applied theme with the application's lookup. The [diagnostic guide](docs/diagnostics.md) gives commands for each layer.

| Symptom | First check |
| --- | --- |
| The old icon color remains | Compare the logical and applied names. Check the new theme's `index.theme` and whether the open window cached the old icon. |
| Qt reports `hicolor` or uses Fusion unexpectedly | Check the Qt platform theme loaded by the application. A Qt upgrade can invalidate a previously working integration. |
| A Flatpak looks different | Enable Flatpak sync, review per-app overrides and check access to the generated theme inside the sandbox. Reopen the app after changing permissions. |
| An Electron app only changes some icons | Check a system file icon separately from the application's own artwork. The app controls which requests reach GTK. |
| Colors change in Dux alone | Check the template switches and the dates of generated files. An older export can still be present after a template is disabled. |

The plugin sends reload notifications to running applications. Applications decide when to repaint. A widget style, platform integration, environment change or cached image can require reopening the application. A successful apply verifies selected settings and files. It cannot verify every visible window.

## Restore a configuration

Before an experiment, give a snapshot a name. Named snapshots are pinned. The default retention is ten unnamed snapshots.

```sh
dms ipc call dmsThemeSync backupNamed "Before changing Qt"
```

Use **Sync & backups** to restore the snapshot you want. Restore disables automatic sync so you can inspect the result before enabling it again. Check which files the snapshot covers. Installed packages, application data, wallpapers and arbitrary changes made by other tools are outside its scope.

## Reference

- [Dux controls and version differences](docs/desktop.md)
- [GTK, Qt, KDE, Kvantum and reload behavior](docs/toolkits.md)
- [Check a running desktop, Flatpak and Electron](docs/diagnostics.md)
- [Optional integrations and application templates](docs/integrations.md)
- [All IPC commands, managed files, snapshots and recovery](docs/recovery.md)
- [Application theme catalogue in desktop-assets](https://github.com/arqueon/desktop-assets/tree/d410a9aed68eaacfd68c841735f9f6ef637d342c/matugen) with Zed, Trilium, Herdr, Orca and other Matugen templates. Those integrations have their own setup steps.
- [Release history](CHANGELOG.md) and [GPL-3.0-or-later license](LICENSE)
