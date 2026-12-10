#!/usr/bin/env sh
# Runs the real Plannotator binary with the Matugen Bun preload.
# Put this earlier in PATH than ~/.local/bin (for example as ~/.bin/plannotator).
PRELOAD="$HOME/.config/plannotator/matugen-preload.js"
if [ -f "$PRELOAD" ]; then
  case " ${BUN_OPTIONS:-} " in
    *" --preload $PRELOAD "*) ;;
    *) export BUN_OPTIONS="${BUN_OPTIONS:+$BUN_OPTIONS }--preload $PRELOAD" ;;
  esac
fi
exec "$HOME/.local/bin/plannotator" "$@"
