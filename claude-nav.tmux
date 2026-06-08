#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# tmux-claude-nav — punto de entrada del plugin (lo ejecuta TPM al cargar).
#
# Configura, según las opciones del usuario (con defaults sensatos):
#   · la barra de status con un bloque numerado por panel de Claude,
#   · el atajo del popup,
#   · los atajos de salto.
#
# Opciones (set -g en tu tmux.conf, ANTES de `run tpm`):
#   @claude_nav_position   left | right | off      (default: left)
#   @claude_nav_interval   segundos de refresco     (default: 2)
#   @claude_nav_popup_key   tecla del popup          (default: a)   → prefix + a
#   @claude_nav_jump_key    g | direct               (default: g)
#       g      → prefix + g + número  salta al panel de Claude N
#                (no toca el prefix + número nativo = ir a ventana N)
#       direct → prefix + número      salta al panel de Claude N
#                y prefix + g + número pasa a ser "ir a la ventana N"
#   @claude_nav_color_approval / _waiting / _working / _fg   (colores tmux)
#
# IMPORTANTE: declará este plugin DESPUÉS de los temas que tocan la status line
# (p. ej. catppuccin), para que la barra no quede pisada.
# ─────────────────────────────────────────────────────────────────────────────
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

# Publicamos la ruta real de instalación como opción de tmux. Así los
# instaladores (install-hooks.sh / uninstall-hooks.sh) se pueden invocar sin
# hardcodear rutas: funcionan igual estén en ~/.config/tmux/plugins,
# ~/.tmux/plugins o donde TPM los haya puesto.
tmux set -g @claude_nav_path "$CURRENT_DIR"

get() {
  local v
  v="$(tmux show-option -gqv "$1" 2>/dev/null)"
  if [ -n "$v" ]; then printf '%s' "$v"; else printf '%s' "$2"; fi
}

position="$(get @claude_nav_position left)"
interval="$(get @claude_nav_interval 2)"
popup_key="$(get @claude_nav_popup_key a)"
jump_key="$(get @claude_nav_jump_key g)"
c_app="$(get @claude_nav_color_approval colour220)"
c_wait="$(get @claude_nav_color_waiting colour114)"
c_work="$(get @claude_nav_color_working colour111)"
c_fg="$(get @claude_nav_color_fg colour16)"

# Comando de la barra. Sin -F al setear: el #() se ejecuta en CADA refresh
# (con -F, tmux lo expandiría una sola vez al cargar).
bar="#(CLAUDE_NAV_COLOR_APPROVAL=${c_app} CLAUDE_NAV_COLOR_WAITING=${c_wait} CLAUDE_NAV_COLOR_WORKING=${c_work} CLAUDE_NAV_COLOR_FG=${c_fg} ${CURRENT_DIR}/scripts/bar.sh '#{session_name}')"

tmux set -g status-interval "$interval"

case "$position" in
  left)
    tmux set -g status-left "$bar"
    tmux set -g status-left-length 150
    ;;
  right)
    tmux set -ag status-right "$bar"
    tmux set -g status-right-length 150
    ;;
  off) ;;
esac

# ── Popup (prefix + <popup_key>) ─────────────────────────────
tmux bind-key "$popup_key" display-popup -w 60% -h 40% -E "${CURRENT_DIR}/scripts/popup.sh"

# ── Atajos de salto ──────────────────────────────────────────
if [ "$jump_key" = "direct" ]; then
  # prefix + número → salto al panel de Claude N
  for i in 1 2 3 4 5 6 7 8 9; do
    tmux bind-key "$i" run-shell "${CURRENT_DIR}/scripts/jump.sh $i"
  done
  # prefix + g + número → ir a la ventana N (lo que antes hacía prefix + número)
  tmux bind-key g switch-client -T claude_nav_win
  for i in 1 2 3 4 5 6 7 8 9; do
    tmux bind-key -T claude_nav_win "$i" select-window -t "$i"
  done
else
  # prefix + g + número → salto al panel de Claude N (no toca prefix + número)
  tmux bind-key g switch-client -T claude_nav
  for i in 1 2 3 4 5 6 7 8 9; do
    tmux bind-key -T claude_nav "$i" run-shell "${CURRENT_DIR}/scripts/jump.sh $i"
  done
fi
