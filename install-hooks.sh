#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# install-hooks.sh — registra los hooks de Claude Code que alimentan el
# indicador 🟡 "necesita aprobación".
#
# Esto es OPT-IN y TOCA TU CONFIG DE CLAUDE CODE (~/.claude/settings.json):
# agrega 3 hooks que apuntan a scripts/flag.sh de este plugin:
#   Notification → flag.sh set     (marca cuando Claude pide permiso)
#   Stop         → flag.sh clear    (limpia al terminar el turno)
#   SessionEnd   → flag.sh clear    (limpia al cerrar la sesión)
#
# Es idempotente (no duplica), hace backup, valida el JSON resultante, y no
# toca ningún otro hook tuyo. Para revertir: ./uninstall-hooks.sh
#
# Sin estos hooks el plugin igual funciona: ves 🔵 (trabajando) y 🟢 (terminó),
# solo te perdés el 🟡 (aprobación).
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
FLAG="${CURRENT_DIR}/scripts/flag.sh"
SETTINGS="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"

if ! command -v jq >/dev/null 2>&1; then
  echo "✗ Falta 'jq' (necesario para editar el JSON con seguridad). Instalalo: brew install jq" >&2
  exit 1
fi

CMD_SET="${FLAG} set"
CMD_CLEAR="${FLAG} clear"

mkdir -p "$(dirname "$SETTINGS")"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# Backup con marca de tiempo.
backup="${SETTINGS}.bak.$(date +%Y%m%d%H%M%S)"
cp "$SETTINGS" "$backup"

tmp="$(mktemp)"
jq \
  --arg set "$CMD_SET" \
  --arg clear "$CMD_CLEAR" '
  def ensure($event; $cmd):
    .hooks[$event] = ((.hooks[$event] // [])
      | if any(.[]?; (.hooks // []) | any(.[]?; .command == $cmd))
        then .
        else . + [{"hooks":[{"type":"command","command":$cmd}]}]
        end);
  (.hooks //= {})
  | ensure("Notification"; $set)
  | ensure("Stop";         $clear)
  | ensure("SessionEnd";   $clear)
' "$SETTINGS" > "$tmp"

# Validar antes de pisar.
if ! jq empty "$tmp" 2>/dev/null; then
  echo "✗ El JSON resultante no es válido. No se modificó nada. Backup: $backup" >&2
  rm -f "$tmp"
  exit 1
fi

mv "$tmp" "$SETTINGS"
echo "✓ Hooks instalados en $SETTINGS"
echo "  backup: $backup"
echo "  Reiniciá tus sesiones de Claude Code (o esperá a que relean settings) para que tomen efecto."
