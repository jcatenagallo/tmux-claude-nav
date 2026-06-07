#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# uninstall-hooks.sh — quita los hooks que instaló install-hooks.sh.
#
# Elimina de ~/.claude/settings.json únicamente las entradas que apuntan a
# scripts/flag.sh de este plugin; deja intacto todo lo demás. Hace backup.
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
FLAG="${CURRENT_DIR}/scripts/flag.sh"
SETTINGS="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"

if ! command -v jq >/dev/null 2>&1; then
  echo "✗ Falta 'jq'." >&2; exit 1
fi
if [ ! -f "$SETTINGS" ]; then
  echo "Nada que hacer: no existe $SETTINGS"; exit 0
fi

CMD_SET="${FLAG} set"
CMD_CLEAR="${FLAG} clear"

backup="${SETTINGS}.bak.$(date +%Y%m%d%H%M%S)"
cp "$SETTINGS" "$backup"

tmp="$(mktemp)"
jq \
  --arg set "$CMD_SET" \
  --arg clear "$CMD_CLEAR" '
  def purge($event):
    if (.hooks[$event]?) then
      .hooks[$event] |= map(select(
        ((.hooks // []) | map(.command)) as $cmds
        | ($cmds | index($set)) == null and ($cmds | index($clear)) == null
      ))
    else . end;
  if (.hooks?) then (purge("Notification") | purge("Stop") | purge("SessionEnd"))
  else . end
' "$SETTINGS" > "$tmp"

if ! jq empty "$tmp" 2>/dev/null; then
  echo "✗ JSON inválido tras la edición. No se modificó nada. Backup: $backup" >&2
  rm -f "$tmp"; exit 1
fi

mv "$tmp" "$SETTINGS"
echo "✓ Hooks de tmux-claude-nav removidos de $SETTINGS"
echo "  backup: $backup"
