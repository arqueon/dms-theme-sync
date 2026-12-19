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
generated=dux-icons-dms-abc12345
mkdir -p "$icons/$generated" "$icons/OtherTheme"
printf '[Icon Theme]\nName=Dux Icons\n' > "$icons/$generated/index.theme"
apply_icons() {
    "$ROOT/scripts/apply-theme.sh" --icon-theme "$1" --portal-icons --mode light --qt-platform-theme qtct \
        --sync-kde true --sync-xsettingsd true --no-runtime --backup-enabled false
}
assert_generation() {
    local generated=${1:-$generated}
    grep -Fxq "gtk-icon-theme-name=$generated" "$XDG_CONFIG_HOME/gtk-3.0/settings.ini"
    grep -Fxq "gtk-icon-theme-name=$generated" "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"
    grep -Fxq "icon_theme=$generated" "$XDG_CONFIG_HOME/qt6ct/qt6ct.conf"
    grep -Fxq "icon_theme=$generated" "$XDG_CONFIG_HOME/qt5ct/qt5ct.conf"
    grep -Fxq "Theme=$generated" "$XDG_CONFIG_HOME/kdeglobals"
    grep -Fq "Net/IconThemeName \"$generated\"" "$XDG_CONFIG_HOME/xsettingsd/xsettingsd.conf"
}
apply_icons "$generated" > "$TMP/log"
assert_generation
[[ -d $icons/OtherTheme ]]
for pending in dux-icons dux-icons-dms-deadbeef; do
    apply_icons "$pending" > "$TMP/log"
    grep -Fq 'waiting for Dux generation' "$TMP/log"
    assert_generation
done
apply_icons 'System Default' > "$TMP/log"
[[ -d $icons/OtherTheme && -f $icons/$generated/index.theme ]]
assert_generation
# A standalone build is valid for 2.1. It must never win over a pending 2.2 generation.
apply_standalone() {
    "$ROOT/scripts/apply-theme.sh" --icon-theme dux-icons --mode light --qt-platform-theme qtct \
        --sync-kde true --sync-xsettingsd true --no-runtime --backup-enabled false
}
apply_standalone > "$TMP/log"
assert_generation
mkdir -p "$icons/dux-icons"
printf '[Icon Theme]\nName=dux-icons\n' > "$icons/dux-icons/index.theme"
apply_icons dux-icons > "$TMP/log"
assert_generation
apply_standalone > "$TMP/log"
assert_generation dux-icons
apply_icons "$generated" > "$TMP/log"
assert_generation
# The removed helper flags must not be accepted or trigger any writes.
for flag in --sync-folder-color --folder-base-theme --keep-folder-overlay; do
    if "$ROOT/scripts/apply-theme.sh" --no-runtime "$flag" true > "$TMP/log" 2>&1; then
        exit 1
    fi
    grep -Fq "Unknown option: $flag" "$TMP/log"
done
assert_generation
printf 'Dux Icons generation, missing stages and retired options: ok\n'

# A reload must never pulse the icon theme, even for a saved legacy name.
mkdir -p "$TMP/bin"
export PATH="$TMP/bin:$PATH" ICON_WRITES="$TMP/writes"
unset DMS_THEME_RELOAD_TEST_LOG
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
: > "$ICON_WRITES"
bash -c 'trap wait EXIT; source "$0"' "$ROOT/scripts/reload-application-theme.sh"
[[ ! -s $ICON_WRITES ]]
printf 'GTK refresh leaves the icon theme untouched: ok\n'
