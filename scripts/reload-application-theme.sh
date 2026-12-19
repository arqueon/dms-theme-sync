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
data_home=${XDG_DATA_HOME:-${HOME:?}/.local/share}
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

qt_icon_theme_from_conf() {
    local file=$1
    [[ -f $file ]] || return 0
    awk -F= '/^[[:space:]]*icon_theme[[:space:]]*=/ { sub(/^[[:space:]]+/, "", $2); sub(/[[:space:]]+$/, "", $2); print $2; exit }' "$file" 2>/dev/null || true
}

prune_stale_qt_icon_aliases() {
    local icons_dir="$data_home/icons"
    [[ -d $icons_dir ]] || return 0
    local active_qt6 active_qt5 alias_path alias_name
    active_qt6=$(qt_icon_theme_from_conf "$qt6_conf")
    active_qt5=$(qt_icon_theme_from_conf "$qt5_conf")
    for alias_path in "$icons_dir/."*-DankFolders-*; do
        [[ -L $alias_path ]] || continue
        alias_name=${alias_path##*/}
        [[ $alias_name == "$active_qt6" || $alias_name == "$active_qt5" ]] && continue
        rm -f -- "$alias_path" 2>/dev/null || true
    done
}

qt6_mtime_before=""
[[ -e $qt6_conf ]] && qt6_mtime_before=$(stat -c %Y "$qt6_conf" 2>/dev/null || true)

# GTK 4.22+ re-parses ~/.config/gtk-4.0/gtk.css (@import url("dank-colors.css"))
# when org.gnome.desktop.a11y.interface reduced-motion toggles. Dux 2.1 pulses
# this inside its matugen worker; pulsing it here too covers manual apply and
# snapshot restore runs where matugen did not just exit.
#
# Likewise, open GTK 3/4 apps only invalidate their icon theme cache when
# org.gnome.desktop.interface icon-theme transitions, and qt6ct-kde delays its
# QFileSystemWatcher updateSettings() -> QEvent::PaletteChange broadcast by
# 3000 ms. Re-emitting KIconLoader.iconChanged right before (2.5s) and right
# after (3.2s) qt6ct's 3.0s timer guarantees KIconLoader's process-local
# imgDict is empty at the exact instant Dolphin, Krusader, and Dux Files handle
# the theme update. Stale .*-DankFolders-* aliases stay pointed at the updated
# overlay through that window and are swept once qt6ct has settled.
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

if [[ -n ${DMS_THEME_RELOAD_PRUNE_NOW:-} ]]; then
    prune_stale_qt_icon_aliases
elif [[ -z ${DMS_THEME_RELOAD_TEST_LOG:-} ]]; then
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
            current_icon=$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'" || true)
            # Dux 2.2 treats a transient change to the base theme as an
            # external override and resets BOTH mode selections to System Default.
            if [[ ${1:-} != --portal-icons && $current_icon == *-DankFolders ]]; then
                base_icon=${current_icon%-DankFolders}
                gsettings set org.gnome.desktop.interface icon-theme "$base_icon" >/dev/null 2>&1 || true
                sleep 0.15
                gsettings set org.gnome.desktop.interface icon-theme "$current_icon" >/dev/null 2>&1 || true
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
        sleep 2.0
        qt6_mtime_after=""
        [[ -e $qt6_conf ]] && qt6_mtime_after=$(stat -c %Y "$qt6_conf" 2>/dev/null || true)
        if [[ -z $qt6_mtime_before || $qt6_mtime_after == "$qt6_mtime_before" ]]; then
            prune_stale_qt_icon_aliases
        fi
    ) >/dev/null 2>&1 &
fi

exit "$exit_code"
