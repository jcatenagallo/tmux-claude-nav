#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# bar.sh — indicadores de sesiones de Claude para la status bar de tmux.
#
# Se ejecuta desde la status line vía #(...) en cada refresh (status-interval).
# Por cada panel de Claude imprime un bloque con el número y el FONDO coloreado
# según el estado:
#   🟡 dorado → necesita tu aprobación
#   🟢 verde  → terminó / te espera
#   🔵 azul   → trabajando
#
# Detección (en tiempo real, sin estado persistente):
#   · presencia → pane_current_command con patrón de versión (ej. "2.1.165"),
#     que es lo que Claude Code expone como comando del panel.
#   · trabajando vs. espera → primer glifo del título (spinner braille vs ✳).
#   · aprobación → flag por panel que dejan los hooks (flag.sh) cuando Claude
#     pide permiso. Tiene precedencia sobre "en espera".
#
# Escribe también <cache>/nav con el mapa "número→pane_id" que consume jump.sh.
#
# Argumento opcional $1 = nombre de la sesión actual del cliente (lo pasa tmux
# como #{session_name}). El bloque de esa sesión se marca con una flecha ▸.
# ─────────────────────────────────────────────────────────────────────────────
set -u
dir="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-claude-nav"
TTL=600
current_sess="${1:-}"

# Colores (sobreescribibles por entorno desde el .tmux, vía opciones de tmux).
BG_APPROVAL="${CLAUDE_NAV_COLOR_APPROVAL:-colour220}"  # dorado
BG_WAITING="${CLAUDE_NAV_COLOR_WAITING:-colour114}"    # verde
BG_WORKING="${CLAUDE_NAV_COLOR_WORKING:-colour111}"    # azul
FG="${CLAUDE_NAV_COLOR_FG:-colour16}"

now=$(date +%s)
out=""
nav_lines=()
k=1

while IFS=$'\t' read -r pid cmd sess title; do
  # ¿Es una sesión de Claude? cmd = patrón de versión semver.
  case "$cmd" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) continue ;;
  esac

  # Estado base por el primer glifo del título.
  hex2=$(printf '%s' "$title" | head -c2 | xxd -p 2>/dev/null)
  case "$hex2" in
    e2a0|e2a1|e2a2|e2a3) state=working ;;   # spinner braille → trabajando
    *)                    state=waiting ;;   # ✳ u otro → terminó / espera
  esac

  flag="$dir/${pid#%}.perm"
  if [ "$state" = "working" ]; then
    [ -f "$flag" ] && rm -f "$flag" 2>/dev/null
  elif [ -f "$flag" ]; then
    fts=$(cat "$flag" 2>/dev/null); fts=${fts:-0}
    if [ $(( now - fts )) -lt "$TTL" ]; then
      state=approval
    else
      rm -f "$flag" 2>/dev/null
    fi
  fi

  case "$state" in
    approval) bg="$BG_APPROVAL" ;;
    waiting)  bg="$BG_WAITING" ;;
    working)  bg="$BG_WORKING" ;;
  esac

  # Marcar el bloque de la sesión donde estoy parado: flecha ▸ antes del número.
  if [ -n "$current_sess" ] && [ "$sess" = "$current_sess" ]; then
    cell="▸${k} "
  else
    cell=" ${k} "
  fi

  out="${out}#[bg=${bg},fg=${FG},bold]${cell}#[default] "
  nav_lines+=("$(printf '%s\t%s' "$k" "$pid")")
  k=$(( k + 1 ))
done < <(tmux list-panes -a -F $'#{pane_id}\t#{pane_current_command}\t#{session_name}\t#{pane_title}')

# Escribir el mapa número→pane (atómico) para jump.sh.
mkdir -p "$dir" 2>/dev/null
if [ "${#nav_lines[@]}" -gt 0 ]; then
  printf '%s\n' "${nav_lines[@]}" > "$dir/nav.$$" 2>/dev/null && mv -f "$dir/nav.$$" "$dir/nav" 2>/dev/null
else
  : > "$dir/nav" 2>/dev/null
fi

printf '%s' "$out"
