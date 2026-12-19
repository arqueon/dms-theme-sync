#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
export XDG_DATA_HOME="$HOME/.local/share" XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
export DMS_THEME_SYNC_ICON_DIRS="$XDG_DATA_HOME/icons"
icons="$DMS_THEME_SYNC_ICON_DIRS"
overlay=Papirus-Dark-DankFolders
generated=dux-icons-dms-abc12345
mkdir -p "$icons/$overlay" "$icons/Stale-DankFolders" "$icons/$generated"
printf '[Icon Theme]\nName=Dux Icons\n' > "$icons/$generated/index.theme"
apply_icons() {
    "$ROOT/scripts/apply-theme.sh" --icon-theme "$1" --folder-base-theme dux-icons \
        --keep-folder-overlay "$2" --mode light --sync-folder-color false --qt-platform-theme qtct \
        --sync-kde true --sync-xsettingsd true --no-runtime --backup-enabled false
}
assert_generation() {
    grep -Fxq "gtk-icon-theme-name=$generated" "$XDG_CONFIG_HOME/gtk-3.0/settings.ini"
    grep -Fxq "gtk-icon-theme-name=$generated" "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"
    grep -Fxq "icon_theme=$generated" "$XDG_CONFIG_HOME/qt6ct/qt6ct.conf"
    grep -Fxq "icon_theme=$generated" "$XDG_CONFIG_HOME/qt5ct/qt5ct.conf"
    grep -Fxq "Theme=$generated" "$XDG_CONFIG_HOME/kdeglobals"
    grep -Fq "Net/IconThemeName \"$generated\"" "$XDG_CONFIG_HOME/xsettingsd/xsettingsd.conf"
}
apply_icons "$generated" "$overlay" > "$TMP/log"
assert_generation
[[ -d $icons/$overlay && ! -d $icons/Stale-DankFolders ]]
for pending in dux-icons dux-icons-dms-deadbeef; do
    apply_icons "$pending" "$overlay" > "$TMP/log"
    grep -Fq 'waiting for Dux generation' "$TMP/log"
    assert_generation
done
apply_icons 'System Default' '' > "$TMP/log"
[[ ! -d $icons/$overlay && -f $icons/$generated/index.theme ]]
assert_generation
printf 'Dux 2.2 staged icons and inactive Papirus overlays: ok\n'

# Run the asynchronous GTK refresh to completion with a fake session. The
# same input must pulse the icon theme on older Dux only.
mkdir -p "$TMP/bin"
export PATH="$TMP/bin:$PATH" ICON_WRITES="$TMP/writes"
unset DMS_THEME_RELOAD_PRUNE_NOW DMS_THEME_RELOAD_TEST_LOG
cat > "$TMP/bin/gsettings" <<'STUB'
#!/usr/bin/env bash
[[ $2 == org.gnome.desktop.interface && $3 == icon-theme ]] || exit 0
case "$1" in
    get) echo "'Papirus-Dark-DankFolders'" ;;
    set) echo "$4" >> "$ICON_WRITES" ;;
esac
STUB
printf '#!/usr/bin/env bash\nexit 0\n' > "$TMP/bin/dbus-send"
cp "$TMP/bin/dbus-send" "$TMP/bin/sleep"
chmod +x "$TMP/bin/"*
reload_icons() {
    : > "$ICON_WRITES"
    bash -c 'trap wait EXIT; source "$0" "$@"' "$ROOT/scripts/reload-application-theme.sh" "$@"
}
reload_icons --portal-icons
[[ ! -s $ICON_WRITES ]]
reload_icons
printf 'Papirus-Dark\n%s\n' "$overlay" | diff - "$ICON_WRITES"
printf 'Dux 2.2 portal and legacy GTK refresh: ok\n'
