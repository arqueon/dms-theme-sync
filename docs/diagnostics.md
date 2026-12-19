# Check which icon theme an application uses

Run the checks in the affected user's graphical session. A configuration file can contain the desired name while a particular process loads a fallback. The commands below inspect the current desktop without changing its settings.

## Follow the selected name

```sh
dms ipc call dmsThemeSync status
gsettings get org.gnome.desktop.interface icon-theme
gdbus call --session --dest org.freedesktop.portal.Desktop \
  --object-path /org/freedesktop/portal/desktop \
  --method org.freedesktop.portal.Settings.Read org.gnome.desktop.interface icon-theme
```

- `logicalIconTheme` is the pack selected for the active mode. Check `iconThemeDark`, `iconThemeLight` and `iconThemePerMode` before diagnosing a difference between modes.
- On Dux 2.2, `appliedIconTheme` normally has a generation suffix for Dux Icons. During generation, `iconGenerationPending` can be true and `iconTheme` can report `System Default`. The helper preserves the last working settings while it waits.
- When `dms22Icons` is false, an older running shell may still be using a standalone build. Check the running version even if the package manager already lists 2.2.
- Once `profileSwitching` is false and `currentAction` is `idle`, check `lastExitCode` and `lastOutput` for missing exports or skipped work. A missing generated directory can also cause the helper to preserve the last working theme.

If the name keeps changing, wait for a stable palette before comparing files. Dux can remove obsolete generations after publishing new ones.

## GTK, KDE and Qt

Use whichever tools are installed on the host.

```sh
gtk-query-settings gtk-icon-theme-name
gtk4-query-settings gtk-icon-theme-name
kreadconfig6 --file kdeglobals --group Icons --key Theme
grep '^icon_theme=' ~/.config/qt5ct/qt5ct.conf ~/.config/qt6ct/qt6ct.conf
grep '^Net/IconThemeName ' ~/.config/xsettingsd/xsettingsd.conf
```

With PyQt6 installed, check the platform integration in a fresh process. Run this from a terminal with the same session environment as the affected application.

```sh
python3 - <<'PY'
from PyQt6.QtGui import QGuiApplication, QIcon
app = QGuiApplication([])
print("Platform", app.platformName())
print("Theme", QIcon.themeName())
print("Folder resolved", not QIcon.fromTheme("folder").pixmap(32).isNull())
PY
```

If Qt reports `hicolor` and the folder lookup fails, check `QT_QPA_PLATFORMTHEME`, the Qt plugin search path and the Qt version used to build the platform integration. For example, on Arch a `qt6ct-kde` binary built against Qt 6.11 was rejected after the runtime moved to 6.12. Rebuilding the same package against the active Qt version restored the icon lookup. To check this combination on Arch, use the appropriate plugin path on your system.

```sh
printf '%s\n' "$QT_QPA_PLATFORMTHEME"
qtdiag6
/usr/lib/qt6/bin/qtplugininfo /usr/lib/qt6/plugins/platformthemes/libqt6ct.so
```

Check for an updated package first. After changing the integration, reopen the affected Qt process. A running file manager may keep its daemon alive after its windows close. Dux Files builds that expose `dfiles ipc system.iconTheme.get` can report the correct name before a cached image changes. Compare a visible folder before and after the change as well.

## Flatpak

Select **System & targets → Synchronize Flatpak applications**. This is a user-wide opt-in. The plugin shares icon and theme directories read-only and sets icon and cursor overrides. It also removes a forced global `GTK_THEME` to protect GTK 4 styling. Review any existing custom overrides before enabling the option.

Use **Check per-app Flatpak overrides** to list app-level `GTK_THEME` conflicts. The diagnostic leaves them unchanged. To inspect an app's actual sandbox, substitute an installed ID from `flatpak list --app` for `APP_ID`. The runtime must include a shell.

```sh
flatpak override --user --show APP_ID
flatpak run --command=sh APP_ID -c '
  printf "Icon theme %s\n" "$ICON_THEME"
  dir="$XDG_DATA_HOME/icons/$ICON_THEME"
  test -n "$ICON_THEME" && test -r "$dir/index.theme" &&
    test -s "$dir/scalable/places/folder.svg" && echo "Dux folder available"
'
```

This checks Dux Icons' layout. Other packs can use different paths. Compare the name with the portal and the running app's own theme setting. Reopen the app after permission or environment changes. Disabling sync stops future writes. Review existing overrides or restore a snapshot to undo earlier changes. Keep unrelated permissions intact.

## Electron

Electron applications can combine system icons, bundled graphics and their own UI. A successful portal lookup or a nonempty `ICON_THEME` variable alone cannot prove what they display. Try the same file type in the application and in a GTK file chooser.

In a Linux Electron 44 check, `app.getFileIcon` opened the Dux SVGs for text and PDF files. A directory request failed with both Dux Icons and Adwaita. This result applies to that API and build. Applications can implement folder rendering independently. Theme Sync does not patch Electron bundles, replace embedded icons or restart applications.

[Back to setup](../README.md) · [Toolkit details](toolkits.md) · [Restore](recovery.md)
