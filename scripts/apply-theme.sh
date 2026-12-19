#!/usr/bin/env bash
set -u

FONT="sans-serif"
MONO_FONT="monospace"
DOCUMENT_FONT=""
FONT_SIZE=11
MONO_SIZE=12
DOCUMENT_SIZE=11
FONT_SCALE=1
ICON_THEME="System Default"
CURSOR_THEME="System Default"
CURSOR_SIZE=24
MODE="dark"
GTK_THEME_LIGHT="auto"
GTK_THEME_DARK="auto"
QT_PLATFORM_THEME="preserve"
QT_STYLE="Fusion"
QT_SYNC_MODE="manual"
PROBE_QT=false
COMPOSITOR=""
APPLY_MATUGEN_COLORS=true
SYNC_KDE=true
SYNC_XSETTINGSD=true
SYNC_TERMINAL_FONTS=false
SYNC_FOLDER_COLOR=false
KEEP_FOLDER_OVERLAY=""
PORTAL_ICONS=false
FOLDER_BASE_THEME=""
SYNC_CURSOR_COLOR=false
DIM_NIRI_BORDER=false
NIRI_BORDER_MODE=""
NIRI_BORDER_OPACITY=70
NIRI_BORDER_ROLE="secondary"
NIRI_BORDER_GRADIENT_TO="secondary"
SYNC_FLATPAK=false
SYNC_KVANTUM=false
UNIFORM_LIST_BG=false
APP_SURFACE_DEPTH="dux"
APP_SURFACE_TINT="dux"
KV_COLORS=""
DRY_RUN=false
NO_RUNTIME=${DMS_THEME_SYNC_NO_RUNTIME:-false}
BACKUP_ENABLED=true
BACKUP_RETENTION=10

while (( $# )); do
    case "$1" in
        --font) FONT=${2:?}; shift 2 ;;
        --mono-font) MONO_FONT=${2:?}; shift 2 ;;
        --document-font) DOCUMENT_FONT=${2-}; shift 2 ;;
        --font-size) FONT_SIZE=${2:?}; shift 2 ;;
        --font-scale) FONT_SCALE=${2:?}; shift 2 ;;
        --font-weight) FONT_WEIGHT=${2:?}; shift 2 ;;
        --opentype-weight) OPENTYPE_WEIGHT=${2:?}; shift 2 ;;
        --defer-qt-colors) DEFER_QT_COLORS=${2:?}; shift 2 ;;
        --defer-kde-colors) DEFER_KDE_COLORS=${2:?}; shift 2 ;;
        --mono-size) MONO_SIZE=${2:?}; shift 2 ;;
        --document-size) DOCUMENT_SIZE=${2:?}; shift 2 ;;
        --icon-theme) ICON_THEME=${2:?}; shift 2 ;;
        --cursor-theme) CURSOR_THEME=${2:?}; shift 2 ;;
        --cursor-size) CURSOR_SIZE=${2:?}; shift 2 ;;
        --mode) MODE=${2:?}; shift 2 ;;
        --gtk-theme-light) GTK_THEME_LIGHT=${2:?}; shift 2 ;;
        --gtk-theme-dark) GTK_THEME_DARK=${2:?}; shift 2 ;;
        --qt-platform-theme) QT_PLATFORM_THEME=${2:?}; shift 2 ;;
        --qt-style) QT_STYLE=${2:?}; shift 2 ;;
        --qt-sync-mode) QT_SYNC_MODE=${2:?}; shift 2 ;;
        --probe-qt) PROBE_QT=true; shift ;;
        --compositor) COMPOSITOR=${2-}; shift 2 ;;
        --apply-matugen-colors) APPLY_MATUGEN_COLORS=${2:?}; shift 2 ;;
        --sync-kde) SYNC_KDE=${2:?}; shift 2 ;;
        --sync-xsettingsd) SYNC_XSETTINGSD=${2:?}; shift 2 ;;
        --sync-terminal-fonts) SYNC_TERMINAL_FONTS=${2:?}; shift 2 ;;
        --sync-folder-color) SYNC_FOLDER_COLOR=${2:?}; shift 2 ;;
        --sync-cursor-color) SYNC_CURSOR_COLOR=${2:?}; shift 2 ;;
        --dim-niri-border) DIM_NIRI_BORDER=${2:?}; shift 2 ;;
        --niri-border-mode) NIRI_BORDER_MODE=${2-}; shift 2 ;;
        --niri-border-opacity) NIRI_BORDER_OPACITY=${2:?}; shift 2 ;;
        --niri-border-role) NIRI_BORDER_ROLE=${2:?}; shift 2 ;;
        --niri-border-gradient-to) NIRI_BORDER_GRADIENT_TO=${2:?}; shift 2 ;;
        --portal-icons) PORTAL_ICONS=true; shift ;;
        --keep-folder-overlay) KEEP_FOLDER_OVERLAY=${2-}; shift 2 ;;
        --folder-base-theme) FOLDER_BASE_THEME=${2-}; shift 2 ;;
        --sync-flatpak) SYNC_FLATPAK=${2:?}; shift 2 ;;
        --sync-kvantum) SYNC_KVANTUM=${2:?}; shift 2 ;;
        --uniform-list-bg) UNIFORM_LIST_BG=${2:?}; shift 2 ;;
        --app-surface-depth) APP_SURFACE_DEPTH=${2:?}; shift 2 ;;
        --app-surface-tint) APP_SURFACE_TINT=${2:?}; shift 2 ;;
        --kvantum-colors) KV_COLORS=${2-}; shift 2 ;;
        --dry-run) DRY_RUN=true; shift ;;
        --no-runtime) NO_RUNTIME=true; shift ;;
        --backup-enabled) BACKUP_ENABLED=${2:?}; shift 2 ;;
        --backup-retention) BACKUP_RETENTION=${2:?}; shift 2 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
done

DOCUMENT_FONT=${DOCUMENT_FONT:-$FONT}
# Qt's legacy QFont::toString takes a 0-99 weight (50 = normal). Dux publishes
# fontWeight on the OpenType 100-900 scale, so the caller converts; this default
# keeps older callers and the shell's normal weight at the historical value.
FONT_WEIGHT=${FONT_WEIGHT:-50}
OPENTYPE_WEIGHT=${OPENTYPE_WEIGHT:-}
DEFER_QT_COLORS=${DEFER_QT_COLORS:-false}
DEFER_KDE_COLORS=${DEFER_KDE_COLORS:-false}
XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
XDG_CACHE_HOME=${XDG_CACHE_HOME:-$HOME/.cache}
NIRI_DIR="$XDG_CONFIG_HOME/niri"
NIRI_INCLUDE="$NIRI_DIR/dms-theme-sync.kdl"
NIRI_ENV_KDL="$NIRI_DIR/environment.kdl"
NIRI_CONFIG_KDL="$NIRI_DIR/config.kdl"

if [[ -z $NIRI_BORDER_MODE ]]; then
    if [[ $DIM_NIRI_BORDER == true ]]; then
        NIRI_BORDER_MODE="soften"
    else
        NIRI_BORDER_MODE="off"
    fi
fi
case "$NIRI_BORDER_MODE" in
    off|soften|role|gradient) ;;
    *) printf 'Invalid niri-border-mode: %s\n' "$NIRI_BORDER_MODE" >&2; exit 2 ;;
esac
if ! [[ $NIRI_BORDER_OPACITY =~ ^[0-9]+$ ]] || (( NIRI_BORDER_OPACITY < 30 || NIRI_BORDER_OPACITY > 100 )); then
    printf 'Invalid niri-border-opacity: %s\n' "$NIRI_BORDER_OPACITY" >&2
    exit 2
fi
case "$NIRI_BORDER_ROLE" in
    secondary|tertiary|outline|primary_container|surface_variant) ;;
    *) printf 'Invalid niri-border-role: %s\n' "$NIRI_BORDER_ROLE" >&2; exit 2 ;;
esac
case "$NIRI_BORDER_GRADIENT_TO" in
    secondary|tertiary|primary_container|outline) ;;
    *) printf 'Invalid niri-border-gradient-to: %s\n' "$NIRI_BORDER_GRADIENT_TO" >&2; exit 2 ;;
esac
case "$APP_SURFACE_DEPTH" in
    dux|balanced|charcoal|deep) ;;
    *) printf 'Invalid app-surface-depth: %s\n' "$APP_SURFACE_DEPTH" >&2; exit 2 ;;
esac
case "$APP_SURFACE_TINT" in
    dux|neutral|subtle|expressive|secondary|tertiary) ;;
    *) printf 'Invalid app-surface-tint: %s\n' "$APP_SURFACE_TINT" >&2; exit 2 ;;
esac

niri_dms_active_color() {
    awk -v want="$1" '
        $1 == want { insec = 1; next }
        insec && $1 == "active-color" { gsub(/"/, "", $2); print $2; exit }
        insec && /}/ { insec = 0 }
    ' "$NIRI_DIR/dms/colors.kdl" 2>/dev/null
}

dms_cache_color() {
    local role=$1 cache_file found=""
    local state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
    for cache_file in "$XDG_CACHE_HOME/dms/dms-colors.json" \
                      "$XDG_CACHE_HOME/DankMaterialShell/dms-colors.json" \
                      "$state_home/dms/dms-colors.json"; do
        [[ -f $cache_file ]] || continue
        found=$(awk -v mode="$MODE" -v role="$role" '
            { buf = buf " " $0 }
            END {
                gsub(/\r/, "", buf)
                if (!match(buf, /"colors"[[:space:]]*:[[:space:]]*\{/)) exit
                rest = substr(buf, RSTART + RLENGTH)
                depth = 1
                endpos = 0
                n = length(rest)
                for (i = 1; i <= n; i++) {
                    ch = substr(rest, i, 1)
                    if (ch == "{") depth++
                    else if (ch == "}") {
                        depth--
                        if (depth == 0) { endpos = i; break }
                    }
                }
                if (endpos == 0) exit
                colors_obj = substr(rest, 1, endpos)
                pat_mode = "\"" mode "\"[[:space:]]*:[[:space:]]*\\{"
                if (!match(colors_obj, pat_mode)) exit
                mrest = substr(colors_obj, RSTART + RLENGTH)
                if (!match(mrest, /\}/)) exit
                block = substr(mrest, 1, RSTART - 1)
                pat_role = "\"" role "\"[[:space:]]*:[[:space:]]*\"#[0-9a-fA-F]{6}\""
                if (match(block, pat_role)) {
                    kv = substr(block, RSTART, RLENGTH)
                    sub(/^[^#]*/, "", kv)
                    sub(/".*$/, "", kv)
                    print tolower(kv)
                }
            }
        ' "$cache_file" 2>/dev/null)
        if [[ $found =~ ^#[0-9a-fA-F]{6}$ ]]; then
            printf '%s' "$found"
            return 0
        fi
    done

    if [[ -n $KV_COLORS ]]; then
        found=$(printf '%s' "$KV_COLORS" | tr ';' '\n' | sed -n "s/^${role}=//p" | head -n 1)
        if [[ $found =~ ^#[0-9a-fA-F]{6}$ ]]; then
            printf '%s' "${found,,}"
            return 0
        fi
    fi

    case "$role" in
        primary)
            found=$(niri_dms_active_color border)
            [[ $found =~ ^#[0-9a-fA-F]{6}$ ]] && { printf '%s' "${found,,}"; return 0; }
            ;;
        primary_container)
            found=$(niri_dms_active_color highlight)
            [[ $found =~ ^#[0-9a-fA-F]{6}$ ]] && { printf '%s' "${found,,}"; return 0; }
            ;;
    esac

    local css_var="" css_file="$XDG_CONFIG_HOME/gtk-4.0/dank-colors.css"
    case "$role" in
        primary)                 css_var="accent_bg_color" ;;
        surface_container_low)   css_var="view_bg_color" ;;
        surface_container)       css_var="window_bg_color" ;;
        surface_container_high)  css_var="sidebar_bg_color" ;;
    esac
    if [[ -n $css_var && -f $css_file ]]; then
        found=$(sed -n "s/^@define-color[[:space:]]\+${css_var}[[:space:]]\+\(#[0-9a-fA-F]\{6\}\).*/\1/p" "$css_file" | head -n 1)
        if [[ $found =~ ^#[0-9a-fA-F]{6}$ ]]; then
            printf '%s' "${found,,}"
            return 0
        fi
    fi
    return 1
}

hex_to_rgb_csv() {
    local c=${1#\#}
    printf '%d,%d,%d' "0x${c:0:2}" "0x${c:2:2}" "0x${c:4:2}"
}

APP_SURFACES_ACTIVE=false
APP_SURF_VIEW=""
APP_SURF_WINDOW=""
APP_SURF_SIDEBAR=""
APP_SURF_CARD=""
APP_SURF_BRIGHT=""
APP_SURF_LOWEST=""

compute_app_surfaces() {
    local def_view def_win def_lowest
    if [[ $MODE == light ]]; then
        def_view="#f6f6f9"; def_win="#efeff2"; def_lowest="#ffffff"
    else
        def_view="#1b1b1e"; def_win="#222226"; def_lowest="#111113"
    fi

    local base_surf base_view base_win base_side base_card base_bright base_lowest
    base_surf=$(dms_cache_color surface || true)
    base_view=$(dms_cache_color surface_container_low || true)
    base_view=${base_view:-${base_surf:-$def_view}}
    base_win=$(dms_cache_color surface_container || true)
    base_win=${base_win:-${base_surf:-$def_win}}
    base_side=$(dms_cache_color surface_container_high || true)
    base_side=${base_side:-$base_win}
    base_card=$(dms_cache_color surface_container_highest || true)
    base_card=${base_card:-$base_side}
    base_bright=$(dms_cache_color surface_bright || true)
    base_bright=${base_bright:-$base_card}
    base_lowest=$(dms_cache_color surface_container_lowest || true)
    base_lowest=${base_lowest:-$def_lowest}

    local hue_hex=""
    case "$APP_SURFACE_TINT" in
        subtle|expressive|dux)
            hue_hex=$(dms_cache_color primary || dms_cache_color source_color || true)
            ;;
        secondary)
            hue_hex=$(dms_cache_color secondary || dms_cache_color primary || true)
            ;;
        tertiary)
            hue_hex=$(dms_cache_color tertiary || dms_cache_color secondary || dms_cache_color primary || true)
            ;;
        neutral)
            hue_hex=$base_win
            ;;
    esac
    hue_hex=${hue_hex:-$base_win}

    local result
    result=$(awk -v depth="$APP_SURFACE_DEPTH" -v tint="$APP_SURFACE_TINT" -v mode="$MODE" \
        -v b_view="$base_view" -v b_win="$base_win" -v b_side="$base_side" \
        -v b_card="$base_card" -v b_bright="$base_bright" -v b_lowest="$base_lowest" \
        -v hue_hex="$hue_hex" '
        function hex2int(h,    i, c, v) {
            v = 0; h = tolower(h)
            for (i = 1; i <= length(h); i++) {
                c = substr(h, i, 1)
                v = v * 16 + index("0123456789abcdef", c) - 1
            }
            return v
        }
        function clamp01(x) { return (x < 0) ? 0 : ((x > 1) ? 1 : x) }
        function srgb_to_lin(c) {
            return (c <= 0.04045) ? (c / 12.92) : exp(2.4 * log((c + 0.055) / 1.055))
        }
        function lin_to_srgb(c) {
            c = clamp01(c)
            return clamp01((c <= 0.0031308) ? (12.92 * c) : (1.055 * exp(log(c) / 2.4) - 0.055))
        }
        function cbrt(x,    sgn) {
            if (x == 0) return 0
            sgn = (x < 0) ? -1 : 1
            return sgn * exp(log(sgn * x) / 3.0)
        }
        function hex_to_oklab(hex, out,    r, g, b, l, m, s, l_, m_, s_) {
            sub(/^#/, "", hex)
            r = srgb_to_lin(hex2int(substr(hex, 1, 2)) / 255.0)
            g = srgb_to_lin(hex2int(substr(hex, 3, 2)) / 255.0)
            b = srgb_to_lin(hex2int(substr(hex, 5, 2)) / 255.0)
            l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
            m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
            s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
            l_ = cbrt(l); m_ = cbrt(m); s_ = cbrt(s)
            out[1] = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
            out[2] = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
            out[3] = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
        }
        function oklab_to_hex(L, a, b,    l_, m_, s_, l, m, s, r, g, bl, ri, gi, bi) {
            l_ = L + 0.3963377774 * a + 0.2158037573 * b
            m_ = L - 0.1055613458 * a - 0.0638541728 * b
            s_ = L - 0.0894841775 * a - 1.2914855480 * b
            l = l_ * l_ * l_; m = m_ * m_ * m_; s = s_ * s_ * s_
            r  = +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
            g  = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
            bl = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
            ri = int(lin_to_srgb(r)  * 255.0 + 0.5)
            gi = int(lin_to_srgb(g)  * 255.0 + 0.5)
            bi = int(lin_to_srgb(bl) * 255.0 + 0.5)
            return sprintf("#%02x%02x%02x", ri, gi, bi)
        }
        BEGIN {
            base_hex[1] = b_view; base_hex[2] = b_win; base_hex[3] = b_side
            base_hex[4] = b_card; base_hex[5] = b_bright; base_hex[6] = b_lowest

            hex_to_oklab(hue_hex, hlab)
            hmag = sqrt(hlab[2] * hlab[2] + hlab[3] * hlab[3])
            if (hmag < 0.0001) { ua = 0; ub = 0 } else { ua = hlab[2] / hmag; ub = hlab[3] / hmag }

            for (i = 1; i <= 6; i++) {
                hex_to_oklab(base_hex[i], blab)
                origL[i] = blab[1]; origA[i] = blab[2]; origB[i] = blab[3]
            }

            if (mode == "light") {
                tL[1]=0.985; tL[2]=0.960; tL[3]=0.935; tL[4]=0.992; tL[5]=0.915; tL[6]=0.996
                if      (tint == "neutral")    { tC[1]=0.003; tC[2]=0.004; tC[3]=0.005; tC[4]=0.002; tC[5]=0.006; tC[6]=0.001 }
                else if (tint == "subtle")     { tC[1]=0.010; tC[2]=0.015; tC[3]=0.020; tC[4]=0.006; tC[5]=0.024; tC[6]=0.003 }
                else if (tint == "expressive") { tC[1]=0.016; tC[2]=0.026; tC[3]=0.036; tC[4]=0.010; tC[5]=0.040; tC[6]=0.005 }
                else if (tint == "secondary")  { tC[1]=0.014; tC[2]=0.023; tC[3]=0.032; tC[4]=0.009; tC[5]=0.036; tC[6]=0.004 }
                else if (tint == "tertiary")   { tC[1]=0.013; tC[2]=0.021; tC[3]=0.029; tC[4]=0.008; tC[5]=0.033; tC[6]=0.004 }
            } else {
                if      (depth == "balanced") { tL[1]=0.235; tL[2]=0.265; tL[3]=0.300; tL[4]=0.322; tL[5]=0.355; tL[6]=0.195 }
                else if (depth == "charcoal") { tL[1]=0.275; tL[2]=0.305; tL[3]=0.340; tL[4]=0.365; tL[5]=0.395; tL[6]=0.235 }
                else if (depth == "deep")     { tL[1]=0.125; tL[2]=0.165; tL[3]=0.205; tL[4]=0.225; tL[5]=0.260; tL[6]=0.080 }
                else {
                    tL[1] = origL[1]
                    tL[2] = (origL[2] >= tL[1] + 0.025) ? origL[2] : (tL[1] + 0.025)
                    tL[3] = (origL[3] >= tL[2] + 0.030) ? origL[3] : (tL[2] + 0.030)
                    tL[4] = (origL[4] >= tL[3] + 0.020) ? origL[4] : (tL[3] + 0.020)
                    tL[5] = (origL[5] >= tL[4] + 0.025) ? origL[5] : (tL[4] + 0.025)
                    tL[6] = (origL[6] <= tL[1] - 0.030) ? origL[6] : ((tL[1] > 0.030) ? (tL[1] - 0.030) : 0)
                }

                if      (tint == "neutral")    { tC[1]=0.004; tC[2]=0.004; tC[3]=0.005; tC[4]=0.005; tC[5]=0.005; tC[6]=0.003 }
                else if (tint == "subtle")     { tC[1]=0.015; tC[2]=0.020; tC[3]=0.025; tC[4]=0.027; tC[5]=0.029; tC[6]=0.011 }
                else if (tint == "expressive") { tC[1]=0.028; tC[2]=0.036; tC[3]=0.045; tC[4]=0.050; tC[5]=0.053; tC[6]=0.020 }
                else if (tint == "secondary")  { tC[1]=0.026; tC[2]=0.034; tC[3]=0.042; tC[4]=0.046; tC[5]=0.049; tC[6]=0.018 }
                else if (tint == "tertiary")   { tC[1]=0.024; tC[2]=0.031; tC[3]=0.039; tC[4]=0.043; tC[5]=0.046; tC[6]=0.016 }
            }

            out_str = ""
            for (i = 1; i <= 6; i++) {
                if (tint == "dux") {
                    omag = sqrt(origA[i] * origA[i] + origB[i] * origB[i])
                    if (omag > 0.055) {
                        ca = origA[i] * (0.055 / omag)
                        cb = origB[i] * (0.055 / omag)
                    } else {
                        ca = origA[i]; cb = origB[i]
                    }
                } else {
                    ca = ua * tC[i]
                    cb = ub * tC[i]
                }
                hx = oklab_to_hex(tL[i], ca, cb)
                out_str = (i == 1) ? hx : (out_str " " hx)
            }
            print out_str
        }
    ')
    read -r APP_SURF_VIEW APP_SURF_WINDOW APP_SURF_SIDEBAR APP_SURF_CARD APP_SURF_BRIGHT APP_SURF_LOWEST <<<"$result"
    APP_SURF_VIEW=${APP_SURF_VIEW:-$base_view}
    APP_SURF_WINDOW=${APP_SURF_WINDOW:-$base_win}
    APP_SURF_SIDEBAR=${APP_SURF_SIDEBAR:-$base_side}
    APP_SURF_CARD=${APP_SURF_CARD:-$base_card}
    APP_SURF_BRIGHT=${APP_SURF_BRIGHT:-$base_bright}
    APP_SURF_LOWEST=${APP_SURF_LOWEST:-$base_lowest}
}

case "$MODE" in light|dark) ;; *) printf 'Invalid mode: %s\n' "$MODE" >&2; exit 2 ;; esac
# Any platform-theme plugin name Qt can load is allowed (gtk3, kde, qt6ct,
# xdgdesktopportal, …); "qtct" and "preserve" are ours. The value is written into
# environment.d and into niri/Hyprland config, so restrict it to a charset that
# cannot break out of those files rather than to a closed list of names.
case "$QT_PLATFORM_THEME" in
    auto|preserve|qtct) ;;
    ""|*[!a-zA-Z0-9_.-]*) printf 'Invalid Qt platform theme: %s\n' "$QT_PLATFORM_THEME" >&2; exit 2 ;;
esac
case "$QT_SYNC_MODE" in
    manual|auto|pair|kvantum|kcolorscheme|gtk3) ;;
    *) printf 'Invalid Qt sync mode: %s\n' "$QT_SYNC_MODE" >&2; exit 2 ;;
esac
[[ $FONT_SIZE =~ ^[0-9]+$ && $MONO_SIZE =~ ^[0-9]+$ && $DOCUMENT_SIZE =~ ^[0-9]+$ && $CURSOR_SIZE =~ ^[0-9]+$ ]] || {
    printf 'Font and cursor sizes must be integers\n' >&2
    exit 2
}
[[ $FONT_SCALE =~ ^[0-9]+([.][0-9]+)?$ ]] || {
    printf 'Invalid font scale: %s\n' "$FONT_SCALE" >&2
    exit 2
}
# Dux's UI scale, applied on request ("apply Dux font scale" toggle). Rounded
# to whole points before use: Qt's qtXct font format and several downstream
# parsers expect integer point sizes.
if [[ $FONT_SCALE != 1 ]]; then
    scale_size() {
        awk -v s="$FONT_SCALE" -v v="$1" 'BEGIN { printf "%d", int(s * v + 0.5) }'
    }
    FONT_SIZE=$(scale_size "$FONT_SIZE")
    MONO_SIZE=$(scale_size "$MONO_SIZE")
    DOCUMENT_SIZE=$(scale_size "$DOCUMENT_SIZE")
fi
[[ $FONT_WEIGHT =~ ^[0-9]+$ && $FONT_WEIGHT -le 99 ]] || {
    printf 'Font weight must be an integer from 0 to 99 (Qt legacy scale)\n' >&2
    exit 2
}
if [[ -n $OPENTYPE_WEIGHT ]]; then
    [[ $OPENTYPE_WEIGHT =~ ^[0-9]+$ && $OPENTYPE_WEIGHT -ge 100 && $OPENTYPE_WEIGHT -le 900 ]] || {
        printf 'OpenType font weight must be an integer from 100 to 900\n' >&2
        exit 2
    }
fi
resolve_qtengine_font_weight() {
    if [[ -n $OPENTYPE_WEIGHT ]]; then
        (( OPENTYPE_WEIGHT == 400 )) && printf '%s' -1 || printf '%s' "$OPENTYPE_WEIGHT"
        return
    fi
    if (( FONT_WEIGHT == 50 )); then
        printf '%s' -1
    elif (( FONT_WEIGHT <= 6 )); then
        printf '%s' 100
    elif (( FONT_WEIGHT <= 18 )); then
        printf '%s' 200
    elif (( FONT_WEIGHT <= 37 )); then
        printf '%s' 300
    elif (( FONT_WEIGHT <= 53 )); then
        printf '%s' -1
    elif (( FONT_WEIGHT <= 60 )); then
        printf '%s' 500
    elif (( FONT_WEIGHT <= 69 )); then
        printf '%s' 600
    elif (( FONT_WEIGHT <= 78 )); then
        printf '%s' 700
    elif (( FONT_WEIGHT <= 84 )); then
        printf '%s' 800
    else
        printf '%s' 900
    fi
}
QTENGINE_FONT_WEIGHT=$(resolve_qtengine_font_weight)
case "$DEFER_QT_COLORS" in true|false) ;; *) printf 'Invalid defer-qt-colors: %s\n' "$DEFER_QT_COLORS" >&2; exit 2 ;; esac
case "$DEFER_KDE_COLORS" in true|false) ;; *) printf 'Invalid defer-kde-colors: %s\n' "$DEFER_KDE_COLORS" >&2; exit 2 ;; esac

# Kvantum is a QStyle plugin. /usr/share/Kvantum proves nothing — GTK themes such
# as celestial-gtk-theme ship Kvantum *themes* there without Kvantum itself — so
# test for the shared object Qt actually loads. The search path is overridable so
# the tests can exercise the "no Kvantum" branch on a machine that has it.
KVANTUM_LIB_DIRS=${DMS_THEME_SYNC_LIB_DIRS:-"/usr/lib /usr/lib64"}
kvantum_style_plugin_installed() {
    # The search path is a deliberate word list.
    # shellcheck disable=SC2086
    find $KVANTUM_LIB_DIRS -name 'libkvantum*.so' -print -quit 2>/dev/null | grep -q .
}

# Breeze is the one GTK/Qt pair whose Qt half is a native QStyle rather than a
# Kvantum theme. Keep both generations together: selecting Breeze with only the
# Qt6 plugin installed would make remaining Qt5 applications fall back to Fusion.
# The paths are overridable so the route is regression-testable without packages.
QT5_STYLE_DIRS=${DMS_THEME_SYNC_QT5_STYLE_DIRS:-"/usr/lib/qt/plugins/styles /usr/lib/qt5/plugins/styles"}
QT6_STYLE_DIRS=${DMS_THEME_SYNC_QT6_STYLE_DIRS:-"/usr/lib/qt6/plugins/styles"}

breeze_style_plugin_installed() {
    local major=$1 dirs name
    case "$major" in
        5) dirs=$QT5_STYLE_DIRS; name=breeze5.so ;;
        6) dirs=$QT6_STYLE_DIRS; name=breeze6.so ;;
        *) return 1 ;;
    esac
    # Deliberate word list, matching the Kvantum plugin check above.
    # shellcheck disable=SC2086
    find $dirs -maxdepth 1 -type f -name "$name" -print -quit 2>/dev/null | grep -q .
}

native_style_candidate_for_gtk() {
    case "${1,,}" in
        breeze*) printf 'Breeze' ;;
        *) return 1 ;;
    esac
}

native_style_for_gtk() {
    local style
    style=$(native_style_candidate_for_gtk "$1") || return 1
    breeze_style_plugin_installed 5 && breeze_style_plugin_installed 6 || return 1
    printf '%s' "$style"
}

native_pair_missing_for_gtk() {
    native_style_candidate_for_gtk "$1" >/dev/null || return 1
    local missing=""
    breeze_style_plugin_installed 5 || missing=qt5
    breeze_style_plugin_installed 6 || missing=${missing:+$missing,}qt6
    [[ -n $missing ]] && printf '%s' "$missing"
}

# qt6ct-kde is qt6ct built against KF6::ColorScheme, which is what lets it parse
# the KColorScheme (.colors) file Dux exports — stock qt6ct expects its own
# [ColorScheme] arrays and falls back to the default palette without a word.
# The patch lands in libqt6ct-common, so only the patched build carries a
# libKF6ColorScheme NEEDED entry there; grepping for that string tells the two
# apart without executing anything (ldd runs the loader; grep does not).
QT6CT_COMMON_DIRS=${DMS_THEME_SYNC_QT6CT_DIRS:-"/usr/lib /usr/lib64"}
qt6ct_kde_installed() {
    local d f
    # Deliberate word list, same as above.
    # shellcheck disable=SC2086
    for d in $QT6CT_COMMON_DIRS; do
        for f in "$d"/libqt6ct-common.so*; do
            [[ -f $f ]] && grep -aq 'libKF6ColorScheme' "$f" 2>/dev/null && return 0
        done
    done
    return 1
}

# Kvantum themes are directories holding <name>.kvconfig — but a folder may
# hold more than one: light/dark pairs often share it (KvLibadwaita/ ships
# KvLibadwaita.kvconfig AND KvLibadwaitaDark.kvconfig), and Kvantum resolves
# the variant by kvconfig name, not by folder. Listing only the folder-named
# kvconfig would hide every such dark half. User themes shadow system ones,
# which is also the order Kvantum itself resolves them in.
list_kvantum_themes() {
    local root dir cfg
    for root in "$XDG_CONFIG_HOME/Kvantum" /usr/share/Kvantum; do
        [[ -d $root ]] || continue
        for dir in "$root"/*/; do
            for cfg in "$dir"*.kvconfig; do
                [[ -f $cfg ]] && basename "$cfg" .kvconfig
            done
        done
    done | awk '!seen[tolower($0)]++'
}

# The GTK theme's Kvantum counterpart, when both halves of a same-author pair
# are installed: Matcha-dark-sea -> Matcha-sea-dark, WhiteSur-Dark ->
# WhiteSurDark, Orchis-Dark -> OrchisDark, Materia-dark -> MateriaDark, and
# Catppuccin-* -> catppuccin-<flavour>-<accent>.
# Matching is by family token because every author writes the variant suffix
# differently; the colour mode then picks the light/dark member. adw-gtk3 is
# special-cased: its Qt half is KvLibadwaita, which shares no substring.
kvantum_theme_for_gtk() {
    local gtk=$1 family t tl tok score best="" best_score=-1
    case "${gtk,,}" in
        "") return 1 ;;
        adw-gtk3*|adwaita*) family=libadwaita ;;
        *) family=${gtk%%-*}; family=${family,,} ;;
    esac
    # Tokens beyond the family refine the choice — a Catppuccin accent
    # (Flamingo), a Solid/Compact variant — so Catppuccin-Flamingo-Dark lands
    # on catppuccin-mocha-flamingo, not on whichever mocha is listed first.
    local -a toks=()
    IFS='-' read -ra toks <<<"${gtk,,}"
    while IFS= read -r t; do
        tl=${t,,}
        [[ $tl == *"$family"* ]] || continue
        # DankMatugen is our own render, not a pair for anything.
        [[ $tl == dankmatugen ]] && continue
        score=0
        for tok in "${toks[@]}"; do
            case $tok in ''|dark|light|gtk|theme) continue ;; esac
            [[ $tl == *"$tok"* ]] && score=$((score + 1))
        done
        # The colour mode outranks token overlap but never disqualifies: a
        # one-variant pair (Orchis alone) still beats no pair at all. Catppuccin
        # encodes the mode as a flavour, not a Dark suffix; frappé and
        # macchiato stay reachable by naming the GTK theme after them.
        if [[ $family == catppuccin ]]; then
            { [[ $MODE == light && $tl == *latte* ]] || [[ $MODE == dark && $tl == *mocha* ]]; } \
                && score=$((score + 10))
        else
            { [[ $MODE == dark && $tl == *dark* ]] || [[ $MODE == light && $tl != *dark* ]]; } \
                && score=$((score + 10))
        fi
        (( score > best_score )) && { best=$t; best_score=$score; }
    done < <(list_kvantum_themes)
    [[ -n $best ]] && { printf '%s' "$best"; return 0; }
    return 1
}

# "auto" picks the combination that works on this machine: Kvantum, when it is
# installed, needs the qtXct platform theme to be read at all; without it there
# is nothing to gain from qtXct, so Qt apps follow the GTK theme instead. Both
# are resolved here, before anything reads QT_STYLE or QT_PLATFORM_THEME.
if [[ $QT_PLATFORM_THEME == auto ]]; then
    if kvantum_style_plugin_installed; then QT_PLATFORM_THEME=qtct; else QT_PLATFORM_THEME=gtk3; fi
fi

# Resolve the Qt platform-theme values once; both are empty under "preserve".
#
# "qtct" is the one name that differs per Qt version (qt5ct vs qt6ct), so it
# keeps its own case. Everything else is a plugin name Qt loads verbatim —
# gtk3, kde, xdgdesktopportal, flatpak, snap — and the settings UI offers only
# the ones this machine actually has (QStyleFactory/QPlatformTheme keys). An
# unknown name here used to fall through the case and be dropped in silence.
resolve_qt_platform_vars() {
    QT_PLATFORM_QT5=""
    QT_PLATFORM_QT6=""
    case "$QT_PLATFORM_THEME" in
        preserve|"") ;;
        qtct) QT_PLATFORM_QT5=qt5ct; QT_PLATFORM_QT6=qt6ct ;;
        *) QT_PLATFORM_QT5=$QT_PLATFORM_THEME; QT_PLATFORM_QT6=$QT_PLATFORM_THEME ;;
    esac
}
resolve_qt_platform_vars

# What Qt will actually load: our value if we write one, otherwise whatever the
# session already exports (which is precisely what "preserve" defers to).
effective_platform_theme() {
    if [[ -n $QT_PLATFORM_QT6 ]]; then printf '%s' "$QT_PLATFORM_QT6"
    else printf '%s' "${QT_QPA_PLATFORMTHEME_QT6:-${QT_QPA_PLATFORMTHEME:-}}"; fi
}

# An "auto" style is only worth setting where qtXct.conf is read; anywhere else
# it would be inert, so leave the style alone and let the GTK theme drive Qt.
if [[ $QT_STYLE == auto ]]; then
    case "$(effective_platform_theme)" in
        qt5ct|qt6ct) kvantum_style_plugin_installed && QT_STYLE=kvantum || QT_STYLE=preserve ;;
        *) QT_STYLE=preserve ;;
    esac
fi
[[ $BACKUP_RETENTION =~ ^[0-9]+$ ]] || { printf 'Backup retention must be an integer\n' >&2; exit 2; }

log() { printf '%s\n' "$*"; }
run() {
    if $DRY_RUN; then
        printf 'DRY-RUN:'
        printf ' %q' "$@"
        printf '\n'
    else
        "$@"
    fi
}

theme_exists() {
    local name=$1 dir
    [[ -n $name ]] || return 1
    for dir in "$HOME/.themes" "$XDG_DATA_HOME/themes" /usr/local/share/themes /usr/share/themes; do
        [[ -d "$dir/$name" ]] && return 0
    done
    return 1
}

current_gtk_theme() {
    local file value
    for file in "$XDG_CONFIG_HOME/gtk-3.0/settings.ini" "$XDG_CONFIG_HOME/gtk-4.0/settings.ini"; do
        if [[ -f $file ]]; then
            value=$(sed -n 's/^[[:space:]]*gtk-theme-name[[:space:]]*=[[:space:]]*//p' "$file" | tail -n 1)
            [[ -n $value ]] && { printf '%s' "$value"; return; }
        fi
    done
    if command -v gsettings >/dev/null 2>&1; then
        gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null | sed "s/^'//;s/'$//"
    fi
}

resolve_gtk_theme() {
    local requested=$1 mode=$2 current candidate
    if [[ $requested == preserve ]]; then
        printf ''
        return
    fi
    if [[ $requested != auto ]]; then
        if theme_exists "$requested"; then
            printf '%s' "$requested"
        else
            log "GTK theme '$requested' is not installed; preserving the current theme" >&2
        fi
        return
    fi

    current=$(current_gtk_theme)
    [[ -n $current ]] || current=adw-gtk3
    if [[ $mode == dark ]]; then
        for candidate in \
            "${current/-light-/-dark-}" "${current%-light}-dark" "${current%-Light}-Dark" \
            "$current-dark" "$current-Dark" "$current" adw-gtk3-dark Breeze-Dark; do
            theme_exists "$candidate" && { printf '%s' "$candidate"; return; }
        done
    else
        for candidate in \
            "${current/-dark-/-light-}" "${current%-dark}" "${current%-Dark}" \
            "${current%-dark}-light" "$current" adw-gtk3 Breeze; do
            theme_exists "$candidate" && { printf '%s' "$candidate"; return; }
        done
    fi
    printf '%s' "$current"
}

GTK_REQUEST=$GTK_THEME_DARK
[[ $MODE == light ]] && GTK_REQUEST=$GTK_THEME_LIGHT
GTK_THEME=$(resolve_gtk_theme "$GTK_REQUEST" "$MODE")

# --- GTK <-> Qt route ----------------------------------------------------------
#
# One decision instead of two knobs. "manual" keeps the platform-theme and
# widget-style options authoritative — exactly the pre-0.7 behaviour. Every
# other mode overrides them with a combination that is known to work, because
# the combinations are the whole point: kvantum without qtct is inert, a
# .colors palette without qt6ct-kde is silently ignored, and a style written
# under gtk3 never gets read.
#
#   native        internal route: qtct + the GTK theme's native Qt style
#                 (Breeze, when both breeze5 and breeze6 are installed)
#   pair          qtct + kvantum, selecting the Kvantum half of the GTK theme's
#                 same-author pair (WhiteSur, Orchis, Catppuccin, KvLibadwaita…)
#   kvantum       qtct + kvantum, rendering DankMatugen from the Dux palette
#   kcolorscheme  qtct + Fusion, palette from DankMatugen.colors — the route
#                 that needs qt6ct-kde to actually work
#   gtk3          Qt follows the GTK theme; nothing reads qt5ct/qt6ct.conf
#   auto          best available, in that order
KVANTUM_PAIR_THEME=""
NATIVE_PAIR_STYLE=""
QT_SYNC_ROUTE=$QT_SYNC_MODE

apply_qt_sync_route() {
    QT_SYNC_ROUTE=$1
    case "$1" in
        native)       QT_PLATFORM_THEME=qtct; QT_STYLE=$2; NATIVE_PAIR_STYLE=$2 ;;
        pair)         QT_PLATFORM_THEME=qtct; QT_STYLE=kvantum; KVANTUM_PAIR_THEME=$2 ;;
        kvantum)      QT_PLATFORM_THEME=qtct; QT_STYLE=kvantum; SYNC_KVANTUM=true ;;
        kcolorscheme) QT_PLATFORM_THEME=qtct; QT_STYLE=Fusion ;;
        gtk3)         QT_PLATFORM_THEME=gtk3; QT_STYLE=preserve ;;
    esac
}

resolve_qt_sync_mode() {
    local mode=$1 pair_gtk pair native native_missing
    # Under "preserve" there is no resolved GTK theme; pair against the live one.
    pair_gtk=${GTK_THEME:-$(current_gtk_theme)}
    case "$mode" in
        auto)
            if native=$(native_style_for_gtk "$pair_gtk"); then
                apply_qt_sync_route native "$native"; return
            fi
            native_missing=$(native_pair_missing_for_gtk "$pair_gtk" || true)
            [[ -n $native_missing ]] \
                && log "qt-sync: native Breeze pair incomplete (missing $native_missing; packages: breeze5 + breeze); trying the next route"
            if kvantum_style_plugin_installed; then
                if pair=$(kvantum_theme_for_gtk "$pair_gtk"); then
                    apply_qt_sync_route pair "$pair"; return
                fi
                if [[ $SYNC_KVANTUM == true && -n $KV_COLORS ]]; then
                    apply_qt_sync_route kvantum; return
                fi
            fi
            if qt6ct_kde_installed; then
                apply_qt_sync_route kcolorscheme; return
            fi
            apply_qt_sync_route gtk3
            ;;
        pair)
            if native=$(native_style_for_gtk "$pair_gtk"); then
                apply_qt_sync_route native "$native"
            elif pair=$(kvantum_theme_for_gtk "$pair_gtk"); then
                apply_qt_sync_route pair "$pair"
            else
                native_missing=$(native_pair_missing_for_gtk "$pair_gtk" || true)
                [[ -n $native_missing ]] \
                    && log "qt-sync: native Breeze pair incomplete (missing $native_missing; packages: breeze5 + breeze)"
                log "qt-sync: no Kvantum theme pairs or complete native Qt pair with GTK theme '${pair_gtk:-unknown}'; rendering the Dux palette instead"
                apply_qt_sync_route kvantum
            fi
            ;;
        kvantum|kcolorscheme|gtk3) apply_qt_sync_route "$mode" ;;
    esac
}

if [[ $QT_SYNC_MODE != manual ]]; then
    resolve_qt_sync_mode "$QT_SYNC_MODE"
    resolve_qt_platform_vars
fi

# The settings UI asks what this machine can do before offering routes; answer
# and leave before anything is written or snapshotted.
if [[ $PROBE_QT == true ]]; then
    printf 'qt6ct=%s\n' "$(qt6ct_kde_installed && printf kde || printf vanilla)"
    printf 'kvantum=%s\n' "$(kvantum_style_plugin_installed && printf yes || printf no)"
    probe_gtk=${GTK_THEME:-$(current_gtk_theme)}
    printf 'gtk=%s\n' "$probe_gtk"
    printf 'native-pair=%s\n' "$(native_style_for_gtk "$probe_gtk" || printf none)"
    printf 'native-missing=%s\n' "$(native_pair_missing_for_gtk "$probe_gtk" || printf none)"
    printf 'pair=%s\n' "$(kvantum_theme_for_gtk "$probe_gtk" || printf none)"
    printf 'route=%s\n' "$QT_SYNC_ROUTE"
    exit 0
fi

if [[ $ICON_THEME == "System Default" ]]; then
    ICON_THEME=""
fi
if [[ $CURSOR_THEME == "System Default" ]]; then
    CURSOR_THEME=""
fi

if [[ $BACKUP_ENABLED == true ]]; then
    if $DRY_RUN; then
        log "DRY-RUN: create pre-apply snapshot"
    else
        snapshot_args=(backup --retention "$BACKUP_RETENTION" --label pre-apply)
        [[ $NO_RUNTIME == true ]] && snapshot_args+=(--no-runtime)
        if ! snapshot_output=$("$(dirname "$0")/theme-snapshot.sh" "${snapshot_args[@]}"); then
            printf 'Failed to create pre-apply backup; synchronization aborted\n' >&2
            exit 1
        fi
        snapshot_id=${snapshot_output#BACKUP_CREATED:}
        log "backup: created snapshot $snapshot_id before applying changes"
        log "backup: restore with dms ipc call dmsThemeSync restore $snapshot_id"
    fi
fi

# --- Folder accent overlay ---------------------------------------------------
#
# Papirus ships ~80 folder colours, and papirus-folders(1) switches between them
# by re-pointing folder*.svg symlinks. It cannot help us here: the Arch package
# installs the theme under /usr/share/icons, so the tool re-execs itself through
# sudo, and a shell plugin has no way to prompt for a password.
#
# Instead we generate a small overlay theme under $XDG_DATA_HOME that inherits
# the base theme and carries *only* the Places folder icons, each a symlink to
# the base theme's coloured variant. ~4 MB instead of a ~320 MB copy, no root,
# and pacman updates to the base theme are inherited for free because the
# symlinks point into it. Everything else (app icons, mimetypes) resolves
# through Inherits=.
#
# The colour itself is derived from the Matugen accent by HUE, not by nearest
# RGB: in dark mode Material You hands out a pastel tint (e.g. #a1c9ff), and a
# plain euclidean match against Papirus's saturated folders always lands on the
# washed-out entries.

OVERLAY_SUFFIX="-DankFolders"

# The search path is overridable so the tests can hide system-wide themes:
# /usr/share/icons cannot be sandboxed through $HOME, and a machine with the
# Bibata-Material-* packs installed there would never exercise the
# "no variants" branch.
icon_theme_dir() {
    local name=$1 d dirs=()
    if [[ -n ${DMS_THEME_SYNC_ICON_DIRS:-} ]]; then
        read -ra dirs <<<"$DMS_THEME_SYNC_ICON_DIRS"
    else
        dirs=("${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons"
              /usr/local/share/icons /usr/share/icons)
    fi
    for d in "${dirs[@]}"; do
        [[ -d $d/$name ]] && { printf '%s' "$d/$name"; return 0; }
    done
    return 1
}

# hex -> "hue chroma" in CIE LCh. Pure awk so we keep the zero-dependency rule.
hue_chroma() {
    printf '%s' "${1#\#}" | awk '{
        r = strtonum("0x" substr($0,1,2)) / 255
        g = strtonum("0x" substr($0,3,2)) / 255
        b = strtonum("0x" substr($0,5,2)) / 255
        r = (r <= 0.04045) ? r/12.92 : ((r+0.055)/1.055)^2.4
        g = (g <= 0.04045) ? g/12.92 : ((g+0.055)/1.055)^2.4
        b = (b <= 0.04045) ? b/12.92 : ((b+0.055)/1.055)^2.4
        x = (0.4124*r + 0.3576*g + 0.1805*b) / 0.95047
        y = (0.2126*r + 0.7152*g + 0.0722*b)
        z = (0.0193*r + 0.1192*g + 0.9505*b) / 1.08883
        x = (x > 0.008856) ? x^(1/3) : 7.787*x + 16/116
        y = (y > 0.008856) ? y^(1/3) : 7.787*y + 16/116
        z = (z > 0.008856) ? z^(1/3) : 7.787*z + 16/116
        A = 500*(x-y); B = 200*(y-z)
        h = atan2(B, A) * 57.2957795; if (h < 0) h += 360
        printf "%.3f %.3f", h, sqrt(A*A + B*B)
    }'
}

svg_fills() { grep -oE 'fill:#[0-9a-fA-F]{6}' "$1" | sed 's/fill://' | sort -u; }

# The perceived folder colour is the most chromatic fill in the SVG. Its
# position is not stable: in folder-red.svg it is the 3rd fill, in folder-yaru
# .svg the 2nd, and picking by index silently grabs a grey.
#
# $2 is an optional space-separated list of fills to ignore. Catppuccin needs it:
# its folders draw a sheet of paper in the flavour's `text` colour, a lavender at
# chroma ~16, while the pastel accents sit below that — rosewater is chroma 8.
# Without excluding the paper, folder-cat-mocha-rosewater reads as lavender.
dominant_fill() {
    local svg=$1 exclude=${2-} best="" best_c=-1 hex c
    while read -r hex; do
        [[ " $exclude " == *" $hex "* ]] && continue
        c=$(hue_chroma "$hex" | cut -d' ' -f2)
        awk -v a="$c" -v b="$best_c" 'BEGIN{exit !(a>b)}' && { best=$hex; best_c=$c; }
    done < <(svg_fills "$svg")
    printf '%s' "$best"
}

# Every variant of a flavour shares the paper colour and nothing else, so find it
# by intersecting their fills instead of hardcoding a hex per flavour.
catppuccin_variants() {
    local places=$1 flavor=$2 f name
    for f in "$places"/folder-cat-"$flavor"-*.svg; do
        [[ -e $f ]] || continue
        name=$(basename "$f" .svg); name=${name#folder-}
        [[ -e $places/folder-$name-documents.svg ]] || continue
        printf '%s\n' "$name"
    done
}

catppuccin_paper() {
    local places=$1 flavor=$2 acc tmp name first=true
    acc=$(mktemp); tmp=$(mktemp)
    while read -r name; do
        if $first; then
            svg_fills "$places/folder-$name.svg" > "$acc"; first=false
        else
            comm -12 "$acc" <(svg_fills "$places/folder-$name.svg") > "$tmp"; mv "$tmp" "$acc"
        fi
    done < <(catppuccin_variants "$places" "$flavor")
    $first || tr '\n' ' ' < "$acc"
    rm -f "$acc" "$tmp"
}

# A colour is any X for which both folder-X.svg and folder-X-<variant>.svg
# exist. Splitting folder-*.svg on dashes would shred `cat-mocha-blue`.
#
# Papirus carries themed palettes (cat-*, nordic, yaru, breeze, adwaita) whose
# hues collide with the plain ones, so a pure hue match resolves ties at random
# — #a1c9ff lands on `nordic` as readily as on `blue`. Search the plain palette
# first and only fall back to the themed entries when nothing plain is close.
_folder_palette_match() {
    local places=$1 ah=$2 plain_only=$3 name hex h c d best="" bestd=999 bestc=-1
    for f in "$places"/folder-*.svg; do
        name=$(basename "$f" .svg); name=${name#folder-}
        [[ -e $places/folder-$name-documents.svg ]] || continue
        if [[ $plain_only == true ]]; then
            [[ $name == *-* ]] && continue
            case $name in nordic|yaru|breeze|adwaita|black|white) continue ;; esac
        fi
        hex=$(dominant_fill "$f"); [[ -n $hex ]] || continue
        read -r h c <<<"$(hue_chroma "$hex")"
        awk -v c="$c" 'BEGIN{exit !(c < 12)}' && continue
        d=$(awk -v a="$ah" -v b="$h" 'BEGIN{d=(b-a+180)%360-180; if(d<0)d=-d; print d}')
        # Hue decides; within 5 degrees prefer the more saturated folder, else an
        # amber accent lands on `paleorange` rather than `yellow`.
        if awk -v d="$d" -v bd="$bestd" -v c="$c" -v bc="$bestc" \
            'BEGIN{exit !(d < bd-5 || (d <= bd+5 && c > bc))}'; then
            best=$name; bestd=$d; bestc=$c
        fi
    done
    [[ -n $best ]] && printf '%s %s' "$best" "$bestd"
}

# Within one flavour every accent appears once, so hue alone decides and there is
# no chroma tie-break to make: the four flavours differ in lightness, not hue.
_catppuccin_match() {
    local places=$1 ah=$2 flavor=$3 paper name hex h c d best="" bestd=999
    paper=$(catppuccin_paper "$places" "$flavor")
    [[ -n $paper ]] || return 1
    while read -r name; do
        hex=$(dominant_fill "$places/folder-$name.svg" "$paper"); [[ -n $hex ]] || continue
        read -r h c <<<"$(hue_chroma "$hex")"
        d=$(awk -v a="$ah" -v b="$h" 'BEGIN{d=(b-a+180)%360-180; if(d<0)d=-d; print d}')
        awk -v d="$d" -v bd="$bestd" 'BEGIN{exit !(d < bd)}' && { best=$name; bestd=$d; }
    done < <(catppuccin_variants "$places" "$flavor")
    [[ -n $best ]] && printf '%s' "$best"
}

# Catppuccin ships one folder set per flavour, so when the GTK theme is a
# Catppuccin the folders can match the theme exactly instead of approximately.
# The flavour follows the colour mode, the way Catppuccin itself pairs them;
# frappe and macchiato are reachable only by naming the base theme directly.
catppuccin_flavor_for_mode() {
    [[ $MODE == light ]] && printf latte || printf mocha
}

nearest_folder_color() {
    local places=$1 accent=$2 ah ac best d
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$places" "$accent" "${GTK_THEME,,}" "$MODE" <<'PYEOF'
import math, os, re, sys

places, accent, gtk_theme, mode = sys.argv[1:5]
FILL_RE = re.compile(r'fill:(#[0-9a-fA-F]{6})')
PLAIN_EXCL = {"nordic", "yaru", "breeze", "adwaita", "black", "white"}

def hue_chroma(hex_str):
    h = hex_str.lstrip("#")
    r, g, b = int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0
    r = r / 12.92 if r <= 0.04045 else ((r + 0.055) / 1.055) ** 2.4
    g = g / 12.92 if g <= 0.04045 else ((g + 0.055) / 1.055) ** 2.4
    b = b / 12.92 if b <= 0.04045 else ((b + 0.055) / 1.055) ** 2.4
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = (0.2126 * r + 0.7152 * g + 0.0722 * b)
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    x = x ** (1.0 / 3.0) if x > 0.008856 else 7.787 * x + 16.0 / 116.0
    y = y ** (1.0 / 3.0) if y > 0.008856 else 7.787 * y + 16.0 / 116.0
    z = z ** (1.0 / 3.0) if z > 0.008856 else 7.787 * z + 16.0 / 116.0
    A, B = 500.0 * (x - y), 200.0 * (y - z)
    hue = math.atan2(B, A) * 57.2957795
    if hue < 0:
        hue += 360.0
    return round(hue, 3), round(math.hypot(A, B), 3)

def svg_fills(path):
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return set(FILL_RE.findall(f.read()))
    except OSError:
        return set()

def dominant_fill(path, exclude=None):
    best, best_c = "", -1.0
    for hex_c in sorted(svg_fills(path)):
        if exclude and hex_c in exclude:
            continue
        _, c = hue_chroma(hex_c)
        if c > best_c:
            best, best_c = hex_c, c
    return best

def hue_dist(a, b):
    d = (b - a + 180.0) % 360.0 - 180.0
    return abs(d)

ah, ac = hue_chroma(accent)
if ac < 12:
    sys.stdout.write("grey")
    sys.exit(0)

try:
    entries = sorted(os.listdir(places))
except OSError:
    sys.exit(0)
entry_set = set(entries)

candidates = []
for fn in entries:
    if fn.startswith("folder-") and fn.endswith(".svg"):
        name = fn[7:-4]
        if f"folder-{name}-documents.svg" in entry_set:
            candidates.append((name, os.path.join(places, fn)))

if gtk_theme.startswith("catppuccin"):
    flavor = "latte" if mode == "light" else "mocha"
    prefix = f"cat-{flavor}-"
    cat_cands = [(n, p) for n, p in candidates if n.startswith(prefix)]
    if cat_cands:
        paper = None
        for _, p in cat_cands:
            fills = svg_fills(p)
            paper = fills if paper is None else (paper & fills)
        if paper:
            best, bestd = "", 999.0
            for n, p in cat_cands:
                hx = dominant_fill(p, paper)
                if not hx:
                    continue
                h, _ = hue_chroma(hx)
                d = hue_dist(ah, h)
                if d < bestd:
                    best, bestd = n, d
            if best:
                sys.stdout.write(best)
                sys.exit(0)

def match_palette(plain_only):
    best, bestd, bestc = "", 999.0, -1.0
    for name, path in candidates:
        if plain_only and ("-" in name or name in PLAIN_EXCL):
            continue
        hx = dominant_fill(path)
        if not hx:
            continue
        h, c = hue_chroma(hx)
        if c < 12:
            continue
        d = hue_dist(ah, h)
        if d < bestd - 5.0 or (d <= bestd + 5.0 and c > bestc):
            best, bestd, bestc = name, d, c
    return best, bestd

best, d = match_palette(True)
if best and d <= 30.0:
    sys.stdout.write(best)
    sys.exit(0)
best, _ = match_palette(False)
if best:
    sys.stdout.write(best)
PYEOF
        return 0
    fi
    read -r ah ac <<<"$(hue_chroma "$accent")"
    awk -v c="$ac" 'BEGIN{exit !(c < 12)}' && { printf 'grey'; return 0; }
    if [[ ${GTK_THEME,,} == catppuccin* ]]; then
        best=$(_catppuccin_match "$places" "$ah" "$(catppuccin_flavor_for_mode)" || true)
        [[ -n $best ]] && { printf '%s' "$best"; return 0; }
    fi
    read -r best d <<<"$(_folder_palette_match "$places" "$ah" true)"
    if [[ -n $best ]] && awk -v d="$d" 'BEGIN{exit !(d <= 30)}'; then
        printf '%s' "$best"; return 0
    fi
    read -r best d <<<"$(_folder_palette_match "$places" "$ah" false)"
    [[ -n $best ]] && printf '%s' "$best"
}

FOLDER_OVERLAY_CHANGED=false
build_folder_overlay() {
    local base=$1 color=$2 out=$3 places size target name src build previous
    local desired_signature old_signature="" theme_name=${3##*/}
    desired_signature="$(basename "$base"):$color"
    if [[ -f $out/index.theme ]]; then
        old_signature=$(sed -n 's/^X-DmsThemeSync-Signature=//p' "$out/index.theme" | head -n1)
    fi
    FOLDER_OVERLAY_CHANGED=false
    [[ $old_signature == "$desired_signature" ]] || FOLDER_OVERLAY_CHANGED=true
    if ! $FOLDER_OVERLAY_CHANGED && [[ -d $out ]] && \
        ! find "$out" -xtype l -print -quit 2>/dev/null | grep -q .; then
        return 0
    fi
    mkdir -p "$(dirname "$out")"
    build=$(mktemp -d "$(dirname "$out")/.${theme_name}.tmp.XXXXXX") || return 1
    local -a dirs=()
    if command -v python3 >/dev/null 2>&1; then
        if ! python3 - "$base" "$color" "$build" "$theme_name" "$desired_signature" <<'PYEOF'
import os, sys

base, color, build, theme_name, desired_signature = sys.argv[1:6]
dirs = []
try:
    size_entries = sorted(os.listdir(base))
except OSError:
    sys.exit(1)

for size in size_entries:
    places = os.path.join(base, size, "places")
    if not os.path.isdir(places):
        continue
    out_places = os.path.join(build, size, "places")
    made = False
    try:
        files = sorted(os.listdir(places))
    except OSError:
        continue
    created = set()
    for fn in files:
        if not fn.endswith(".svg"):
            continue
        stem = fn[:-4]
        target = None
        for prefix in ("folder", "user"):
            exact = f"{prefix}-{color}"
            dash = f"{prefix}-{color}-"
            if stem == exact:
                target = prefix
                break
            if stem.startswith(dash):
                target = f"{prefix}-{stem[len(dash):]}"
                break
        if target is None:
            continue
        src = os.path.join(places, fn)
        if not os.path.exists(src):
            continue
        if not made:
            os.makedirs(out_places, exist_ok=True)
            made = True
        dest = os.path.join(out_places, target + ".svg")
        if os.path.lexists(dest):
            os.unlink(dest)
        os.symlink(src, dest)
        created.add(target + ".svg")

    if made:
        for fn in files:
            src = os.path.join(places, fn)
            if not os.path.islink(src):
                continue
            try:
                link_target = os.readlink(src)
            except OSError:
                continue
            if "/" in link_target:
                continue
            if not (link_target.startswith("folder") or link_target.startswith("user")):
                continue
            if link_target not in created:
                continue
            dest = os.path.join(out_places, fn)
            if os.path.lexists(dest):
                os.unlink(dest)
            os.symlink(link_target, dest)
        dirs.append(f"{size}/places")

if not dirs:
    sys.exit(1)

lines = [
    "[Icon Theme]",
    f"Name={theme_name}",
    "Comment=Folder accent overlay generated by dms-theme-sync",
    f"X-DmsThemeSync-Signature={desired_signature}",
    f"Inherits={os.path.basename(base)},hicolor",
    f"Directories={','.join(dirs)}",
    "",
]
for d in dirs:
    sz = d.split("/", 1)[0]
    scale = "1"
    if "@" in sz and sz.endswith("x"):
        sz_part, scale_part = sz.rsplit("@", 1)
        scale = scale_part[:-1]
        sz = sz_part
    px = sz.split("x", 1)[0]
    lines.extend([f"[{d}]", f"Size={px}", f"Scale={scale}", "Context=Places", "Type=Fixed", ""])

with open(os.path.join(build, "index.theme"), "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
PYEOF
        then
            rm -rf "$build"
            return 1
        fi
    else
        while IFS= read -r places; do
            size=$(basename "$(dirname "$places")")
            local made=false
            for prefix in folder user; do
                for src in "$places/$prefix-$color"{-*,}.svg; do
                    [[ -e $src ]] || continue
                    name=$(basename "$src" .svg)
                    if [[ $name == "$prefix-$color" ]]; then target=$prefix
                    else target=${name/$prefix-$color-/$prefix-}; fi
                    mkdir -p "$build/$size/places"
                    ln -sfn "$src" "$build/$size/places/$target.svg"
                    made=true
                done
            done
            if $made; then
                local alias_src alias_name alias_target
                while IFS= read -r alias_src; do
                    alias_name=$(basename "$alias_src")
                    alias_target=$(readlink "$alias_src")
                    [[ $alias_target == */* ]] && continue
                    [[ -e $build/$size/places/$alias_target ]] || continue
                    ln -sfn "$alias_target" "$build/$size/places/$alias_name"
                done < <(find "$places/" -maxdepth 1 -type l \
                            \( -lname 'folder*' -o -lname 'user*' \) 2>/dev/null)
            fi
            $made && dirs+=("$size/places")
        done < <(find -L "$base" -mindepth 2 -maxdepth 2 -type d -name places | sort)
        (( ${#dirs[@]} )) || { rm -rf "$build"; return 1; }

        {
            printf '[Icon Theme]\nName=%s\n' "$theme_name"
            printf 'Comment=Folder accent overlay generated by dms-theme-sync\n'
            printf 'X-DmsThemeSync-Signature=%s\n' "$desired_signature"
            printf 'Inherits=%s,hicolor\n' "$(basename "$base")"
            printf 'Directories=%s\n\n' "$(IFS=,; printf '%s' "${dirs[*]}")"
            local d sz scale
            for d in "${dirs[@]}"; do
                sz=${d%%/*}; scale=1
                case "$sz" in *@*x) scale=${sz##*@}; scale=${scale%x}; sz=${sz%@*};; esac
                printf '[%s]\nSize=%s\nScale=%s\nContext=Places\nType=Fixed\n\n' "$d" "${sz%%x*}" "$scale"
            done
        } > "$build/index.theme"
    fi

    # mktemp -d creates 0700 directories; grant 0755 so Flatpaks and sandboxed
    # icon consumers under the session can traverse the overlay cleanly.
    chmod 755 "$build"

    # Do not expose a half-built active theme. KDE can re-read icon metadata at
    # any moment, especially when the QML side broadcasts iconChanged. Modern
    # coreutils can exchange two directories with one renameat2 operation; the
    # fallback keeps the previous tree available for rollback on older systems.
    if [[ -e $out ]]; then
        if mv --help 2>&1 | grep -q -- '--exchange'; then
            if ! mv --exchange --no-copy -T -- "$build" "$out"; then
                rm -rf "$build"
                return 1
            fi
            rm -rf "$build" # after the exchange, this is the previous tree
        else
            previous="${out}.previous.$$"
            if ! mv -- "$out" "$previous"; then
                rm -rf "$build"
                return 1
            fi
            if mv -- "$build" "$out"; then
                rm -rf "$previous"
            else
                mv -- "$previous" "$out" || true
                rm -rf "$build"
                return 1
            fi
        fi
    elif ! mv -- "$build" "$out"; then
        rm -rf "$build"
        return 1
    fi
    if [[ $NO_RUNTIME != true ]] && command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -f -t "$out" 2>/dev/null || true
    fi
}

icons_home="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
# Dux owns the icon theme. Once the overlay is applied, SettingsData.iconTheme
# *is* the overlay, so the base to derive from must be remembered by the plugin
# and passed in; deriving it by stripping the suffix would break the moment the
# user renames anything.
folder_base=${FOLDER_BASE_THEME:-$ICON_THEME}
[[ $folder_base == *"$OVERLAY_SUFFIX" ]] && folder_base=${folder_base%"$OVERLAY_SUFFIX"}
overlay_dir="$icons_home/${folder_base}${OVERLAY_SUFFIX}"

# The overlay's name must stay ${folder_base}${OVERLAY_SUFFIX}: the QML side
# recomputes that exact name to hand to Dux, and renaming per mode would strand
# the icon-theme setting on every light/dark flip. The *content* is a different
# matter — a light base's monochrome action icons (#444444 in Papirus) vanish
# against a dark palette — so the symlinks and Inherits= derive from the mode's
# variant of the base whenever one is installed.
folder_source=$folder_base
if [[ $MODE == dark ]]; then
    for candidate in "${folder_base%-Light}-Dark" "${folder_base%-light}-dark"; do
        [[ $candidate != "$folder_base" ]] || continue
        icon_theme_dir "$candidate" >/dev/null && { folder_source=$candidate; break; }
    done
else
    for candidate in "${folder_base%-Dark}" "${folder_base%-dark}"; do
        [[ $candidate != "$folder_base" ]] || continue
        icon_theme_dir "$candidate" >/dev/null && { folder_source=$candidate; break; }
    done
fi

# Sweep overlays left behind by a previous base theme. Without this, switching
# Papirus-Dark -> Tela strands `Papirus-Dark-DankFolders` in the theme picker.
# Also collect the staging and rollback directories the atomic overlay swap
# leaves behind if the process dies between mkdir and the final rename.
if ! $DRY_RUN; then
    for stale in "$icons_home"/*"$OVERLAY_SUFFIX"; do
        # A different pack may still be the inactive mode's canonical choice.
        [[ ${stale##*/} == "$KEEP_FOLDER_OVERLAY" ]] && continue
        [[ -d $stale && $stale != "$overlay_dir" ]] && rm -rf "$stale"
    done
    for stale in "$icons_home"/.*"$OVERLAY_SUFFIX".tmp.* \
                 "$icons_home"/*"$OVERLAY_SUFFIX".previous.*; do
        [[ -d $stale ]] && rm -rf "$stale"
    done
fi

# Dux updates Theme.* in QML before its asynchronous matugen export finishes
# writing dank-colors.css, DankMatugen*.colors, and niri/dms/colors.kdl on disk.
# Wait briefly when the live primary colour from --kvantum-colors has not landed
# in those files yet, so folder/cursor accents, DankUniform.colors, qt6ct.conf,
# kdeglobals, and the Niri border override all consume the fresh palette in one pass.
wait_for_dms_matugen_export() {
    [[ $DRY_RUN == true || $NO_RUNTIME == true || $APPLY_MATUGEN_COLORS != true ]] && return 0
    local kv_primary want_rgb scheme_mode css_file got_css got_scheme got_niri check_niri=false i
    kv_primary=$(printf '%s' "$KV_COLORS" | tr ';' '\n' | sed -n 's/^primary=//p' | head -n 1)
    [[ $kv_primary =~ ^#[0-9a-fA-F]{6}$ ]] || return 0
    want_rgb=$(printf '%d,%d,%d' \
        "0x${kv_primary:1:2}" "0x${kv_primary:3:2}" "0x${kv_primary:5:2}")
    scheme_mode="$XDG_DATA_HOME/color-schemes/DankMatugenDark.colors"
    [[ $MODE == light ]] && scheme_mode="$XDG_DATA_HOME/color-schemes/DankMatugenLight.colors"
    [[ -f $scheme_mode ]] || scheme_mode="$XDG_DATA_HOME/color-schemes/DankMatugen.colors"
    css_file="$XDG_CONFIG_HOME/gtk-4.0/dank-colors.css"
    if [[ $COMPOSITOR == niri && $NIRI_BORDER_MODE != off && -f $NIRI_DIR/dms/colors.kdl ]]; then
        check_niri=true
    fi

    for (( i = 0; i < 16; i++ )); do
        got_css=$(grep -m1 -oE '@define-color accent_bg_color #[0-9a-fA-F]{6}' "$css_file" 2>/dev/null \
            | grep -oE '#[0-9a-fA-F]{6}' || true)
        got_scheme=$(grep -m1 '^DecorationFocus=' "$scheme_mode" 2>/dev/null | cut -d= -f2 || true)
        got_niri=""
        $check_niri && got_niri=$(niri_dms_active_color border || true)
        if [[ ( -z $got_css || ${got_css,,} == "${kv_primary,,}" ) && \
              ( -z $got_scheme || $got_scheme == "$want_rgb" ) && \
              ( -z $got_niri || ${got_niri,,} == "${kv_primary,,}" ) ]]; then
            return 0
        fi
        sleep 0.15
    done
}
wait_for_dms_matugen_export

if [[ $APPLY_MATUGEN_COLORS == true ]] && { [[ $APP_SURFACE_TINT != dux ]] || [[ $APP_SURFACE_DEPTH != dux && $MODE == dark ]]; }; then
    APP_SURFACES_ACTIVE=true
    compute_app_surfaces
    log "app-surfaces: depth=$APP_SURFACE_DEPTH tint=$APP_SURFACE_TINT mode=$MODE view=$APP_SURF_VIEW window=$APP_SURF_WINDOW sidebar=$APP_SURF_SIDEBAR card=$APP_SURF_CARD"
fi

resolve_matugen_accent() {
    local css_accent kv_primary
    css_accent=$(grep -m1 -oE '@define-color accent_bg_color #[0-9a-fA-F]{6}' \
        "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0/dank-colors.css" 2>/dev/null \
        | grep -oE '#[0-9a-fA-F]{6}' || true)
    kv_primary=$(printf '%s' "$KV_COLORS" | tr ';' '\n' | sed -n 's/^primary=//p' | head -n 1)
    if [[ $NO_RUNTIME != true && $kv_primary =~ ^#[0-9a-fA-F]{6}$ ]]; then
        printf '%s' "$kv_primary"
    elif [[ -n $css_accent ]]; then
        printf '%s' "$css_accent"
    elif [[ $kv_primary =~ ^#[0-9a-fA-F]{6}$ ]]; then
        printf '%s' "$kv_primary"
    fi
}

# Dux may retire a staged generation while this process waits for Matugen.
# Never point applications at the generator name or a vanished generation.
if [[ $ICON_THEME == dux-icons || $ICON_THEME =~ -dms-[0-9a-f]{8}$ ]]; then
    generated_dir=$(icon_theme_dir "$ICON_THEME" || true)
    if [[ $ICON_THEME == dux-icons || -z $generated_dir || ! -f $generated_dir/index.theme ]]; then
        log "icon-theme: waiting for Dux generation; preserving application icons"
        ICON_THEME=""
    fi
fi

QT_ICON_THEME=$ICON_THEME
FOLDER_OVERLAY_SIG=""
if [[ $SYNC_FOLDER_COLOR == true && -n $folder_base ]]; then
    base_dir=$(icon_theme_dir "$folder_source" || true)
    places_dir="$base_dir/64x64/places"
    accent=$(resolve_matugen_accent)

    if [[ -z $base_dir || ! -d $places_dir ]]; then
        log "folder-color: '$folder_source' has no Places icons; skipping"
    elif [[ -z $accent ]]; then
        log "folder-color: no Matugen accent found; skipping"
    else
        color=$(nearest_folder_color "$places_dir" "$accent" || true)
        if [[ -z $color ]]; then
            log "folder-color: no folder colour matches accent $accent; skipping"
        elif $DRY_RUN; then
            log "DRY-RUN: build overlay $overlay_dir (accent $accent -> $color)"
        elif build_folder_overlay "$base_dir" "$color" "$overlay_dir"; then
            if [[ $folder_source != "$folder_base" ]]; then
                log "folder-color: deriving from $folder_source ($MODE-mode variant of $folder_base)"
            fi
            FOLDER_OVERLAY_SIG="${folder_source}:${color}"
            # Maintain a hidden colour-tagged alias symlink in ~/.local/share/icons
            # (.Papirus-Dark-DankFolders-<color> -> Papirus-Dark-DankFolders) for
            # qt5ct/qt6ct. Krusader's custom IconEngine caches rendered folder
            # pixmaps in a static QCache keyed without palette/colour and only
            # clears that cache when QIcon::themeName() changes to a new string;
            # Qt's own QIconLoader does the same. Because the alias starts with a
            # dot, icon theme pickers (and Dux's drift check) ignore it while Qt
            # resolves icons through the symlink and busts its cache on every
            # accent change.
            qt_icon_alias=".${overlay_dir##*/}-${color}"
            ln -sfn "${overlay_dir##*/}" "$icons_home/$qt_icon_alias"
            # Keep previous colour-tagged aliases pointed at the newly swapped
            # overlay while qt5ct/qt6ct's 3-second ThemeChange timer is pending.
            # Deleting them immediately breaks KIconLoader.iconChanged for
            # processes still holding the previous QIcon::themeName() (logging
            # "Icon theme ... not found" and leaving Qt6 apps like Dux Files
            # painting stale cached folders when iconThemeRevision advances).
            # reload-application-theme.sh sweeps stale aliases after the window.
            for stale_alias in "$icons_home/."*"$OVERLAY_SUFFIX"-*; do
                [[ -L $stale_alias && ${stale_alias##*/} != "$qt_icon_alias" ]] || continue
                ln -sfn "${overlay_dir##*/}" "$stale_alias"
            done
            if [[ $ICON_THEME == "${overlay_dir##*/}" || $ICON_THEME == "$folder_base" ]]; then
                QT_ICON_THEME=$qt_icon_alias
            fi
            # The overlay is a derived asset, not a decision. We build it and
            # name it; Dux decides whether it becomes the icon theme, so its own
            # drift check (checkIconThemeDrift) never sees a stranger in
            # gsettings and never falls back to "System Default".
            log "folder-color: accent $accent -> $color (overlay ${overlay_dir##*/})"
            if $FOLDER_OVERLAY_CHANGED; then
                # The overlay keeps one stable theme name across light/dark
                # modes. KDE applications therefore cannot infer that its
                # Inherits= chain changed and keep their old KIconLoader
                # pixmaps until restart. The QML side turns this marker into
                # KDE's process-wide iconChanged notification after Dux has
                # reconciled the authoritative theme setting.
                log "ICON_THEME_RELOAD_REQUIRED:${overlay_dir##*/}"
            fi
        else
            log "folder-color: overlay build failed; keeping $folder_base"
        fi
    fi
elif [[ $SYNC_FOLDER_COLOR != true ]] && ! $DRY_RUN; then
    for stale_alias in "$icons_home/."*"$OVERLAY_SUFFIX"-*; do
        [[ -L $stale_alias ]] && rm -f "$stale_alias"
    done
    if [[ -d $overlay_dir && ${overlay_dir##*/} != "$KEEP_FOLDER_OVERLAY" ]]; then
        rm -rf "$overlay_dir"   # toggle turned off: leave no orphan theme behind
        log "ICON_THEME_RELOAD_REQUIRED:${overlay_dir##*/}"
    fi
fi

# Dux 2.1 records the pre-Dux GSettings icon theme in
# ~/.config/gtk-3.0/icon-theme.dms-backup and restores it when the user picks
# "System Default". If that backup captured a transient *-DankFolders overlay,
# strip the suffix so restoring "System Default" after disabling folder accent
# sync always lands on the real base theme rather than a deleted directory.
dms_icon_backup="$XDG_CONFIG_HOME/gtk-3.0/icon-theme.dms-backup"
if [[ -f $dms_icon_backup ]] && ! $DRY_RUN; then
    backup_icon_val=$(tr -d '\r\n' < "$dms_icon_backup" 2>/dev/null || true)
    if [[ $backup_icon_val == *"$OVERLAY_SUFFIX" ]]; then
        printf '%s' "${backup_icon_val%"$OVERLAY_SUFFIX"}" > "$dms_icon_backup"
        log "folder-color: stripped $OVERLAY_SUFFIX from $dms_icon_backup"
    fi
fi

# --- Cursor accent variant ----------------------------------------------------
#
# material-bibata-cursor (github.com/SakibShahariar/material-bibata-cursor)
# builds Bibata cursor packs named Bibata-Material-<Name>, each recoloured
# around one Material accent. Like the folder overlay, the helper only
# *chooses*: it maps the Matugen accent onto the nearest installed variant by
# CIE hue and reports the choice. Dux owns the cursor setting — the QML side
# turns the report into SettingsData.setCursorTheme(), and the resulting apply
# propagates the new name to every surface the plugin already writes.
#
# The palette below mirrors the project's themes.json (key: primary accent).
# Variants installed but absent here are ignored; variants listed but not
# installed are never chosen. Only the neutral rows (chroma < 12) may satisfy
# a neutral accent, so a grey wallpaper never lands on Teal by hue accident.
MATERIAL_CURSOR_PREFIX="Bibata-Material-"
material_cursor_palette() {
    cat <<'EOF'
Ice-Blue #a8cbe2
Sky-Blue #8dcdff
Deep-Blue #00b4d8
Soft-Blue #b2c5ff
Mint #65dac4
Seafoam #85dfcf
Teal #008080
Peach #ffb59a
Apricot #ffc9a8
Sunset #ffb785
Blush #ffb4a8
Salmon #fa8072
Pink-Pastel #ffb0cb
Pink-Rose #ffbade
Lilac #ccbeff
Violet #b2c5ff
Sage #c7f69a
Lime #d5f6b8
Moss #98971a
Sand #d7c4b6
Beige #f5e6ca
Brown #965d34
Cloud #abb2bf
Grey #c7ccd6
Slate #708090
Noir #454545
Midnight #232b1e
Charcoal #36454f
EOF
}

cursor_theme_dir() {
    local dir
    dir=$(icon_theme_dir "$1") || return 1
    [[ -d $dir/cursors ]] || return 1
    printf '%s' "$dir"
}

nearest_material_cursor() {
    local accent=$1 ah ac name hex h c d best="" bestd=999 bestc=-1
    read -r ah ac <<<"$(hue_chroma "$accent")"
    if awk -v c="$ac" 'BEGIN{exit !(c < 12)}'; then
        for name in Grey Slate Cloud Noir Charcoal Midnight; do
            cursor_theme_dir "$MATERIAL_CURSOR_PREFIX$name" >/dev/null \
                && { printf '%s%s' "$MATERIAL_CURSOR_PREFIX" "$name"; return 0; }
        done
        return 1
    fi
    while read -r name hex; do
        [[ -n $name ]] || continue
        cursor_theme_dir "$MATERIAL_CURSOR_PREFIX$name" >/dev/null || continue
        read -r h c <<<"$(hue_chroma "$hex")"
        awk -v c="$c" 'BEGIN{exit !(c < 12)}' && continue
        d=$(awk -v a="$ah" -v b="$h" 'BEGIN{d=(b-a+180)%360-180; if(d<0)d=-d; print d}')
        # Hue decides; on a near-tie prefer the more chromatic variant, the same
        # trade the folder overlay makes for amber accents.
        if awk -v d="$d" -v bd="$bestd" -v c="$c" -v bc="$bestc" \
            'BEGIN{exit !(d < bd-5 || (d <= bd+5 && c > bc))}'; then
            best=$name; bestd=$d; bestc=$c
        fi
    done < <(material_cursor_palette)
    [[ -n $best ]] && printf '%s%s' "$MATERIAL_CURSOR_PREFIX" "$best"
}

if [[ $SYNC_CURSOR_COLOR == true ]]; then
    cursor_accent=$(resolve_matugen_accent)
    if [[ -z $cursor_accent ]]; then
        log "cursor-color: no Matugen accent found; skipping"
    elif cursor_variant=$(nearest_material_cursor "$cursor_accent"); then
        log "cursor-color: accent $cursor_accent -> $cursor_variant"
    else
        log "cursor-color: no recognized ${MATERIAL_CURSOR_PREFIX}* cursor variants installed; skipping (build them with material-bibata-cursor)"
    fi
fi

# Commit a generated file without replacing a user-managed symbolic link.
# Dotfile managers such as GNU Stow and lnk deliberately place links at the
# paths applications read.  A plain `mv staged destination` unlinks that entry
# and silently turns it into a regular file.  Resolve the final target instead,
# write atomically beside it, and leave every link in the chain intact.
commit_staged_file() {
    local staged=$1 destination=$2 target target_dir target_tmp

    if [[ ! -L $destination ]]; then
        mv -f -- "$staged" "$destination"
        return
    fi

    target=$(realpath -m -- "$destination" 2>/dev/null) || {
        log "symlink: could not resolve $destination; preserving it unchanged"
        rm -f -- "$staged"
        return 1
    }
    case "$target" in
        "$HOME"/*|"$XDG_CONFIG_HOME"/*|"$XDG_DATA_HOME"/*) ;;
        *)
            log "symlink: target is outside user-managed roots for $destination -> $(readlink "$destination"); preserving it unchanged"
            rm -f -- "$staged"
            return 1
            ;;
    esac
    target_dir=$(dirname "$target")
    if [[ ! -d $target_dir || ! -w $target_dir ]]; then
        log "symlink: target directory is not writable for $destination -> $(readlink "$destination"); preserving it unchanged"
        rm -f -- "$staged"
        return 1
    fi
    if [[ -e $target && ! -w $target ]]; then
        log "symlink: target is not writable for $destination -> $(readlink "$destination"); preserving it unchanged"
        rm -f -- "$staged"
        return 1
    fi

    target_tmp="$target_dir/.${target##*/}.dms-theme-sync.$$"
    if ! cp -- "$staged" "$target_tmp"; then
        log "symlink: could not stage the target for $destination; preserving it unchanged"
        rm -f -- "$staged" "$target_tmp"
        return 1
    fi
    [[ ! -e $target ]] || chmod --reference="$target" "$target_tmp" 2>/dev/null || true
    if ! mv -f -- "$target_tmp" "$target"; then
        log "symlink: could not update the target for $destination; preserving it unchanged"
        rm -f -- "$staged" "$target_tmp"
        return 1
    fi
    rm -f -- "$staged"
}

update_ini() {
    local file=$1 section=$2 key=$3 value=$4 dir stage tmp
    dir=$(dirname "$file")
    if $DRY_RUN; then
        log "DRY-RUN: set [$section] $key=$value in $file"
        return
    fi
    # Stage outside $dir first so no-op passes (e.g., cursor reconciliation
    # after folder/palette sync) never churn inotify directory watches such as
    # qt5ct/qt6ct's 3-second QFileSystemWatcher debounce timer.
    stage="${TMPDIR:-/tmp}/dms-ini.$$.$RANDOM"
    awk -v section="$section" -v key="$key" -v value="$value" '
        BEGIN { in_section=0; section_seen=0; key_written=0 }
        $0 == "[" section "]" {
            in_section=1; section_seen=1; print; next
        }
        /^\[[^]]+\]$/ {
            if (in_section && !key_written) { print key "=" value; key_written=1 }
            in_section=0; print; next
        }
        in_section && index($0, key "=") == 1 {
            if (!key_written) { print key "=" value; key_written=1 }
            next
        }
        { print }
        END {
            if (!section_seen) { print "[" section "]"; print key "=" value }
            else if (in_section && !key_written) print key "=" value
        }
    ' "$file" 2>/dev/null > "$stage" || {
        printf '[%s]\n%s=%s\n' "$section" "$key" "$value" > "$stage"
    }
    if [[ -f $file ]] && cmp -s -- "$stage" "$file"; then
        rm -f -- "$stage"
        return 0
    fi
    mkdir -p "$dir"
    tmp="$file.tmp.$$"
    cp -f -- "$stage" "$tmp" && rm -f -- "$stage" || {
        rm -f -- "$stage" "$tmp"
        return 1
    }
    commit_staged_file "$tmp" "$file"
}

read_ini_value() {
    local file=$1 section=$2 key=$3
    [[ -f $file ]] || return 1
    awk -v section="$section" -v key="$key" '
        $0 == "[" section "]" { in_section=1; next }
        /^\[[^]]+\]$/ { in_section=0 }
        in_section && index($0, key "=") == 1 {
            print substr($0, length(key) + 2)
            exit
        }
    ' "$file"
}

update_equals_key() {
    local file=$1 key=$2 value=$3 dir tmp
    dir=$(dirname "$file")
    if $DRY_RUN; then
        log "DRY-RUN: set $key=$value in $file"
        return
    fi
    mkdir -p "$dir"
    tmp="$file.tmp.$$"
    awk -v key="$key" -v value="$value" '
        BEGIN { written=0 }
        $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
            if (!written) { print key "=" value; written=1 }
            next
        }
        { print }
        END { if (!written) print key "=" value }
    ' "$file" 2>/dev/null > "$tmp" || printf '%s=%s\n' "$key" "$value" > "$tmp"
    commit_staged_file "$tmp" "$file"
}

update_space_key() {
    local file=$1 key=$2 value=$3 dir tmp
    dir=$(dirname "$file")
    if $DRY_RUN; then
        log "DRY-RUN: set $key $value in $file"
        return
    fi
    mkdir -p "$dir"
    tmp="$file.tmp.$$"
    awk -v key="$key" -v value="$value" '
        BEGIN { written=0 }
        index($0, key " ") == 1 {
            if (!written) { print key " " value; written=1 }
            next
        }
        { print }
        END { if (!written) print key " " value }
    ' "$file" 2>/dev/null > "$tmp" || printf '%s %s\n' "$key" "$value" > "$tmp"
    commit_staged_file "$tmp" "$file"
}

set_gsetting_string() {
    local schema=$1 key=$2 value=$3 escaped
    # The Dux 2.2 portal owns this key, including drift recovery. A stale
    # helper must not write the previous profile's pick back over it.
    [[ $PORTAL_ICONS == true && $key == icon-theme ]] && return 0
    [[ -n $value ]] || return
    [[ $NO_RUNTIME == true ]] && return
    command -v gsettings >/dev/null 2>&1 || return
    gsettings writable "$schema" "$key" 2>/dev/null | grep -qx true || return
    escaped=${value//\'/\\\'}
    run gsettings set "$schema" "$key" "'$escaped'" || true
}

set_gsetting_int() {
    local schema=$1 key=$2 value=$3
    [[ $NO_RUNTIME == true ]] && return
    command -v gsettings >/dev/null 2>&1 || return
    gsettings writable "$schema" "$key" 2>/dev/null | grep -qx true || return
    run gsettings set "$schema" "$key" "$value" || true
}

set_gsetting_bool() {
    local schema=$1 key=$2 value=$3
    [[ $NO_RUNTIME == true ]] && return
    command -v gsettings >/dev/null 2>&1 || return
    gsettings writable "$schema" "$key" 2>/dev/null | grep -qx true || return
    run gsettings set "$schema" "$key" "$value" || true
}

for gtk_version in 3.0 4.0; do
    gtk_settings="$XDG_CONFIG_HOME/gtk-$gtk_version/settings.ini"
    [[ -n $GTK_THEME ]] && update_ini "$gtk_settings" Settings gtk-theme-name "$GTK_THEME"
    [[ -n $ICON_THEME ]] && update_ini "$gtk_settings" Settings gtk-icon-theme-name "$ICON_THEME"
    [[ -n $CURSOR_THEME ]] && update_ini "$gtk_settings" Settings gtk-cursor-theme-name "$CURSOR_THEME"
    update_ini "$gtk_settings" Settings gtk-cursor-theme-size "$CURSOR_SIZE"
    update_ini "$gtk_settings" Settings gtk-font-name "$FONT $FONT_SIZE"
    update_ini "$gtk_settings" Settings gtk-application-prefer-dark-theme "$([[ $MODE == dark ]] && printf true || printf false)"
done

ensure_matugen_css_import() {
    local gtk_dir=$1 colors_file css_file tmp
    colors_file="$gtk_dir/dank-colors.css"
    css_file="$gtk_dir/gtk.css"
    [[ -f $colors_file ]] || return
    if $DRY_RUN; then
        log "DRY-RUN: ensure Matugen import in $css_file"
        return
    fi
    mkdir -p "$gtk_dir"
    if [[ -L $css_file && $css_file -ef $colors_file ]]; then
        # Dux links GTK3's user stylesheet directly to its generated Matugen
        # palette. Writing an import through that link would replace the palette
        # with a self-import, so preserve the link and its content.
        return
    fi
    if [[ -f $css_file ]] && grep -Fq '@import url("dank-colors.css");' "$css_file"; then
        # GTK 3 and 4 load the user CSS into a process-local provider once;
        # neither monitors this file. The import is already correct for newly
        # launched applications, and touching it would not reload running ones.
        return
    fi

    tmp="$css_file.tmp.$$"
    if [[ -f $css_file ]] && grep -q 'Generated with Matugen' "$css_file"; then
        printf '@import url("dank-colors.css");\n' > "$tmp"
    elif [[ -s $css_file ]]; then
        printf '@import url("dank-colors.css");\n' > "$tmp"
        cat "$css_file" >> "$tmp"
    else
        printf '@import url("dank-colors.css");\n' > "$tmp"
    fi
    commit_staged_file "$tmp" "$css_file"
}

sync_gtk_surface_css() {
    local gtk_dir=$1 colors_file css_file surf_file tmp
    colors_file="$gtk_dir/dank-colors.css"
    css_file="$gtk_dir/gtk.css"
    surf_file="$gtk_dir/dms-theme-sync-surfaces.css"

    if [[ $APPLY_MATUGEN_COLORS != true || $APP_SURFACES_ACTIVE != true ]]; then
        if $DRY_RUN; then
            [[ -f $surf_file ]] && log "DRY-RUN: remove $surf_file"
            return
        fi
        if [[ -f $css_file ]] && ! [[ -L $css_file && $css_file -ef $colors_file ]] \
           && grep -Fq '@import url("dms-theme-sync-surfaces.css");' "$css_file"; then
            tmp="$css_file.tmp.$$"
            grep -Fv '@import url("dms-theme-sync-surfaces.css");' "$css_file" > "$tmp"
            commit_staged_file "$tmp" "$css_file"
        fi
        rm -f "$surf_file"
        return
    fi

    if $DRY_RUN; then
        log "DRY-RUN: write $surf_file and ensure import in $css_file"
        return
    fi
    if [[ -L $css_file && $css_file -ef $colors_file ]]; then
        log "gtk: cannot import dms-theme-sync-surfaces.css because $css_file links directly to $colors_file"
        return
    fi

    mkdir -p "$gtk_dir"
    tmp="$surf_file.tmp.$$"
    cat > "$tmp" <<EOF
/* AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT */
@define-color view_bg_color $APP_SURF_VIEW;
@define-color window_bg_color $APP_SURF_WINDOW;
@define-color headerbar_bg_color $APP_SURF_WINDOW;
@define-color dialog_bg_color $APP_SURF_WINDOW;
@define-color secondary_sidebar_bg_color $APP_SURF_WINDOW;
@define-color sidebar_bg_color $APP_SURF_SIDEBAR;
@define-color card_bg_color $APP_SURF_CARD;
@define-color overview_bg_color $APP_SURF_SIDEBAR;
@define-color popover_bg_color $APP_SURF_SIDEBAR;
@define-color headerbar_backdrop_color @window_bg_color;
@define-color sidebar_backdrop_color @sidebar_bg_color;
@define-color theme_unfocused_bg_color @window_bg_color;
@define-color theme_unfocused_base_color @view_bg_color;
EOF
    if [[ ! -f $surf_file ]] || ! cmp -s "$tmp" "$surf_file"; then
        commit_staged_file "$tmp" "$surf_file"
    else
        rm -f "$tmp"
    fi

    tmp="$css_file.tmp.$$"
    if [[ -f $css_file ]] && grep -Fq 'dank-colors.css' "$css_file"; then
        awk '
            index($0, "dms-theme-sync-surfaces.css") > 0 { next }
            {
                print
                if (!inserted && index($0, "dank-colors.css") > 0) {
                    print "@import url(\"dms-theme-sync-surfaces.css\");"
                    inserted = 1
                }
            }
        ' "$css_file" > "$tmp"
    elif [[ -s $css_file ]]; then
        printf '@import url("dms-theme-sync-surfaces.css");\n' > "$tmp"
        grep -Fv 'dms-theme-sync-surfaces.css' "$css_file" >> "$tmp" || true
    else
        printf '@import url("dms-theme-sync-surfaces.css");\n' > "$tmp"
    fi
    if [[ ! -f $css_file ]] || ! cmp -s "$tmp" "$css_file"; then
        commit_staged_file "$tmp" "$css_file"
    else
        rm -f "$tmp"
    fi
}

if [[ $APPLY_MATUGEN_COLORS == true ]]; then
    ensure_matugen_css_import "$XDG_CONFIG_HOME/gtk-3.0"
    ensure_matugen_css_import "$XDG_CONFIG_HOME/gtk-4.0"
fi
sync_gtk_surface_css "$XDG_CONFIG_HOME/gtk-3.0"
sync_gtk_surface_css "$XDG_CONFIG_HOME/gtk-4.0"

GTK2_RC="$HOME/.gtkrc-2.0"
[[ -n $GTK_THEME ]] && update_equals_key "$GTK2_RC" gtk-theme-name "\"$GTK_THEME\""
[[ -n $ICON_THEME ]] && update_equals_key "$GTK2_RC" gtk-icon-theme-name "\"$ICON_THEME\""
[[ -n $CURSOR_THEME ]] && update_equals_key "$GTK2_RC" gtk-cursor-theme-name "\"$CURSOR_THEME\""
update_equals_key "$GTK2_RC" gtk-cursor-theme-size "$CURSOR_SIZE"
update_equals_key "$GTK2_RC" gtk-font-name "\"$FONT $FONT_SIZE\""

set_gsetting_string org.gnome.desktop.interface gtk-theme "$GTK_THEME"
set_gsetting_string org.gnome.desktop.interface icon-theme "$ICON_THEME"
set_gsetting_string org.gnome.desktop.interface cursor-theme "$CURSOR_THEME"
set_gsetting_int org.gnome.desktop.interface cursor-size "$CURSOR_SIZE"
set_gsetting_string org.gnome.desktop.interface font-name "$FONT $FONT_SIZE"
set_gsetting_string org.gnome.desktop.interface document-font-name "$DOCUMENT_FONT $DOCUMENT_SIZE"
set_gsetting_string org.gnome.desktop.interface monospace-font-name "$MONO_FONT $MONO_SIZE"
set_gsetting_string org.gnome.desktop.wm.preferences titlebar-font "$FONT Bold $FONT_SIZE"
set_gsetting_string org.gnome.desktop.interface color-scheme "$([[ $MODE == dark ]] && printf prefer-dark || printf prefer-light)"

# --- Uniform list backgrounds -------------------------------------------------
#
# File managers (Dolphin's details view above all) stripe their lists with
# QPalette::AlternateBase, and there is no Dolphin toggle for it: the colour
# comes from whichever palette source the active route uses. Dux's exported
# scheme keeps [Colors:View] BackgroundAlternate distinct from BackgroundNormal
# by design, so two moves cover its consumers:
#
# 1. A plugin-owned scheme derived from it with the View alternate equalised —
#    same pattern as the -DankFolders overlay: a derived asset, refreshed on
#    every apply, swept when the toggle goes off. kdeglobals and qt6ct point
#    at this one.
# 2. The DankMatugen*.colors files themselves get the same equalisation.
#    KColorSchemeManager pins a scheme PER APP (Settings > Color Scheme writes
#    e.g. ColorScheme=DankMatugen into dolphinrc), and a pinned app reads
#    Dux's file directly — every view it creates from then on (new tab, split
#    pane, new window) captures the striped alternate at construction and
#    keeps it, no matter how uniform kdeglobals is (seen live in Dolphin
#    26.04: fresh tabs striped while old views sat uniform). Patching the
#    regenerated output rather than a template is the Kvantum-render move:
#    Dux rewrites these files on every wallpaper/mode change, and this run —
#    which follows Dux — re-patches them at the same cadence as the
#    kdeglobals refresh. When the toggle goes off there is nothing to restore
#    from; the stripes return with Dux's next regeneration.
DANK_SCHEME="$XDG_DATA_HOME/color-schemes/DankMatugen.colors"
UNIFORM_SCHEME="$XDG_DATA_HOME/color-schemes/DankUniform.colors"
SURFACE_SCHEME="$XDG_DATA_HOME/color-schemes/DankThemeSync.colors"
# v0.8.0 briefly named the derived scheme DankMatugenUniform; sweep it so the
# picker holds one uniform scheme, not two.
LEGACY_UNIFORM_SCHEME="$XDG_DATA_HOME/color-schemes/DankMatugenUniform.colors"

derive_plugin_scheme() {
    local out_file=$1 scheme_id=$2 scheme_label=$3 uniform_flag=$4 surfaces_flag=$5
    [[ -f $DANK_SCHEME_MODE ]] || return 1
    if $DRY_RUN; then
        log "DRY-RUN: derive ${out_file##*/} from ${DANK_SCHEME_MODE##*/} (uniform=$uniform_flag surfaces=$surfaces_flag)"
        return 0
    fi
    local view_rgb="" win_rgb="" side_rgb="" card_rgb=""
    if [[ $surfaces_flag == true ]]; then
        view_rgb=$(hex_to_rgb_csv "$APP_SURF_VIEW")
        win_rgb=$(hex_to_rgb_csv "$APP_SURF_WINDOW")
        side_rgb=$(hex_to_rgb_csv "$APP_SURF_SIDEBAR")
        card_rgb=$(hex_to_rgb_csv "$APP_SURF_CARD")
    fi
    local tmp="$out_file.tmp.$$"
    # Names deliberately do NOT carry the DankMatugen prefix: Dux core's
    # isDMSKDEColorSchemeActive() matches by prefix and then runs
    # plasma-apply-colorscheme with the (non-uniform) DankMatugenDark/Light
    # scheme, stomping custom sections out of kdeglobals until the next
    # plugin apply. With a foreign prefix Dux leaves kdeglobals alone, and the
    # refresh below is its only writer while uniform lists or app surfaces are on.
    awk -v scheme_id="$scheme_id" -v scheme_label="$scheme_label" \
        -v uniform_flag="$uniform_flag" -v surfaces_flag="$surfaces_flag" \
        -v view_rgb="$view_rgb" -v win_rgb="$win_rgb" -v side_rgb="$side_rgb" -v card_rgb="$card_rgb" '
        /^\[/ { section = $0 }
        section == "[Colors:View]" && index($0, "BackgroundNormal=") == 1 { orig_view = substr($0, 18) }
        { lines[++n] = $0 }
        END {
            section = ""
            for (i = 1; i <= n; i++) {
                line = lines[i]
                if (line ~ /^\[/) { section = line; print line; continue }
                if (section == "[General]") {
                    if (index(line, "ColorScheme=") == 1) line = "ColorScheme=" scheme_id
                    else if (index(line, "Name=") == 1) line = "Name=" scheme_label
                }
                if (surfaces_flag == "true" && view_rgb != "") {
                    if (section == "[Colors:View]") {
                        if (index(line, "BackgroundNormal=") == 1) line = "BackgroundNormal=" view_rgb
                        else if (index(line, "BackgroundAlternate=") == 1)
                            line = "BackgroundAlternate=" ((uniform_flag == "true") ? view_rgb : win_rgb)
                    } else if (section == "[Colors:Window]" || section == "[Colors:Header]" || section == "[Colors:Header][Inactive]" || section == "[Colors:Complementary]") {
                        if (index(line, "BackgroundNormal=") == 1) line = "BackgroundNormal=" win_rgb
                        else if (index(line, "BackgroundAlternate=") == 1) line = "BackgroundAlternate=" side_rgb
                    } else if (section == "[Colors:Button]") {
                        if (index(line, "BackgroundNormal=") == 1) line = "BackgroundNormal=" side_rgb
                        else if (index(line, "BackgroundAlternate=") == 1) line = "BackgroundAlternate=" card_rgb
                    } else if (section == "[Colors:Tooltip]") {
                        if (index(line, "BackgroundNormal=") == 1) line = "BackgroundNormal=" card_rgb
                        else if (index(line, "BackgroundAlternate=") == 1) line = "BackgroundAlternate=" side_rgb
                    } else if (section == "[WM]") {
                        if (index(line, "activeBackground=") == 1) line = "activeBackground=" win_rgb
                        else if (index(line, "inactiveBackground=") == 1) line = "inactiveBackground=" view_rgb
                    }
                } else if (uniform_flag == "true" && section == "[Colors:View]") {
                    if (index(line, "BackgroundAlternate=") == 1 && orig_view != "")
                        line = "BackgroundAlternate=" orig_view
                }
                print line
            }
        }
    ' "$DANK_SCHEME_MODE" > "$tmp"
    commit_staged_file "$tmp" "$out_file"
}

# Move 2 above: equalise the View alternate inside Dux's own scheme files, for
# the apps that pin one of them per-app and so never look at DankUniform.
uniform_dms_schemes() {
    local f tmp
    for f in "$XDG_DATA_HOME"/color-schemes/DankMatugen*.colors; do
        [[ -f $f ]] || continue
        if $DRY_RUN; then
            log "DRY-RUN: equalise [Colors:View] alternate in ${f##*/}"
            continue
        fi
        tmp="$f.tmp.$$"
        awk '
            /^\[/ { in_view = ($0 == "[Colors:View]") }
            in_view && index($0, "BackgroundNormal=") == 1 { normal = substr($0, 18) }
            { lines[++n] = $0 }
            END {
                for (i = 1; i <= n; i++) {
                    line = lines[i]
                    if (line ~ /^\[/) in_view = (line == "[Colors:View]")
                    if (in_view && index(line, "BackgroundAlternate=") == 1 && normal != "")
                        line = "BackgroundAlternate=" normal
                    print line
                }
            }
        ' "$f" > "$tmp" && commit_staged_file "$tmp" "$f"
    done
}

# The scheme every Qt/KDE consumer below points at: the plugin-derived scheme
# when uniform list backgrounds or app surface adjustments are active, and Dux's
# own export otherwise.
#
# Dux 2.0 writes a per-mode scheme next to the historical mode-agnostic one.
# Prefer the file that matches the current mode so a stale `.default` section
# cannot leak into kdeglobals; fall back to DankMatugen.colors on older shells.
DANK_SCHEME_MODE="$XDG_DATA_HOME/color-schemes/DankMatugenDark.colors"
[[ $MODE == light ]] && DANK_SCHEME_MODE="$XDG_DATA_HOME/color-schemes/DankMatugenLight.colors"
[[ -f $DANK_SCHEME_MODE ]] || DANK_SCHEME_MODE="$DANK_SCHEME"

SCHEME_SOURCE="$DANK_SCHEME_MODE"
# KDE resolves the scheme by the [General] ColorScheme value, which is
# DankMatugenDark/Light in the per-mode files, not by the file name.
KDE_SCHEME_NAME="DankMatugen"
if [[ -f $SCHEME_SOURCE ]]; then
    scheme_name=$(sed -n 's/^ColorScheme=//p' "$SCHEME_SOURCE" | head -n 1)
    [[ -n $scheme_name ]] && KDE_SCHEME_NAME=$scheme_name
fi
if [[ $UNIFORM_LIST_BG == true && $APPLY_MATUGEN_COLORS == true ]]; then
    uniform_dms_schemes
    if derive_plugin_scheme "$UNIFORM_SCHEME" "DankUniform" "Dank (uniform lists)" true "$APP_SURFACES_ACTIVE"; then
        SCHEME_SOURCE="$UNIFORM_SCHEME"
        KDE_SCHEME_NAME="DankUniform"
    fi
    $DRY_RUN || rm -f "$SURFACE_SCHEME"
elif [[ $APP_SURFACES_ACTIVE == true && $APPLY_MATUGEN_COLORS == true ]]; then
    if derive_plugin_scheme "$SURFACE_SCHEME" "DankThemeSync" "Dank (custom surfaces)" false true; then
        SCHEME_SOURCE="$SURFACE_SCHEME"
        KDE_SCHEME_NAME="DankThemeSync"
    fi
    $DRY_RUN || rm -f "$UNIFORM_SCHEME"
elif ! $DRY_RUN; then
    rm -f "$UNIFORM_SCHEME" "$SURFACE_SCHEME"
fi
$DRY_RUN || rm -f "$LEGACY_UNIFORM_SCHEME"

# KSharedConfig::openConfig (in libKF6ConfigCore, called by qt6ct-kde's
# Qt6CT::loadColorScheme) and libKF6ColorScheme's defaultConfig() (used by
# Breeze, KColorScheme, KStatefulBrush, and KIconLoader) cache opened .colors
# files in thread-local storage keyed by file path and never reparse them from
# disk if color_scheme_path in qt6ct.conf stays the same path string. Stage a
# content-hashed copy under a hidden subdirectory (so KColorSchemeManager does
# not list duplicate entries in KDE's Color Scheme menu) and point qt5ct/qt6ct
# at that hashed file. When the palette changes, the hash and path change,
# forcing running Qt/KDE apps to open the fresh .colors file on hot reload.
LIVE_SCHEME_DIR="$XDG_DATA_HOME/color-schemes/.dms-live"
QT_SCHEME_TARGET="$SCHEME_SOURCE"
if [[ $APPLY_MATUGEN_COLORS == true && $DEFER_QT_COLORS != true && -f $SCHEME_SOURCE ]]; then
    scheme_stem=$(basename "$SCHEME_SOURCE" .colors)
    if [[ -n $FOLDER_OVERLAY_SIG ]]; then
        scheme_hash=$({ cat "$SCHEME_SOURCE"; printf '\n%s\n' "$FOLDER_OVERLAY_SIG"; } | sha256sum | awk '{print substr($1, 1, 8)}')
    else
        scheme_hash=$(sha256sum "$SCHEME_SOURCE" | awk '{print substr($1, 1, 8)}')
    fi
    QT_SCHEME_TARGET="$LIVE_SCHEME_DIR/${scheme_stem}-${scheme_hash}.colors"
    if $DRY_RUN; then
        log "DRY-RUN: stage live Qt colour scheme ${QT_SCHEME_TARGET##*/}"
    else
        mkdir -p "$LIVE_SCHEME_DIR"
        if [[ ! -f $QT_SCHEME_TARGET ]] || ! cmp -s "$SCHEME_SOURCE" "$QT_SCHEME_TARGET"; then
            cp -f -- "$SCHEME_SOURCE" "$QT_SCHEME_TARGET.tmp.$$" \
                && mv -f -- "$QT_SCHEME_TARGET.tmp.$$" "$QT_SCHEME_TARGET"
        fi
        for stale_scheme in "$LIVE_SCHEME_DIR"/*.colors; do
            [[ -f $stale_scheme && $stale_scheme != "$QT_SCHEME_TARGET" ]] && rm -f -- "$stale_scheme"
        done
    fi
elif ! $DRY_RUN && [[ -d $LIVE_SCHEME_DIR ]]; then
    rm -rf -- "$LIVE_SCHEME_DIR"
fi

# The 10-field font string is Qt5's legacy QFont::toString format, and its
# weight field uses Qt5's 0-99 scale (50 = normal). Qt6 detects the legacy field
# count and converts — but only if the value IS legacy: writing the OpenType 400
# here makes Qt6 clamp it to 900/Black, and every Qt and KDE app renders bold.
# Verified with QFont::fromString: "...,400,0,0,0,0,0" -> weight 900, bold.
qt_style_changes=()
for qt_version in 5 6; do
    qt_file="$XDG_CONFIG_HOME/qt${qt_version}ct/qt${qt_version}ct.conf"
    if [[ $QT_STYLE != preserve && -e $qt_file ]]; then
        previous_qt_style=$(read_ini_value "$qt_file" Appearance style || true)
        if [[ ${previous_qt_style,,} != "${QT_STYLE,,}" ]]; then
            qt_style_changes+=("qt${qt_version}:${previous_qt_style:-unset}->$QT_STYLE")
        fi
    fi
    [[ $QT_STYLE != preserve ]] && update_ini "$qt_file" Appearance style "$QT_STYLE"
    [[ -n $ICON_THEME ]] && update_ini "$qt_file" Appearance icon_theme "${QT_ICON_THEME:-$ICON_THEME}"
    update_ini "$qt_file" Fonts general "\"$FONT,$FONT_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0\""
    update_ini "$qt_file" Fonts fixed "\"$MONO_FONT,$MONO_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0\""
    if [[ $APPLY_MATUGEN_COLORS == true && -f $SCHEME_SOURCE ]]; then
        if [[ $DEFER_QT_COLORS == true ]]; then
            # Dux writes this file too; leaving its palette alone is the only way
            # to keep one owner. Style, fonts and icons above are still ours.
            # If we were the previous owner, hand the scheme back once instead
            # of leaving Qt pointed at DankUniform forever.
            current_path=$(read_ini_value "$qt_file" Appearance color_scheme_path || true)
            if [[ $current_path == "$UNIFORM_SCHEME" || $current_path == "$SURFACE_SCHEME" || $current_path == "$LIVE_SCHEME_DIR/"* ]]; then
                update_ini "$qt_file" Appearance color_scheme_path "$DANK_SCHEME"
                log "qt-colors: handed palette back to Dux (qt${qt_version}ct)"
            else
                log "qt-colors: deferred to Dux templates (qt${qt_version}ct palette untouched)"
            fi
        else
            update_ini "$qt_file" Appearance custom_palette true
            update_ini "$qt_file" Appearance color_scheme_path "$QT_SCHEME_TARGET"
        fi
    fi
done
if (( ${#qt_style_changes[@]} )); then
    (IFS=,; log "QT_RESTART_REQUIRED:style:${qt_style_changes[*]}")
fi

# qtengine (Dux 2.1+ optional Qt5/Qt6 platform theme) reads JSON from
# ~/.config/qtengine/config.json rather than qt5ct/qt6ct.conf. Dux's own
# SyncQtengineConfigAt merges theme.colorScheme and theme.iconTheme; extend the
# same atomic merge with theme.font, theme.fontFixed, theme.style, and any
# plugin-owned derived colour scheme (DankUniform / DankThemeSync), only when
# qtengine is the active platform theme or its config already exists on disk.
QTENGINE_PARSE_NOTE=""
sync_qtengine_config() {
    local qtengine_file="$XDG_CONFIG_HOME/qtengine/config.json"
    local effective dir stage tmp desired_scheme="" handback_scheme=""
    effective=$(effective_platform_theme)
    [[ $effective == qtengine || -e $qtengine_file ]] || return 0

    if [[ $APPLY_MATUGEN_COLORS == true && -f $SCHEME_SOURCE ]]; then
        if [[ $DEFER_QT_COLORS == true ]]; then
            [[ -f $DANK_SCHEME ]] && handback_scheme=$DANK_SCHEME
        elif [[ -f $QT_SCHEME_TARGET ]]; then
            desired_scheme=$QT_SCHEME_TARGET
        fi
    fi

    if $DRY_RUN; then
        log "DRY-RUN: sync qtengine fonts ($FONT $FONT_SIZE pt, $MONO_FONT $MONO_SIZE pt) in $qtengine_file"
        return 0
    fi

    command -v python3 >/dev/null 2>&1 || return 0
    stage="${TMPDIR:-/tmp}/dms-qtengine.$$.$RANDOM"
    if ! QTENGINE_FILE="$qtengine_file" \
         QTENGINE_STAGE="$stage" \
         QTENGINE_FONT="$FONT" \
         QTENGINE_FONT_SIZE="$FONT_SIZE" \
         QTENGINE_MONO_FONT="$MONO_FONT" \
         QTENGINE_MONO_SIZE="$MONO_SIZE" \
         QTENGINE_WEIGHT="$QTENGINE_FONT_WEIGHT" \
         QTENGINE_STYLE="$QT_STYLE" \
         QTENGINE_ICON_THEME="${QT_ICON_THEME:-$ICON_THEME}" \
         QTENGINE_DESIRED_SCHEME="$desired_scheme" \
         QTENGINE_HANDBACK_SCHEME="$handback_scheme" \
         QTENGINE_UNIFORM_SCHEME="$UNIFORM_SCHEME" \
         QTENGINE_SURFACE_SCHEME="$SURFACE_SCHEME" \
         QTENGINE_LIVE_SCHEME_DIR="$LIVE_SCHEME_DIR" \
         python3 -c '
import json, os, sys

src = os.environ["QTENGINE_FILE"]
dst = os.environ["QTENGINE_STAGE"]
cfg = {}
if os.path.exists(src):
    with open(src, "rb") as f:
        raw = f.read().strip()
    if raw:
        try:
            loaded = json.loads(raw.decode("utf-8"))
        except Exception as exc:
            sys.stderr.write(f"malformed JSON in {src}: {exc}")
            sys.exit(3)
        if loaded is None:
            cfg = {}
        elif isinstance(loaded, dict):
            cfg = loaded
        else:
            sys.stderr.write(f"top-level value in {src} is not an object")
            sys.exit(3)

existing_theme = cfg.get("theme")
if existing_theme is None:
    theme = {}
elif isinstance(existing_theme, dict):
    theme = dict(existing_theme)
else:
    sys.stderr.write(f"\"theme\" in {src} is not an object")
    sys.exit(3)

weight = int(os.environ["QTENGINE_WEIGHT"])
theme["font"] = {
    "family": os.environ["QTENGINE_FONT"],
    "size": int(os.environ["QTENGINE_FONT_SIZE"]),
    "weight": weight,
}
theme["fontFixed"] = {
    "family": os.environ["QTENGINE_MONO_FONT"],
    "size": int(os.environ["QTENGINE_MONO_SIZE"]),
    "weight": weight,
}

style = os.environ["QTENGINE_STYLE"]
if style and style != "preserve":
    theme["style"] = style

icon_theme = os.environ["QTENGINE_ICON_THEME"]
if icon_theme and icon_theme != "System Default":
    theme["iconTheme"] = icon_theme

desired = os.environ["QTENGINE_DESIRED_SCHEME"]
handback = os.environ["QTENGINE_HANDBACK_SCHEME"]
if desired:
    theme["colorScheme"] = desired
elif handback:
    cur = theme.get("colorScheme", "")
    live_dir = os.environ["QTENGINE_LIVE_SCHEME_DIR"].rstrip("/") + "/"
    if cur in (os.environ["QTENGINE_UNIFORM_SCHEME"], os.environ["QTENGINE_SURFACE_SCHEME"]) or (isinstance(cur, str) and cur.startswith(live_dir)):
        theme["colorScheme"] = handback

cfg["theme"] = theme
with open(dst, "w", encoding="utf-8") as out:
    json.dump(cfg, out, indent=2, ensure_ascii=False)
    out.write("\n")
' 2>"$stage.err"; then
        if [[ -s $stage.err ]]; then
            QTENGINE_PARSE_NOTE=$(cat "$stage.err")
        fi
        rm -f -- "$stage" "$stage.err"
        return 0
    fi
    rm -f -- "$stage.err"

    if [[ -f $qtengine_file ]] && cmp -s -- "$stage" "$qtengine_file"; then
        rm -f -- "$stage"
        return 0
    fi
    dir=$(dirname "$qtengine_file")
    mkdir -p "$dir"
    tmp="$qtengine_file.tmp.$$"
    if cp -- "$stage" "$tmp"; then
        chmod 0644 "$tmp" 2>/dev/null || true
        rm -f -- "$stage"
        commit_staged_file "$tmp" "$qtengine_file"
    else
        rm -f -- "$stage" "$tmp"
    fi
}
sync_qtengine_config

# KDE apps read their colours straight from kdeglobals' [Colors:*] sections, a
# full copy of the scheme that only plasma-apply-colorscheme refreshes — and Dux
# invokes that on mode switches, not on every wallpaper regeneration, so the
# copy silently ages while the .colors file moves on. Re-copy the sections from
# the scheme we point everything else at, so kdeglobals can never go stale.
refresh_kdeglobals_colors() {
    local scheme_file=$1 kdeglobals=$2 tmp
    [[ -f $scheme_file ]] || return 0
    if $DRY_RUN; then
        log "DRY-RUN: refresh [Colors:*] in $kdeglobals from ${scheme_file##*/}"
        return 0
    fi
    tmp="$kdeglobals.tmp.$$"
    {
        awk '
            /^\[/ { drop = ($0 ~ /^\[Colors:/ || $0 ~ /^\[ColorEffects:/) }
            !drop { print }
        ' "$kdeglobals" 2>/dev/null
        awk '
            /^\[/ { keep = ($0 ~ /^\[Colors:/ || $0 ~ /^\[ColorEffects:/) }
            keep { print }
        ' "$scheme_file"
    } > "$tmp"
    commit_staged_file "$tmp" "$kdeglobals"
}

# KColorSchemeManager in KDE apps (Dolphin, Okular, etc.) reads [UiSettings]
# ColorScheme=<name> from ~/.config/<app>rc. When set, KColorSchemeManager calls
# QGuiApplication::setPalette() directly, which sets QGuiApplicationPrivate's
# app_pal resolveMask to 0xffffffffffffffff and permanently blocks qt6ct from
# updating the application palette in hot ("en caliente"). Unpin any Dank*
# scheme from [UiSettings] so KDE apps follow KDE_COLOR_SCHEME_PATH / qt6ct
# dynamically without needing a restart.
unpin_kde_app_dank_schemes() {
    local rc tmp
    for rc in "$XDG_CONFIG_HOME"/*rc; do
        [[ -f $rc ]] || continue
        grep -q '^ColorScheme=Dank' "$rc" 2>/dev/null || continue
        if $DRY_RUN; then
            log "DRY-RUN: unpin [UiSettings] ColorScheme=Dank* in ${rc##*/}"
            continue
        fi
        tmp="$rc.tmp.$$"
        awk '
            /^\[/ { in_ui = ($0 == "[UiSettings]") }
            in_ui && /^ColorScheme=Dank/ { next }
            { print }
        ' "$rc" > "$tmp" && commit_staged_file "$tmp" "$rc"
    done
}

if [[ $SYNC_KDE == true ]]; then
    KDEGLOBALS="$XDG_CONFIG_HOME/kdeglobals"
    SMALLEST_FONT_SIZE=$(( FONT_SIZE - 2 < 7 ? 7 : FONT_SIZE - 2 ))
    update_ini "$KDEGLOBALS" General font "$FONT,$FONT_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0"
    update_ini "$KDEGLOBALS" General fixed "$MONO_FONT,$MONO_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0"
    update_ini "$KDEGLOBALS" General menuFont "$FONT,$FONT_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0"
    update_ini "$KDEGLOBALS" General toolBarFont "$FONT,$FONT_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0"
    update_ini "$KDEGLOBALS" General smallestReadableFont "$FONT,$SMALLEST_FONT_SIZE,-1,5,$FONT_WEIGHT,0,0,0,0,0"
    [[ -n $ICON_THEME ]] && update_ini "$KDEGLOBALS" Icons Theme "$ICON_THEME"
    if [[ $APPLY_MATUGEN_COLORS == true && -f $SCHEME_SOURCE ]]; then
        unpin_kde_app_dank_schemes
        if [[ $DEFER_KDE_COLORS == true ]]; then
            # Dux runs plasma-apply-colorscheme with its own per-mode scheme;
            # rewriting General ColorScheme here would undo that on every apply.
            # Hand back only if the plugin's uniform scheme is still active.
            current_scheme=$(read_ini_value "$KDEGLOBALS" General ColorScheme || true)
            if [[ $current_scheme == DankUniform || $current_scheme == DankThemeSync ]]; then
                update_ini "$KDEGLOBALS" General ColorScheme "$KDE_SCHEME_NAME"
                refresh_kdeglobals_colors "$SCHEME_SOURCE" "$KDEGLOBALS"
                log "kde-colors: handed scheme back to Dux ($KDE_SCHEME_NAME)"
            else
                log "kde-colors: deferred to Dux kcolorscheme export"
            fi
        else
            update_ini "$KDEGLOBALS" General ColorScheme "$KDE_SCHEME_NAME"
            refresh_kdeglobals_colors "$SCHEME_SOURCE" "$KDEGLOBALS"
        fi
    fi
    [[ -n $CURSOR_THEME ]] && update_ini "$XDG_CONFIG_HOME/kcminputrc" Mouse cursorTheme "$CURSOR_THEME"
    update_ini "$XDG_CONFIG_HOME/kcminputrc" Mouse cursorSize "$CURSOR_SIZE"
fi

if [[ $SYNC_XSETTINGSD == true ]]; then
    XSETTINGSD="$XDG_CONFIG_HOME/xsettingsd/xsettingsd.conf"
    [[ -n $GTK_THEME ]] && update_space_key "$XSETTINGSD" Net/ThemeName "\"$GTK_THEME\""
    [[ -n $ICON_THEME ]] && update_space_key "$XSETTINGSD" Net/IconThemeName "\"$ICON_THEME\""
    [[ -n $CURSOR_THEME ]] && update_space_key "$XSETTINGSD" Gtk/CursorThemeName "\"$CURSOR_THEME\""
    update_space_key "$XSETTINGSD" Gtk/CursorThemeSize "$CURSOR_SIZE"
    update_space_key "$XSETTINGSD" Gtk/FontName "\"$FONT $FONT_SIZE\""
    if ! $DRY_RUN && [[ $NO_RUNTIME != true ]] && command -v xsettingsd >/dev/null 2>&1; then
        pkill -HUP -x xsettingsd 2>/dev/null || true
    fi
fi

xml_escape() {
    printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g; s/'"'"'/\&apos;/g'
}

FONTCONFIG_DIR="$XDG_CONFIG_HOME/fontconfig/conf.d"
FONTCONFIG_FILE="$FONTCONFIG_DIR/99-dms-theme-sync.conf"
if $DRY_RUN; then
    log "DRY-RUN: write $FONTCONFIG_FILE"
else
    mkdir -p "$FONTCONFIG_DIR"
    font_xml=$(xml_escape "$FONT")
    mono_xml=$(xml_escape "$MONO_FONT")
    document_xml=$(xml_escape "$DOCUMENT_FONT")
    tmp="$FONTCONFIG_FILE.tmp.$$"
    # /etc/fonts/conf.d/50-user.conf pulls in the whole of
    # $XDG_CONFIG_HOME/fontconfig, so this file is parsed at position ~50 —
    # BEFORE 60-latin.conf (which prefers Noto Sans Mono for monospace) and
    # 66-noto-sans.conf (Noto Sans for sans-serif). An <alias><prefer> from here
    # therefore never wins, whatever the 99- prefix suggests. A strong-bound
    # prepend does: later <prefer> families are inserted behind it.
    printf '%s\n' \
        '<?xml version="1.0"?>' \
        '<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">' \
        '<fontconfig>' \
        '  <match target="pattern"><test name="family"><string>sans-serif</string></test>' \
        '    <edit name="family" mode="prepend" binding="strong"><string>'"$font_xml"'</string></edit></match>' \
        '  <match target="pattern"><test name="family"><string>monospace</string></test>' \
        '    <edit name="family" mode="prepend" binding="strong"><string>'"$mono_xml"'</string></edit></match>' \
        '  <match target="pattern"><test name="family"><string>serif</string></test>' \
        '    <edit name="family" mode="prepend" binding="strong"><string>'"$document_xml"'</string></edit></match>' \
        '</fontconfig>' > "$tmp"
    commit_staged_file "$tmp" "$FONTCONFIG_FILE"
fi

# --- Flatpak ------------------------------------------------------------------
#
# Sandboxed apps see none of the files written above. Dark/light already reaches
# them through the portal (org.freedesktop.appearance). The host's GTK config,
# icons, cursor, and theme assets need read-only mounts or explicit overrides.
# GTK_THEME is deliberately absent: GTK documents it as a debugging override,
# and forcing a GTK3 theme through it can replace GTK4/libadwaita's widget
# metrics, producing missing padding, overlap, and GTK3-like controls.
#
# `flatpak override` is declarative, so re-running it is idempotent.
sync_flatpak_overrides() {
    command -v flatpak >/dev/null 2>&1 || return 0
    local css_file
    local -a args=(override --user --unset-env=GTK_THEME)
    [[ -n $ICON_THEME ]]   && args+=("--env=ICON_THEME=$ICON_THEME")
    [[ -n $CURSOR_THEME ]] && args+=("--env=XCURSOR_THEME=$CURSOR_THEME" "--env=XCURSOR_SIZE=$CURSOR_SIZE")
    args+=(
        "--filesystem=xdg-config/gtk-3.0:ro"
        # Remove the broad grant written by older versions. It exposed
        # settings.ini and therefore fed GTK4 a GTK3 theme name and the legacy
        # prefer-dark switch. Export only CSS: libadwaita keeps its own metrics
        # while still receiving the Matugen colour definitions and imports.
        "--nofilesystem=xdg-config/gtk-4.0"
        "--filesystem=xdg-data/themes:ro"
        "--filesystem=xdg-data/icons:ro"
        "--filesystem=~/.themes:ro"
        "--filesystem=~/.icons:ro"
    )
    for css_file in "$XDG_CONFIG_HOME"/gtk-4.0/*.css; do
        [[ -f $css_file ]] || continue
        args+=("--filesystem=xdg-config/gtk-4.0/${css_file##*/}:ro")
    done
    if $DRY_RUN; then
        run flatpak "${args[@]}"      # `run` prints the command; do not swallow it
    else
        flatpak "${args[@]}" >/dev/null 2>&1 || log "flatpak: could not write user overrides"
    fi
}

# Versions through 0.8.x wrote a global GTK_THEME override. If the user turns
# synchronization off after upgrading, remove that harmful value only when the
# rest of the global override has the plugin's distinctive signature. Other
# Flatpak overrides remain untouched.
clear_legacy_flatpak_gtk_theme() {
    command -v flatpak >/dev/null 2>&1 || return 0
    local shown
    shown=$(flatpak override --user --show 2>/dev/null) || return 0
    grep -q '^GTK_THEME=.' <<<"$shown" || return 0
    grep -q '^ICON_THEME=.' <<<"$shown" || return 0
    grep -q 'xdg-config/gtk-3.0:ro' <<<"$shown" || return 0
    grep -q 'xdg-config/gtk-4.0:ro' <<<"$shown" || return 0

    if $DRY_RUN; then
        run flatpak override --user --unset-env=GTK_THEME
    else
        flatpak override --user --unset-env=GTK_THEME >/dev/null 2>&1 \
            || log "flatpak: could not remove the legacy GTK_THEME override"
    fi
}

if $DRY_RUN || [[ $NO_RUNTIME != true ]]; then
    if [[ $SYNC_FLATPAK == true ]]; then
        sync_flatpak_overrides
    else
        clear_legacy_flatpak_gtk_theme
    fi
fi

# --- Kvantum ------------------------------------------------------------------
#
# Kvantum draws Qt widgets from an SVG and takes its colours from its own theme
# (<name>.kvconfig + <name>.svg), not from the qt5ct/qt6ct palette. So selecting
# the kvantum style without giving it a theme does not add Material You to Qt —
# it removes it, swapping the Dux palette for whatever Kvantum was last set to.
#
# Render both files from the templates in assets/kvantum/ (vendored from
# InioX/matugen-themes, MIT) with the 12 Material roles Dux hands us, then point
# kvantum.kvconfig at the result. The SVG has to be recoloured too: it is where
# every widget shape lives, and it contains no hard-coded hex at all.
sync_kvantum_theme() {
    local tpl_dir out_dir name=DankMatugen role hex
    tpl_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../assets/kvantum" 2>/dev/null && pwd)" || return 1
    [[ -f $tpl_dir/$name.kvconfig.in && -f $tpl_dir/$name.svg.in ]] || {
        log "kvantum: templates missing at assets/kvantum"; return 1; }
    [[ -n $KV_COLORS ]] || { log "kvantum: no colours supplied; skipping"; return 1; }

    out_dir="$XDG_CONFIG_HOME/Kvantum/$name"
    if $DRY_RUN; then log "DRY-RUN: render $out_dir/$name.{kvconfig,svg} and select it"; return 0; fi
    mkdir -p "$out_dir"

    local -a sed_args=()
    declare -A kv_map=()
    # KV_COLORS is "role=#hex;role=#hex;..." — no trailing separator, so the last
    # pair has no newline and plain `read` would silently drop it.
    while IFS='=' read -r role hex || [[ -n $role ]]; do
        [[ -n $role && $hex =~ ^#[0-9a-fA-F]{6}$ ]] || continue
        kv_map[$role]=$hex
    done < <(printf '%s' "$KV_COLORS" | tr ';' '\n')
    if [[ $APP_SURFACES_ACTIVE == true && ${#kv_map[@]} -gt 0 ]]; then
        kv_map[surface]=$APP_SURF_WINDOW
        kv_map[surface_dim]=$APP_SURF_VIEW
        kv_map[surface_container_low]=$APP_SURF_VIEW
        kv_map[surface_variant]=$APP_SURF_SIDEBAR
        kv_map[surface_container_highest]=$APP_SURF_CARD
        kv_map[surface_bright]=$APP_SURF_BRIGHT
    fi
    for role in "${!kv_map[@]}"; do
        sed_args+=(-e "s|{{colors\.${role}\.default\.hex}}|${kv_map[$role]}|g")
    done
    (( ${#sed_args[@]} )) || { log "kvantum: no usable colours; skipping"; return 1; }

    local f
    for f in kvconfig svg; do
        sed "${sed_args[@]}" "$tpl_dir/$name.$f.in" > "$out_dir/$name.$f.tmp.$$" || return 1
        commit_staged_file "$out_dir/$name.$f.tmp.$$" "$out_dir/$name.$f"
    done

    # Any leftover placeholder means a role Dux did not give us: Kvantum would
    # render a literal "{{...}}" as an invalid colour and fall back to grey.
    local leftover
    leftover=$(grep -ohE '\{\{colors\.[a-z_]+' "$out_dir/$name.kvconfig" "$out_dir/$name.svg" | sort -u | head -3)
    [[ -n $leftover ]] && log "kvantum: unresolved roles: $(tr '\n' ' ' <<<"$leftover")"

    # Kvantum polishes QPalette from its own [GeneralColors], so under this
    # style the list stripes come from alt.base.color, not from any .colors
    # file. Equalising it with base.color is NOT enough: the template carries
    # transparent_dolphin_view=true, under which Dolphin's normal rows show the
    # *window* colour while the alternates are still painted with
    # AlternateBase — base and window differ, so the stripes survive (measured
    # live: rows at the Dux background vs rows at base). A fully transparent
    # alternate is the one value uniform everywhere: opaque views show base
    # through it, transparent views show the window through it. The render is
    # plugin-owned: patch the output, never the template.
    if [[ $UNIFORM_LIST_BG == true ]]; then
        update_ini "$out_dir/$name.kvconfig" GeneralColors alt.base.color '#00000000'
    fi

    update_ini "$XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig" General theme "$name"
    log "kvantum: theme '$name' rendered and selected"
}

# A paired theme's colours belong to its author, and a shadow copy in the user
# Kvantum directory is how they can be adjusted without touching /usr/share:
# Kvantum resolves user themes first, by kvconfig name. The copy carries a
# marker file recording its origin, so a copy the USER made is never touched
# (no marker -> hands off; reconcile reports it instead), pacman updates reach
# the SVG through a symlink, and the sweep below removes only what we made.
UNIFORM_MARKER=".dms-theme-sync-uniform"

uniform_pair_shadow() {
    local name=$1 dir sys_dir=""
    local shadow="$XDG_CONFIG_HOME/Kvantum/$name"
    if [[ -d $shadow && ! -f $shadow/$UNIFORM_MARKER ]]; then
        return 0    # the user's own copy of the theme: their edit wins
    fi
    for dir in /usr/local/share/Kvantum/*/ /usr/share/Kvantum/*/; do
        [[ -f $dir$name.kvconfig ]] && { sys_dir=${dir%/}; break; }
    done
    [[ -n $sys_dir ]] || { log "uniform: no system copy of Kvantum theme '$name'; leaving it as is"; return 1; }
    if $DRY_RUN; then
        log "DRY-RUN: shadow '$name' in ~/.config/Kvantum with a transparent alt.base.color"
        return 0
    fi
    rm -rf "$shadow"; mkdir -p "$shadow"
    cp "$sys_dir/$name.kvconfig" "$shadow/$name.kvconfig"
    # Transparent, not base.color: themes like KvLibadwaita ship
    # transparent_dolphin_view=true, so Dolphin's normal rows show the window
    # while alternates are painted with AlternateBase — matching it to base
    # still stripes against the window. Transparent vanishes against both.
    update_ini "$shadow/$name.kvconfig" GeneralColors alt.base.color '#00000000'
    [[ -f $sys_dir/$name.svg ]] && ln -sfn "$sys_dir/$name.svg" "$shadow/$name.svg"
    printf 'source=%s\n' "$sys_dir" > "$shadow/$UNIFORM_MARKER"
    log "uniform: '$name' shadowed with uniform list backgrounds"
}

# Sweep shadows we made for themes no longer selected ($1 = the one to keep,
# empty to remove them all — the toggle-off path).
sweep_uniform_shadows() {
    local keep=$1 dir
    $DRY_RUN && return 0
    for dir in "$XDG_CONFIG_HOME/Kvantum"/*/; do
        [[ -f $dir$UNIFORM_MARKER ]] || continue
        [[ -n $keep && ${dir%/} == "$XDG_CONFIG_HOME/Kvantum/$keep" ]] && continue
        rm -rf "${dir%/}"
    done
}

# A paired theme wins over the DankMatugen render: pairing means "both halves
# come from one design", and overwriting the pair's colours with the Dux
# palette would undo exactly that.
if [[ -n $KVANTUM_PAIR_THEME ]]; then
    if [[ $UNIFORM_LIST_BG == true ]]; then
        uniform_pair_shadow "$KVANTUM_PAIR_THEME" || true
        sweep_uniform_shadows "$KVANTUM_PAIR_THEME"
    else
        sweep_uniform_shadows ""
    fi
    if $DRY_RUN; then
        log "DRY-RUN: select Kvantum theme '$KVANTUM_PAIR_THEME' (paired with GTK '${GTK_THEME:-$(current_gtk_theme)}')"
    else
        update_ini "$XDG_CONFIG_HOME/Kvantum/kvantum.kvconfig" General theme "$KVANTUM_PAIR_THEME"
        log "kvantum: paired theme '$KVANTUM_PAIR_THEME' selected for GTK theme '${GTK_THEME:-$(current_gtk_theme)}'"
    fi
else
    sweep_uniform_shadows ""
    if [[ $SYNC_KVANTUM == true && $QT_STYLE == kvantum ]]; then
        if $DRY_RUN || kvantum_style_plugin_installed; then
            sync_kvantum_theme || true
        fi
    fi
fi

# Terminal emulators read their own config, not GTK/Qt/gsettings/fontconfig, so
# the monospace font never reaches them through the toolkit sync above. When the
# user opts in, we generate one font include per terminal — each in that
# terminal's own config syntax — under a single stable directory. The plugin only
# writes these generated files; the user references each one from their terminal
# config once (see the header comment in every file). Terminals pick up the
# change on their next launch or config reload.
TERMINAL_DIR="$XDG_CONFIG_HOME/dms-theme-sync"

write_terminal_font_includes() {
    mkdir -p "$TERMINAL_DIR"
    local tmp

    # kitty: `font_family <name>` / `font_size <n>`, value is the rest of the line
    # (unquoted, spaces preserved). Referenced with `include <path>`.
    tmp="$TERMINAL_DIR/kitty.conf.tmp.$$"
    {
        printf '%s\n' '# ! AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT !'
        printf '%s\n' '# ! Monospace font managed by the Dux Theme Sync plugin. !'
        printf '%s\n' "# Reference from kitty.conf:  include $TERMINAL_DIR/kitty.conf"
        printf 'font_family %s\n' "$MONO_FONT"
        printf 'font_size %s\n' "$MONO_SIZE"
    } > "$tmp"
    commit_staged_file "$tmp" "$TERMINAL_DIR/kitty.conf"

    # ghostty: `key = value`, unquoted value keeps spaces. Referenced with
    # `config-file = <path>`.
    tmp="$TERMINAL_DIR/ghostty.conf.tmp.$$"
    {
        printf '%s\n' '# ! AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT !'
        printf '%s\n' '# ! Monospace font managed by the Dux Theme Sync plugin. !'
        printf '%s\n' "# Reference from the ghostty config:  config-file = $TERMINAL_DIR/ghostty.conf"
        printf 'font-family = %s\n' "$MONO_FONT"
        printf 'font-size = %s\n' "$MONO_SIZE"
    } > "$tmp"
    commit_staged_file "$tmp" "$TERMINAL_DIR/ghostty.conf"

    # alacritty: TOML. The family string needs backslash and double-quote escaped.
    # Referenced from alacritty.toml with `[general]` `import = ["<path>"]`.
    local mono_toml=$MONO_FONT
    mono_toml=${mono_toml//\\/\\\\}
    mono_toml=${mono_toml//\"/\\\"}
    tmp="$TERMINAL_DIR/alacritty.toml.tmp.$$"
    {
        printf '%s\n' '# ! AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT !'
        printf '%s\n' '# ! Monospace font managed by the Dux Theme Sync plugin. !'
        printf '%s\n' "# Reference from alacritty.toml:  [general] import = [\"$TERMINAL_DIR/alacritty.toml\"]"
        printf '%s\n' '[font]'
        printf 'size = %s\n' "$MONO_SIZE"
        printf '%s\n' '[font.normal]'
        printf 'family = "%s"\n' "$mono_toml"
    } > "$tmp"
    commit_staged_file "$tmp" "$TERMINAL_DIR/alacritty.toml"
}

if [[ $SYNC_TERMINAL_FONTS == true ]]; then
    if $DRY_RUN; then
        log "DRY-RUN: write terminal font includes in $TERMINAL_DIR (kitty.conf, alacritty.toml, ghostty.conf)"
    else
        write_terminal_font_includes
    fi
fi

if [[ -n $CURSOR_THEME ]]; then
    for cursor_default in "$HOME/.icons/default/index.theme" "$XDG_DATA_HOME/icons/default/index.theme"; do
        update_ini "$cursor_default" "Icon Theme" Inherits "$CURSOR_THEME"
    done
fi

ENV_DIR="$XDG_CONFIG_HOME/environment.d"
ENV_FILE="$ENV_DIR/90-dms-theme-sync.conf"

HYPR_DIR="$XDG_CONFIG_HOME/hypr"
HYPR_INCLUDE="$HYPR_DIR/dms-theme-sync.conf"       # hyprlang (legacy)
HYPR_CONFIG="$HYPR_DIR/hyprland.conf"
HYPR_LUA_INCLUDE="$HYPR_DIR/dms-theme-sync.lua"    # Lua (Hyprland >=0.55)
HYPR_LUA_CONFIG="$HYPR_DIR/hyprland.lua"
LABWC_DIR="$XDG_CONFIG_HOME/labwc"
LABWC_ENV="$LABWC_DIR/environment"
LABWC_BEGIN='# >>> dmsThemeSync >>>'
LABWC_END='# <<< dmsThemeSync <<<'

# QT_PLATFORM_QT5/QT_PLATFORM_QT6, effective_platform_theme() and the "auto"
# resolution are set near the top of this file: QT_STYLE is consumed by the qtXct
# writer and the Kvantum block long before this point.

# Dux passes --compositor (CompositorService.compositor). Fall back to sniffing
# the session env so the helper also works when invoked standalone or in tests.
detect_compositor() {
    [[ -n ${NIRI_SOCKET:-} ]] && { printf niri; return; }
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && { printf hyprland; return; }
    [[ -n ${MANGO_INSTANCE_SIGNATURE:-} ]] && { printf mango; return; }
    [[ -n ${MIRACLESOCK:-} ]] && { printf miracle; return; }
    [[ -n ${LABWC_PID:-} ]] && { printf labwc; return; }
    [[ -n ${SWAYSOCK:-} ]] && { printf sway; return; }
    case "${XDG_CURRENT_DESKTOP:-}|${DESKTOP_SESSION:-}" in
        *[Nn]iri*) printf niri ;;
        *[Hh]ypr*) printf hyprland ;;
        *[Ll]abwc*) printf labwc ;;
        *[Ss]way*) printf sway ;;
        *) printf '' ;;
    esac
}

[[ -n $COMPOSITOR ]] || COMPOSITOR=$(detect_compositor)

# Universal baseline: environment.d is imported by sessions started through uwsm
# or systemd, which is how Dux launches every supported compositor except Niri.
write_environment_d() {
    mkdir -p "$ENV_DIR"
    local tmp="$ENV_FILE.tmp.$$"
    {
        [[ -n $CURSOR_THEME ]] && printf 'XCURSOR_THEME=%s\nHYPRCURSOR_THEME=%s\n' "$CURSOR_THEME" "$CURSOR_THEME"
        printf 'XCURSOR_SIZE=%s\nHYPRCURSOR_SIZE=%s\n' "$CURSOR_SIZE" "$CURSOR_SIZE"
        # QT_QPA_PLATFORMTHEME is only written when the user explicitly opts in.
        # With "preserve" (default) the plugin does not touch it, so a value set
        # by the user in /etc/environment or another environment.d file wins.
        [[ -n $QT_PLATFORM_QT5 ]] && printf 'QT_QPA_PLATFORMTHEME=%s\nQT_QPA_PLATFORMTHEME_QT6=%s\n' "$QT_PLATFORM_QT5" "$QT_PLATFORM_QT6"
    } > "$tmp"
    commit_staged_file "$tmp" "$ENV_FILE"
}

# Hyprland reads env vars from its config, not environment.d. Mirror the Niri
# approach with a dedicated generated include sourced once from the main config.
# Hyprland 0.55 (May 2026) switched the config format from hyprlang to Lua, so we
# write whichever the user actually has — hyprland.conf (hyprlang) and/or
# hyprland.lua (Lua); a Lua-only setup never gets a hyprlang file and vice versa.
# We never create a main config that does not exist, so we can't inject a file
# format the user is not using. env applies to processes launched after parsing;
# the live session is also refreshed below via systemctl set-environment.
write_hyprland_env_include() {
    mkdir -p "$HYPR_DIR"

    # Legacy hyprlang: `env = KEY,VALUE`, sourced with `source = file` (relative).
    if [[ -f $HYPR_CONFIG ]]; then
        local tmp="$HYPR_INCLUDE.tmp.$$"
        {
            printf '%s\n' '# ! AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT !'
            printf '%s\n' '# ! Cursor and Qt platform theme managed by the Dux Theme Sync plugin. !'
            if [[ -n $CURSOR_THEME ]]; then
                printf 'env = XCURSOR_THEME,%s\n' "$CURSOR_THEME"
                printf 'env = HYPRCURSOR_THEME,%s\n' "$CURSOR_THEME"
            fi
            printf 'env = XCURSOR_SIZE,%s\n' "$CURSOR_SIZE"
            printf 'env = HYPRCURSOR_SIZE,%s\n' "$CURSOR_SIZE"
            if [[ -n $QT_PLATFORM_QT5 ]]; then
                printf 'env = QT_QPA_PLATFORMTHEME,%s\n' "$QT_PLATFORM_QT5"
                printf 'env = QT_QPA_PLATFORMTHEME_QT6,%s\n' "$QT_PLATFORM_QT6"
            fi
        } > "$tmp"
        commit_staged_file "$tmp" "$HYPR_INCLUDE"
        grep -q 'dms-theme-sync.conf' "$HYPR_CONFIG" \
            || printf '\nsource = dms-theme-sync.conf\n' >> "$HYPR_CONFIG"
    fi

    # Lua (Hyprland >=0.55): `hl.env("KEY", "VALUE")`, sourced with require() by
    # module name (no .lua suffix).
    if [[ -f $HYPR_LUA_CONFIG ]]; then
        local tmp="$HYPR_LUA_INCLUDE.tmp.$$"
        {
            printf '%s\n' '-- ! AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT !'
            printf '%s\n' '-- ! Cursor and Qt platform theme managed by the Dux Theme Sync plugin. !'
            if [[ -n $CURSOR_THEME ]]; then
                printf 'hl.env("XCURSOR_THEME", "%s")\n' "$CURSOR_THEME"
                printf 'hl.env("HYPRCURSOR_THEME", "%s")\n' "$CURSOR_THEME"
            fi
            printf 'hl.env("XCURSOR_SIZE", "%s")\n' "$CURSOR_SIZE"
            printf 'hl.env("HYPRCURSOR_SIZE", "%s")\n' "$CURSOR_SIZE"
            if [[ -n $QT_PLATFORM_QT5 ]]; then
                printf 'hl.env("QT_QPA_PLATFORMTHEME", "%s")\n' "$QT_PLATFORM_QT5"
                printf 'hl.env("QT_QPA_PLATFORMTHEME_QT6", "%s")\n' "$QT_PLATFORM_QT6"
            fi
        } > "$tmp"
        commit_staged_file "$tmp" "$HYPR_LUA_INCLUDE"
        grep -q 'require("dms-theme-sync")' "$HYPR_LUA_CONFIG" \
            || printf '\nrequire("dms-theme-sync")\n' >> "$HYPR_LUA_CONFIG"
    fi
}

# labwc reads ~/.config/labwc/environment (KEY=value) at startup. There is no
# include directive, so the plugin manages a single delimited block in place and
# leaves any user lines around it untouched.
write_labwc_env_block() {
    mkdir -p "$LABWC_DIR"
    local tmp="$LABWC_ENV.tmp.$$"
    if [[ -f $LABWC_ENV ]]; then
        awk -v b="$LABWC_BEGIN" -v e="$LABWC_END" '
            $0 == b { skip=1; next }
            $0 == e { skip=0; next }
            !skip { print }
        ' "$LABWC_ENV" > "$tmp"
    else
        : > "$tmp"
    fi
    {
        printf '%s\n' "$LABWC_BEGIN"
        printf '%s\n' '# AUTO-GENERATED by dmsThemeSync — change Dux settings, not this block.'
        if [[ -n $CURSOR_THEME ]]; then
            printf 'XCURSOR_THEME=%s\n' "$CURSOR_THEME"
            printf 'HYPRCURSOR_THEME=%s\n' "$CURSOR_THEME"
        fi
        printf 'XCURSOR_SIZE=%s\n' "$CURSOR_SIZE"
        printf 'HYPRCURSOR_SIZE=%s\n' "$CURSOR_SIZE"
        if [[ -n $QT_PLATFORM_QT5 ]]; then
            printf 'QT_QPA_PLATFORMTHEME=%s\n' "$QT_PLATFORM_QT5"
            printf 'QT_QPA_PLATFORMTHEME_QT6=%s\n' "$QT_PLATFORM_QT6"
        fi
        printf '%s\n' "$LABWC_END"
    } >> "$tmp"
    commit_staged_file "$tmp" "$LABWC_ENV"
}

# Niri reads env vars from its environment {} block, not environment.d. On Niri
# we generate a dedicated include (cursor + Qt platform theme) and reference it
# once as a TOP-LEVEL include in config.kdl. Placement matters: it must come
# after the dms/*.kdl includes (so the synced theme overrides Dux-generated
# cursor/theme values) and before any user override includes (user*.kdl keeps
# the last word), so on fresh setups the line is inserted before the first
# `include "user..."` if present. If the line already exists anywhere in
# config.kdl, its position is respected and nothing is moved.
# One active-color out of the dms/colors.kdl Dux generates through Matugen.
# $1 names the KDL node to read from ("border", "highlight"); the first
# active-color inside it wins.
niri_alpha_hex() {
    awk -v p="$1" 'BEGIN { printf "%02x", int(p * 255 / 100 + 0.5) }'
}

niri_format_color() {
    local c=${1,,}
    if (( NIRI_BORDER_OPACITY >= 100 )); then
        printf '%s' "$c"
    else
        printf '%s%s' "$c" "$(niri_alpha_hex "$NIRI_BORDER_OPACITY")"
    fi
}

write_niri_env_include() {
    # Same values every other writer uses. This used to re-derive them from a
    # closed gtk3|qtct case of its own, so on Niri any other platform theme was
    # dropped even though the rest of the script handled it.
    local qt5=$QT_PLATFORM_QT5 qt6=$QT_PLATFORM_QT6

    # With syncCursorColor the cursor this pass chose is applied by the shell
    # right after the helper exits, and that change triggers a second apply.
    # Writing the chosen variant now means the second pass produces the same
    # include and leaves it untouched, instead of reloading Niri once more.
    local cursor=$CURSOR_THEME
    [[ $SYNC_CURSOR_COLOR == true && -n ${cursor_variant:-} ]] && cursor=$cursor_variant

    local had_include=false backup_include=""
    if [[ -f $NIRI_INCLUDE ]]; then
        had_include=true
        backup_include=$(cat "$NIRI_INCLUDE")
    fi

    local tmp="$NIRI_INCLUDE.tmp.$$"
    {
        printf '%s\n' '// ! AUTO-GENERATED BY dmsThemeSync — DO NOT EDIT !'
        printf '%s\n' '// ! Cursor, Qt platform theme and border override managed by the Dux Theme Sync plugin. !'
        printf '%s\n' 'environment {'
        if [[ -n $cursor ]]; then
            printf '    XCURSOR_THEME "%s"\n' "$cursor"
            printf '    HYPRCURSOR_THEME "%s"\n' "$cursor"
        fi
        printf '    XCURSOR_SIZE "%s"\n' "$CURSOR_SIZE"
        printf '    HYPRCURSOR_SIZE "%s"\n' "$CURSOR_SIZE"
        if [[ -n $qt5 ]]; then
            printf '    QT_QPA_PLATFORMTHEME "%s"\n' "$qt5"
            printf '    QT_QPA_PLATFORMTHEME_QT6 "%s"\n' "$qt6"
        fi
        printf '%s\n' '}'
        if [[ -n $NIRI_BORDER_DIRECTIVE && -n $NIRI_BORDER_LINE ]]; then
            printf '\n'
            printf '%s\n' '// config.kdl loads this file after dms/colors.kdl and later includes win,'
            printf '%s\n' "// so only the active focused-border rule overrides Matugen; every other colour stays Dux's."
            printf '%s\n' 'layout {'
            printf '%s\n' '    focus-ring {'
            printf '        %s\n' "$NIRI_BORDER_LINE"
            printf '%s\n' '    }'
            printf '%s\n' '    border {'
            printf '        %s\n' "$NIRI_BORDER_LINE"
            printf '%s\n' '    }'
            printf '%s\n' '}'
        fi
    } > "$tmp"
    # Niri reloads its whole config whenever an included file is rewritten,
    # even with identical bytes. Every wallpaper change runs an apply, so only
    # touch the include when its content actually differs.
    if [[ $had_include == true ]] && cmp -s -- "$tmp" "$NIRI_INCLUDE"; then
        rm -f -- "$tmp"
    else
        commit_staged_file "$tmp" "$NIRI_INCLUDE"
    fi

    local include_changed=false
    [[ $(cat "$NIRI_INCLUDE" 2>/dev/null) != "$backup_include" ]] && include_changed=true

    [[ -f $NIRI_CONFIG_KDL ]] || return 0

    # All writes go through `cat > target` so symlinked configs (dotfile
    # managers like lnk) are written through, never replaced.
    local changed=false backup_env="" backup_cfg=""

    # Migration: versions <=0.3.0 appended the include to environment.kdl.
    # Remove it there so config.kdl is the single reference point.
    if [[ -f $NIRI_ENV_KDL ]] && grep -q '^include "dms-theme-sync.kdl"$' "$NIRI_ENV_KDL"; then
        backup_env=$(cat "$NIRI_ENV_KDL")
        grep -v '^include "dms-theme-sync.kdl"$' "$NIRI_ENV_KDL" > "$NIRI_ENV_KDL.tmp.$$" \
            && cat "$NIRI_ENV_KDL.tmp.$$" > "$NIRI_ENV_KDL"
        rm -f "$NIRI_ENV_KDL.tmp.$$"
        changed=true
    fi

    if ! grep -q 'dms-theme-sync.kdl' "$NIRI_CONFIG_KDL"; then
        backup_cfg=$(cat "$NIRI_CONFIG_KDL")
        if grep -q '^include "user' "$NIRI_CONFIG_KDL"; then
            awk '!done && /^include "user/ { print "include \"dms-theme-sync.kdl\""; done=1 } { print }' \
                "$NIRI_CONFIG_KDL" > "$NIRI_CONFIG_KDL.tmp.$$" \
                && cat "$NIRI_CONFIG_KDL.tmp.$$" > "$NIRI_CONFIG_KDL"
            rm -f "$NIRI_CONFIG_KDL.tmp.$$"
        else
            printf '\ninclude "dms-theme-sync.kdl"\n' >> "$NIRI_CONFIG_KDL"
        fi
        changed=true
    fi

    # Validate the combined result; on failure restore every touched file
    # verbatim. The include content is covered too: since the border override
    # it carries more than charset-restricted environment values.
    if [[ ($changed == true || $include_changed == true) && $NO_RUNTIME != true ]] \
        && command -v niri >/dev/null 2>&1 \
        && ! niri validate >/dev/null 2>&1; then
        [[ -n $backup_cfg ]] && printf '%s\n' "$backup_cfg" > "$NIRI_CONFIG_KDL"
        [[ -n $backup_env ]] && printf '%s\n' "$backup_env" > "$NIRI_ENV_KDL"
        if [[ $include_changed == true ]]; then
            if [[ $had_include == true ]]; then
                printf '%s\n' "$backup_include" > "$NIRI_INCLUDE"
            else
                rm -f "$NIRI_INCLUDE"
            fi
        fi
        log "WARN: niri validate failed; reverted changes in config.kdl/environment.kdl/dms-theme-sync.kdl"
    fi
}

# --- Niri focused-border override ---------------------------------------------
#
# Supports four modes (`off`, `soften`, `role`, `gradient`) with configurable
# opacity (30-100%). Dux's template always writes `primary` at 100% alpha.
# Only the plugin include changes; `off` removes its override on the next
# apply. Dux's generated file and later user overrides remain authoritative.
WRITE_NIRI_INCLUDE=false
NIRI_BORDER_DIRECTIVE=""
NIRI_BORDER_LINE=""
if [[ $COMPOSITOR == niri && $NIRI_BORDER_MODE != off ]]; then
    case "$NIRI_BORDER_MODE" in
        soften)
            primary_color=$(niri_dms_active_color border)
            if [[ ! $primary_color =~ ^#[0-9a-fA-F]{6}$ ]]; then
                log "niri-border: no primary active-color found in niri/dms/colors.kdl; skipping"
            else
                formatted=$(niri_format_color "$primary_color")
                NIRI_BORDER_DIRECTIVE="active-color"
                NIRI_BORDER_LINE="active-color \"$formatted\""
                log "niri-border: active border $primary_color -> $formatted (softened primary, ${NIRI_BORDER_OPACITY}% alpha)"
            fi
            ;;
        role)
            role_color=$(dms_cache_color "$NIRI_BORDER_ROLE" || true)
            if [[ ! $role_color =~ ^#[0-9a-fA-F]{6}$ ]]; then
                log "niri-border: role '$NIRI_BORDER_ROLE' unavailable in dms-colors.json; skipping"
            else
                formatted=$(niri_format_color "$role_color")
                NIRI_BORDER_DIRECTIVE="active-color"
                NIRI_BORDER_LINE="active-color \"$formatted\""
                log "niri-border: active border -> $formatted (role $NIRI_BORDER_ROLE, ${NIRI_BORDER_OPACITY}% alpha)"
            fi
            ;;
        gradient)
            from_color=$(niri_dms_active_color border)
            [[ $from_color =~ ^#[0-9a-fA-F]{6}$ ]] || from_color=$(dms_cache_color primary || true)
            to_color=$(dms_cache_color "$NIRI_BORDER_GRADIENT_TO" || true)
            if [[ ! $from_color =~ ^#[0-9a-fA-F]{6}$ || ! $to_color =~ ^#[0-9a-fA-F]{6}$ ]]; then
                log "niri-border: gradient colors unavailable (primary/role '$NIRI_BORDER_GRADIENT_TO'); skipping"
            else
                c1=$(niri_format_color "$from_color")
                c2=$(niri_format_color "$to_color")
                NIRI_BORDER_DIRECTIVE="active-gradient"
                NIRI_BORDER_LINE="active-gradient from=\"$c1\" to=\"$c2\" angle=45"
                log "niri-border: active border gradient $c1 -> $c2 (primary -> $NIRI_BORDER_GRADIENT_TO, ${NIRI_BORDER_OPACITY}% alpha)"
            fi
            ;;
    esac
fi

if $DRY_RUN; then
    case "$COMPOSITOR" in
        niri)     log "DRY-RUN: write Niri include $NIRI_INCLUDE (+ top-level include in config.kdl), drop $ENV_FILE"
                  [[ -n $NIRI_BORDER_LINE ]] && log "DRY-RUN: override focused-border with ($NIRI_BORDER_LINE) in $NIRI_INCLUDE" ;;
        hyprland) log "DRY-RUN: write $ENV_FILE + Hyprland include (hyprlang and/or Lua, whichever main config exists)" ;;
        labwc)    log "DRY-RUN: write $ENV_FILE + labwc block in $LABWC_ENV" ;;
        *)        log "DRY-RUN: write $ENV_FILE (environment.d baseline)" ;;
    esac
elif [[ $COMPOSITOR == niri ]] && [[ -d $NIRI_DIR ]]; then
    # On Niri the include replaces environment.d for cursor/Qt. Drop the plugin's
    # environment.d file so there is a single source for Niri-launched apps.
    # The include itself is written as the helper's last step (see the end of
    # the script) so it lands close to the cursor.kdl the shell writes next.
    WRITE_NIRI_INCLUDE=true
    rm -f "$ENV_FILE" 2>/dev/null || true
else
    # Every other compositor: write the environment.d baseline, then add a native
    # include where the compositor has its own env mechanism (Hyprland, labwc).
    # Sway/Scroll/MangoWC/Miracle have no env-to-children directive and rely on
    # the baseline being imported by uwsm/systemd.
    write_environment_d
    case "$COMPOSITOR" in
        hyprland) write_hyprland_env_include ;;
        labwc)    write_labwc_env_block ;;
    esac
fi

# Update the running systemd user environment in all cases (current session).
#
# The same resolved values every persistent writer uses — this block used to
# re-derive them from a closed gtk3|qtct case, so any other platform theme
# reached the niri include and environment.d but not the live session, and the
# two disagreed until the next login. Under "preserve" nothing is set and
# nothing is unset: a value the plugin exported earlier lingers until re-login,
# which is the price of "hands off" — unsetting could destroy a value the user
# put there themselves.
if ! $DRY_RUN && [[ $NO_RUNTIME != true ]] && command -v systemctl >/dev/null 2>&1; then
    env_args=("XCURSOR_SIZE=$CURSOR_SIZE" "HYPRCURSOR_SIZE=$CURSOR_SIZE")
    [[ -n $CURSOR_THEME ]] && env_args+=("XCURSOR_THEME=$CURSOR_THEME" "HYPRCURSOR_THEME=$CURSOR_THEME")
    if [[ -n $QT_PLATFORM_QT5 ]]; then
        env_args+=("QT_QPA_PLATFORMTHEME=$QT_PLATFORM_QT5" "QT_QPA_PLATFORMTHEME_QT6=$QT_PLATFORM_QT6")
    fi
    systemctl --user set-environment "${env_args[@]}" >/dev/null 2>&1 || true
fi

# --- Reconcile ----------------------------------------------------------------
#
# Writing a file is not the same as the setting taking effect. Every surface
# here has at least one way to be silently overruled: gsettings can be rewritten
# by nwg-look or lxappearance, fontconfig's user directory is parsed *before*
# /etc/fonts/conf.d/60-latin.conf, GTK4 apps choke on symlinks left behind by
# uninstalled themes, and a theme name can point at a directory nobody
# installed. So after writing, read the system back and reconcile.
#
# Anything unambiguously broken is repaired. Anything that needs a human
# decision is reported with the exact file to look at, never silently changed.

RECONCILE_ISSUES=0
note() { RECONCILE_ISSUES=$((RECONCILE_ISSUES + 1)); log "reconcile: $*"; }

# 1. Dangling symlinks under the GTK config dirs. They may belong to a dotfile
#    manager, so report them without deleting the user's managed entry.
report_broken_links() {
    local d f
    for d in "${XDG_CONFIG_HOME:-$HOME/.config}"/gtk-{3,4}.0; do
        [[ -d $d ]] || continue
        while IFS= read -r -d '' f; do
            note "dangling symlink ${f#"$HOME"/} -> $(readlink "$f"); preserved for its owner to repair"
        done < <(find "$d" -maxdepth 1 -xtype l -print0 2>/dev/null)
    done
}

# 2. gsettings is the source GTK3 actually consults on Wayland. If it disagrees
#    with what we just wrote, something else is writing it too: re-assert, then
#    check again and name the likely culprit if it still drifts.
verify_gsettings() {
    local key want got
    for pair in \
        "gtk-theme:$GTK_THEME" \
        "icon-theme:$ICON_THEME" \
        "cursor-theme:$CURSOR_THEME" \
        "font-name:$FONT $FONT_SIZE" \
        "monospace-font-name:$MONO_FONT $MONO_SIZE" \
        "document-font-name:$DOCUMENT_FONT $DOCUMENT_SIZE"; do
        key=${pair%%:*}; want=${pair#*:}
        [[ -n $want ]] || continue
        got=$(gsettings get org.gnome.desktop.interface "$key" 2>/dev/null | tr -d "'")
        [[ $got == "$want" ]] && continue
        set_gsetting_string org.gnome.desktop.interface "$key" "$want"
        got=$(gsettings get org.gnome.desktop.interface "$key" 2>/dev/null | tr -d "'")
        [[ $got == "$want" ]] || note "gsettings $key stays '$got', expected '$want'"
    done
}

# 3. Our fontconfig file lives in $XDG_CONFIG_HOME/fontconfig/conf.d, which
#    50-user.conf pulls in at position ~50 — before 60-latin.conf. Strong-bound
#    prepends survive that, a plain <prefer> in the user's own fonts.conf does
#    not: it is parsed later still and wins. Check the outcome, not the file.
verify_fontconfig() {
    local generic want got user_conf="${XDG_CONFIG_HOME:-$HOME/.config}/fontconfig/fonts.conf"
    for pair in "monospace:$MONO_FONT" "sans-serif:$FONT" "serif:$DOCUMENT_FONT"; do
        generic=${pair%%:*}; want=${pair#*:}
        [[ -n $want ]] || continue
        got=$(fc-match "$generic" 2>/dev/null | cut -d'"' -f2)
        [[ $got == "$want" ]] && continue
        if [[ -f $user_conf ]] && grep -q "<family>$generic</family>" "$user_conf"; then
            note "fc-match $generic gives '$got', not '$want' — $user_conf overrides us; remove its <alias> for $generic"
        elif ! fc-list -q :family="$want"; then
            note "font '$want' is not installed; $generic falls back to '$got'"
        else
            note "fc-match $generic gives '$got', not '$want'"
        fi
    done
}

# 4. A theme name is just a string until something resolves it on disk. niri's
#    layout.kdl happily names a cursor nobody installed.
verify_theme_assets() {
    [[ -n $ICON_THEME ]] && ! icon_theme_dir "$ICON_THEME" >/dev/null \
        && note "icon theme '$ICON_THEME' is not installed"
    [[ -n $CURSOR_THEME ]] && ! icon_theme_dir "$CURSOR_THEME" >/dev/null \
        && note "cursor theme '$CURSOR_THEME' is not installed"
    [[ -n $GTK_THEME ]] && ! theme_exists "$GTK_THEME" \
        && note "GTK theme '$GTK_THEME' is not installed"
    # Picking the kvantum style writes style=kvantum into qt{5,6}ct.conf whether
    # or not Kvantum exists. Qt then silently falls back to Fusion.
    #
    # Test for the style plugin Qt actually loads. /usr/share/Kvantum proves
    # nothing: GTK themes such as celestial-gtk-theme ship Kvantum *themes*
    # there without Kvantum itself being installed.
    if [[ $QT_STYLE == kvantum ]] && ! kvantum_style_plugin_installed; then
        note "Qt style is 'kvantum' but the Kvantum style plugin is missing; Qt falls back to Fusion"
    fi
    # qt5ct/qt6ct.conf is read by the qtXct *platform theme* and nothing else, so
    # under any other one the style we just wrote is inert. Verified with qtdiag:
    # PLATFORMTHEME=gtk3 reports "Styles requested: Fusion,windows".
    #
    # Only the style is reported. The palette is not lost under gtk3 — Qt apps
    # follow the GTK theme, which does carry the Matugen colours — so claiming it
    # never arrives would be false. With no platform theme at all, nothing does.
    local effective
    effective=$(effective_platform_theme)
    [[ -n $QTENGINE_PARSE_NOTE ]] && note "qtengine config preserved unchanged ($QTENGINE_PARSE_NOTE)"
    if [[ $QT_STYLE != preserve ]]; then
        case "$effective" in
            qt5ct|qt6ct|qtengine) ;;
            gtk3) note "Qt platform theme is 'gtk3': Qt apps follow the GTK theme, and style '$QT_STYLE' in qt5ct/qt6ct.conf is ignored" ;;
            "") note "no Qt platform theme is set: Qt ignores qt5ct/qt6ct.conf, so style '$QT_STYLE' and the Dux palette do not reach Qt apps" ;;
            *)  note "Qt platform theme is '$effective', which does not read qt5ct/qt6ct.conf: style '$QT_STYLE' is ignored" ;;
        esac
    fi
    # Dux exports its Qt palette as a KColorScheme (.colors) file, and stock
    # qt6ct cannot parse that format: loadColorScheme() expects its own
    # [ColorScheme] arrays, finds none, and keeps the default palette without
    # a word (verified against qt6ct 0.11). Only qt6ct-kde — the same qt6ct
    # built against KF6::ColorScheme — reads it. Under the kvantum style the
    # palette comes from the Kvantum theme instead, so only this case is broken.
    if [[ $APPLY_MATUGEN_COLORS == true && $QT_STYLE != kvantum && $effective == qt6ct ]] \
        && [[ -f $XDG_DATA_HOME/color-schemes/DankMatugen.colors ]] \
        && ! qt6ct_kde_installed; then
        note "stock qt6ct cannot parse DankMatugen.colors (KColorScheme format): Qt apps keep their default palette — install qt6ct-kde (drop-in replacement) or switch the widget style to kvantum"
    fi
    # An explicitly requested route that this machine cannot serve is a
    # different failure from a knob combination: name the missing piece.
    if [[ $QT_SYNC_ROUTE == kcolorscheme ]] && ! qt6ct_kde_installed; then
        note "the kcolorscheme route needs qt6ct-kde, which is not installed"
    fi
    if [[ $KVANTUM_PAIR_THEME != "" ]] && ! kvantum_style_plugin_installed; then
        note "a Kvantum theme pair was selected but the Kvantum style plugin is missing; Qt falls back to Fusion"
    fi
    # GTK follows what Dux *exported* (dank-colors.css); Qt and Kvantum follow
    # the *live* theme the daemon reads. Dux does not regenerate the export for
    # custom/downloaded themes, so the two can diverge — the bar shows the new
    # palette while GTK apps keep the old one. Compare the accents and say so.
    local kv_primary css_accent got_niri
    kv_primary=$(printf '%s' "$KV_COLORS" | tr ';' '\n' | sed -n 's/^primary=//p' | head -n 1)
    css_accent=$(grep -m1 -oE '@define-color accent_bg_color #[0-9a-fA-F]{6}' \
        "$XDG_CONFIG_HOME/gtk-4.0/dank-colors.css" 2>/dev/null | grep -oE '#[0-9a-fA-F]{6}')
    if [[ -n $kv_primary && -n $css_accent && ${kv_primary,,} != "${css_accent,,}" ]]; then
        note "Dux's exported GTK palette ($css_accent) is not the live theme ($kv_primary): GTK apps follow the stale export"
    fi
    if [[ $COMPOSITOR == niri && $NIRI_BORDER_MODE != off && -f $NIRI_DIR/dms/colors.kdl ]]; then
        got_niri=$(niri_dms_active_color border || true)
        if [[ -n $kv_primary && -n $got_niri && ${kv_primary,,} != "${got_niri,,}" ]]; then
            note "Dux's exported Niri palette ($got_niri) is not the live theme ($kv_primary): Niri border follows the stale export"
        fi
    fi
    return 0
}

# 5. Uniform list backgrounds can only be guaranteed on surfaces the plugin
#    owns. A user-made copy of the paired Kvantum theme shadows both the system
#    theme and anything we could generate, so if it stripes, say so and name it.
verify_uniform_list_bg() {
    [[ $UNIFORM_LIST_BG == true ]] || return 0
    local dir cfg base alt
    if [[ -n $KVANTUM_PAIR_THEME ]]; then
        dir="$XDG_CONFIG_HOME/Kvantum/$KVANTUM_PAIR_THEME"
        cfg="$dir/$KVANTUM_PAIR_THEME.kvconfig"
        if [[ -f $cfg && ! -f $dir/$UNIFORM_MARKER ]]; then
            base=$(sed -n 's/^base\.color=//p' "$cfg" | head -n 1)
            alt=$(sed -n 's/^alt\.base\.color=//p' "$cfg" | head -n 1)
            # alt == base is not enough under transparent_dolphin_view: the
            # normal rows show the window there, and only a fully transparent
            # alternate vanishes against it.
            if [[ -n $alt && ${alt,,} != '#00000000' ]] && \
               { [[ $alt != "$base" ]] || grep -q '^transparent_dolphin_view=true' "$cfg"; }; then
                note "your own copy of Kvantum theme '$KVANTUM_PAIR_THEME' ($cfg) keeps alternating list colours; edit or remove it"
            fi
        fi
    fi
    # Apps that pin a scheme per-app read Dux's files directly. This run just
    # equalised them, so a striped one here means something regenerated it
    # behind us and pinned apps (e.g. Dolphin) stripe until the next apply.
    local f normal alternate
    if [[ $APPLY_MATUGEN_COLORS == true ]]; then
        for f in "$XDG_DATA_HOME"/color-schemes/DankMatugen*.colors; do
            [[ -f $f ]] || continue
            normal=$(awk '/^\[/{v=($0=="[Colors:View]")} v && index($0,"BackgroundNormal=")==1 {print substr($0,18); exit}' "$f")
            alternate=$(awk '/^\[/{v=($0=="[Colors:View]")} v && index($0,"BackgroundAlternate=")==1 {print substr($0,21); exit}' "$f")
            [[ -n $normal && -n $alternate && $alternate != "$normal" ]] \
                && note "${f##*/} keeps alternating list colours: apps pinned to it stripe in every new view"
        done
    fi
    return 0
}

# 6. kdeglobals carries a full copy of the scheme's [Colors:*] sections. The
#    refresh above keeps it in step; if it still disagrees after this run,
#    something else rewrote it behind us.
verify_kdeglobals_colors() {
    local kdeglobals="$XDG_CONFIG_HOME/kdeglobals" want got
    [[ -f $kdeglobals && -f $SCHEME_SOURCE ]] || return 0
    want=$(awk '/^\[/{v=($0=="[Colors:View]")} v && index($0,"BackgroundNormal=")==1 {print substr($0,18); exit}' "$SCHEME_SOURCE")
    got=$(awk '/^\[/{v=($0=="[Colors:View]")} v && index($0,"BackgroundNormal=")==1 {print substr($0,18); exit}' "$kdeglobals")
    [[ -z $got || -z $want || $got == "$want" ]] \
        || note "kdeglobals [Colors:View] ($got) does not match ${SCHEME_SOURCE##*/} ($want): KDE apps are painting a stale palette"
    return 0
}

# 7. Other appearance tools do not coordinate with anyone. Their mere presence
#    means the next thing the user clicks can undo this run. Report, never touch.
detect_foreign_writers() {
    local cfg="${XDG_CONFIG_HOME:-$HOME/.config}" f
    [[ -e $cfg/nwg-look ]] && note "nwg-look config present ($cfg/nwg-look) — it rewrites gsettings and gtk4 symlinks behind us"
    [[ -e $cfg/lxappearance ]] && note "lxappearance config present — it rewrites gtk settings.ini behind us"
    # Only live scripts count: a commented-out line does nothing, and a *.bak
    # copy is never executed. Flagging either turns this check into noise.
    while IFS= read -r f; do
        [[ $f == *.bak* || $f == *~ ]] && continue
        grep -qE '^[[:space:]]*gsettings set org\.gnome\.desktop\.interface' "$f" \
            && note "$f sets the GTK theme behind us"
    done < <(find "$cfg/variety/scripts" -maxdepth 1 -type f 2>/dev/null)
    return 0
}

if ! $DRY_RUN; then
    # Filesystem-only checks: safe without a session, so they run in tests too.
    report_broken_links
    verify_theme_assets
    verify_uniform_list_bg
    [[ $SYNC_KDE == true && $APPLY_MATUGEN_COLORS == true ]] && verify_kdeglobals_colors
    detect_foreign_writers
    if [[ $NO_RUNTIME != true ]]; then
        command -v gsettings >/dev/null 2>&1 && verify_gsettings
        command -v fc-match  >/dev/null 2>&1 && verify_fontconfig
    fi
    if (( RECONCILE_ISSUES == 0 )); then
        log "reconcile: clean"
    else
        log "reconcile: $RECONCILE_ISSUES issue(s) above"
    fi
fi

# Niri include last: the shell applies a newly chosen cursor right after this
# process exits and rewrites niri/dms/cursor.kdl. Writing the include here keeps
# both writes inside one of Niri's config-watch intervals, so a wallpaper change
# costs one reload from this side instead of two.
if [[ $WRITE_NIRI_INCLUDE == true ]]; then
    write_niri_env_include
fi

log "Synchronized mode=$MODE gtk=${GTK_THEME:-preserved} qt=$QT_PLATFORM_THEME qt-route=$QT_SYNC_ROUTE${NATIVE_PAIR_STYLE:+ native-pair=$NATIVE_PAIR_STYLE}${KVANTUM_PAIR_THEME:+ kvantum-pair=$KVANTUM_PAIR_THEME} font='$FONT'/$FONT_SIZE mono='$MONO_FONT'/$MONO_SIZE icons=${ICON_THEME:-preserved} cursor=${CURSOR_THEME:-preserved}/$CURSOR_SIZE terminal-fonts=$SYNC_TERMINAL_FONTS uniform-lists=$UNIFORM_LIST_BG app-surfaces=${APP_SURFACE_DEPTH}/${APP_SURFACE_TINT}"
