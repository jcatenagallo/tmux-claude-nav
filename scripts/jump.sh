#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# jump.sh — salta al panel de Claude número N de la barra de status.
#
# Lee el mapa número→pane que escribe bar.sh y cambia el cliente a esa
# sesión/ventana/panel. Invocado por el atajo de salto (ver claude-nav.tmux).
#
# Uso: jump.sh <N>
# ─────────────────────────────────────────────────────────────────────────────
n="$1"
nav="${XDG_CACHE_HOME:-$HOME/.cache}/tmux-claude-nav/nav"

[ -z "$n" ] && exit 0
[ -f "$nav" ] || exit 0

target=$(awk -F'\t' -v n="$n" '$1==n {print $2; exit}' "$nav")
[ -z "$target" ] && exit 0

tmux switch-client -t "$target" 2>/dev/null
tmux select-window -t "$target" 2>/dev/null
tmux select-pane   -t "$target" 2>/dev/null
exit 0
