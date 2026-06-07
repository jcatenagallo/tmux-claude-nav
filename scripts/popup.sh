#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# popup.sh — selector flotante de sesiones de Claude Code.
#
# Misma detección que bar.sh (en tiempo real) pero con título descriptivo de
# cada sesión. Pensado para `tmux display-popup -E`. Apretás el número y saltás
# a esa sesión/ventana/panel.
#
# Estados / colores:
#   🟡 approval → necesita tu aprobación   [prioridad alta]
#   🟢 waiting  → terminó / te espera
#   🔵 working  → Claude está procesando
# ─────────────────────────────────────────────────────────────────────────────
set -u
dir="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-claude-nav"
TTL=600

BOLD=$'\033[1m'; DIM=$'\033[2m'; RESET=$'\033[0m'
YEL=$'\033[33m'; GRN=$'\033[32m'; BLU=$'\033[34m'; GRY=$'\033[90m'

emoji() {
  case "$1" in
    approval) printf '%s' "🟡" ;;
    waiting)  printf '%s' "🟢" ;;
    working)  printf '%s' "🔵" ;;
  esac
}
label() {
  case "$1" in
    approval) printf '%s' "necesita aprobación" ;;
    waiting)  printf '%s' "terminó · te espera" ;;
    working)  printf '%s' "trabajando" ;;
  esac
}

now=$(date +%s)
r_pane=(); r_state=(); r_loc=(); r_title=(); r_prio=()

while IFS=$'\t' read -r pid cmd loc sess title; do
  case "$cmd" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) continue ;;
  esac

  hex2=$(printf '%s' "$title" | head -c2 | xxd -p 2>/dev/null)
  case "$hex2" in
    e2a0|e2a1|e2a2|e2a3) state=working ;;
    *)                    state=waiting ;;
  esac

  flag="$dir/${pid#%}.perm"
  if [ "$state" = "working" ]; then
    [ -f "$flag" ] && rm -f "$flag" 2>/dev/null
  elif [ -f "$flag" ]; then
    fts=$(cat "$flag" 2>/dev/null); fts=${fts:-0}
    if [ $(( now - fts )) -lt "$TTL" ]; then state=approval; else rm -f "$flag" 2>/dev/null; fi
  fi

  clean=$(printf '%s' "$title" | sed -E 's/^[^[:alnum:]]+//')
  [ -z "$clean" ] && clean="(sin título)"

  case "$state" in
    approval) p=0 ;;
    waiting)  p=1 ;;
    working)  p=2 ;;
  esac

  r_pane+=("$pid"); r_state+=("$state"); r_loc+=("$loc")
  r_title+=("$sess ▸ $clean"); r_prio+=("$p")
done < <(tmux list-panes -a -F $'#{pane_id}\t#{pane_current_command}\t#{session_name}:#{window_index}.#{pane_index}\t#{session_name}\t#{pane_title}')

n=${#r_pane[@]}

printf '\n  %sSesiones de Claude%s\n\n' "$BOLD" "$RESET"

if [ "$n" -eq 0 ]; then
  printf '  %sNo hay sesiones de Claude activas.%s\n\n' "$DIM" "$RESET"
  printf '  %sEnter para cerrar…%s' "$GRY" "$RESET"
  read -rsn1 _
  exit 0
fi

order=$(
  i=0
  while [ "$i" -lt "$n" ]; do
    printf '%s:%d\n' "${r_prio[$i]}" "$i"
    i=$(( i + 1 ))
  done | sort -t: -k1,1n -k2,2n | awk -F: '{print $2}'
)

targets=()
k=1
for idx in $order; do
  st="${r_state[$idx]}"
  case "$st" in
    approval) col="$YEL" ;;
    waiting)  col="$GRN" ;;
    working)  col="$BLU" ;;
  esac
  printf '   %s%d%s  %s  %s%-34s%s %s%-20s%s  %s%s%s\n' \
    "$BOLD" "$k" "$RESET" \
    "$(emoji "$st")" \
    "$col" "${r_title[$idx]}" "$RESET" \
    "$DIM" "$(label "$st")" "$RESET" \
    "$GRY" "${r_loc[$idx]}" "$RESET"
  targets[$k]="${r_pane[$idx]}"
  k=$(( k + 1 ))
done

printf '\n  %s1-%d para saltar · q/Esc para cerrar%s  ' "$GRY" "$(( k - 1 ))" "$RESET"

read -rsn1 key
case "$key" in
  ''|q|$'\e') exit 0 ;;
esac

target="${targets[$key]:-}"
[ -z "$target" ] && exit 0

tmux switch-client -t "$target" 2>/dev/null
tmux select-window -t "$target" 2>/dev/null
tmux select-pane   -t "$target" 2>/dev/null
exit 0
