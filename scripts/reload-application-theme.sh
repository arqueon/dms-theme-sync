#!/usr/bin/env bash
set -u

# KDE's appearance KCMs notify running applications after changing shared
# configuration. Palette, font, and cursor changes are safe to request in a
# process that keeps its current QStyle. A QStyle transition is different:
# Dolphin and other applications may only rebuild part of a live window, so
# apply-theme.sh reports that boundary as restart-required instead of this
# helper promising an in-place style swap. Each message also carries the
# legacy argument required by the D-Bus signature.
exit_code=0
if command -v dbus-send >/dev/null 2>&1; then
    for change_type in 0 1 5; do
        if ! dbus-send --session --type=signal /KGlobalSettings \
            org.kde.KGlobalSettings.notifyChange \
            "int32:$change_type" int32:0; then
            exit_code=1
        fi
    done

    # KIconLoader divides icons into six public groups. KDE's Icons KCM
    # notifies every group after a theme change; doing the same here makes
    # existing views, toolbars, panels, dialogs, and small-icon consumers
    # reconsider their process-local icon caches.
    for group in 0 1 2 3 4 5; do
        if ! dbus-send --session --type=signal /KIconLoader \
            org.kde.KIconLoader.iconChanged "int32:$group"; then
            exit_code=1
        fi
    done
fi

# qt5ct and qt6ct watch their configuration directory via QFileSystemWatcher's
# directoryChanged signal (not fileChanged on qtXct.conf) and turn a change
# into a Qt ThemeChange event after a 3-second debounce timer. When qtXct.conf
# is a regular file that apply-theme.sh just atomically replaced inside
# ~/.config/qtXct, directoryChanged has already fired; pulsing again here would
# only reset that 3-second timer (and on a second cursor-reconciliation pass,
# stretch the reload to ~6-9 seconds). Touch and pulse whenever qtXct.conf is a
# symlink (whose target lives outside ~/.config/qtXct) or was not modified
# within the last 4 seconds (e.g. manual reload or snapshot restore).
config_home=${XDG_CONFIG_HOME:-${HOME:?}/.config}
qt6_conf="$config_home/qt6ct/qt6ct.conf"
qt5_conf="$config_home/qt5ct/qt5ct.conf"
now_epoch=$(date +%s 2>/dev/null || printf '0')
for config in "$qt5_conf" "$qt6_conf"; do
    [[ -e $config ]] || continue
    need_pulse=true
    if [[ ! -L $config && $now_epoch -gt 0 ]]; then
        conf_mtime=$(stat -c %Y "$config" 2>/dev/null || printf '0')
        if (( now_epoch - conf_mtime >= 0 && now_epoch - conf_mtime <= 4 )); then
            need_pulse=false
        fi
    fi
    $need_pulse || continue
    config_dir=$(dirname "$config")
    pulse_file="$config_dir/.dms-reload-$$"
    if ! touch -- "$config" || ! : > "$pulse_file" || ! rm -f -- "$pulse_file"; then
        rm -f -- "$pulse_file" 2>/dev/null || true
        exit_code=1
    fi
done

# GTK 4.22+ re-parses ~/.config/gtk-4.0/gtk.css (@import url("dank-colors.css"))
# when org.gnome.desktop.a11y.interface reduced-motion toggles. Dux 2.1 pulses
# this inside its matugen worker; pulsing it here too covers manual apply and
# snapshot restore runs where matugen did not just exit.
#
# Repeat KDE notifications around qt6ct's three-second debounce window.
# Never change the icon theme here. Dux owns its portal updates.
zotero_addon_installed() {
    local ext
    local home_dir=${HOME:-}
    [[ -n $home_dir ]] || return 1
    for ext in \
        "$home_dir/.zotero/zotero"/*/extensions/dux-theme@arqueon.org* \
        "$home_dir/.var/app/org.zotero.Zotero/.zotero/zotero"/*/extensions/dux-theme@arqueon.org* \
        "$home_dir/Zotero/extensions"/dux-theme@arqueon.org*; do
        [[ -e $ext ]] && return 0
    done
    return 1
}

if [[ -z ${DMS_THEME_RELOAD_TEST_LOG:-} ]]; then
    (
        if zotero_addon_installed && command -v curl >/dev/null 2>&1; then
            curl -fsS -m 1 -X POST -H 'Content-Type: application/json' -d '{}' \
                http://127.0.0.1:23119/dux-theme/reload >/dev/null 2>&1 || true
        fi
        if command -v gsettings >/dev/null 2>&1; then
            current_rm=$(gsettings get org.gnome.desktop.a11y.interface reduced-motion 2>/dev/null || true)
            if [[ $current_rm == "'reduce'" || $current_rm == "'no-preference'" ]]; then
                flipped_rm="'reduce'"
                [[ $current_rm == "'reduce'" ]] && flipped_rm="'no-preference'"
                gsettings set org.gnome.desktop.a11y.interface reduced-motion "$flipped_rm" >/dev/null 2>&1 || true
                sleep 0.1
                gsettings set org.gnome.desktop.a11y.interface reduced-motion "$current_rm" >/dev/null 2>&1 || true
            fi
        fi
        if command -v dbus-send >/dev/null 2>&1; then
            sleep 2.2
            for group in 0 1 2 3 4 5; do
                dbus-send --session --type=signal /KIconLoader \
                    org.kde.KIconLoader.iconChanged "int32:$group" >/dev/null 2>&1 || true
            done
            sleep 1.1
            for group in 0 1 2 3 4 5; do
                dbus-send --session --type=signal /KIconLoader \
                    org.kde.KIconLoader.iconChanged "int32:$group" >/dev/null 2>&1 || true
            done
            for change_type in 0 4; do
                dbus-send --session --type=signal /KGlobalSettings \
                    org.kde.KGlobalSettings.notifyChange \
                    "int32:$change_type" int32:0 >/dev/null 2>&1 || true
            done
        fi
    ) >/dev/null 2>&1 &
fi

exit "$exit_code"
