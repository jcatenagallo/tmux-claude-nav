#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# flag.sh — marca/borra el flag de "esperando tu aprobación" de un panel.
#
# El estado trabajando/terminó de la barra se deriva en tiempo real del título
# del panel. Lo único que el título no distingue es "Claude pidió permiso para
# usar una herramienta": ese caso lo marcamos acá vía los hooks de Claude Code,
# con un archivo-flag por panel.
#
# Uso (desde los hooks de Claude Code — ver install-hooks.sh):
#   flag.sh set     ← Notification  (lee stdin; flag solo si permission_prompt)
#   flag.sh clear   ← Stop / SessionEnd  (Claude dejó de esperar permiso)
#
# Identifica el panel por $TMUX_PANE. No-op si Claude no corre dentro de tmux.
# ─────────────────────────────────────────────────────────────────────────────
action="$1"

[ -z "$TMUX_PANE" ] && exit 0
[ -z "$action" ] && exit 0

dir="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-claude-nav"
flag="$dir/${TMUX_PANE#%}.perm"

case "$action" in
  set)
    # Solo nos interesa el prompt de permiso. idle u otros tipos no marcan nada.
    if command -v jq >/dev/null 2>&1; then
      ntype=$(jq -r '.notification_type // empty' 2>/dev/null)
      [ "$ntype" = "permission_prompt" ] || exit 0
    fi
    mkdir -p "$dir" 2>/dev/null
    date +%s > "$flag"
    ;;

  clear)
    rm -f "$flag"
    ;;
esac

exit 0
