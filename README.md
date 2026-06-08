# tmux-claude-nav

Una barra siempre visible en tmux que muestra **todas tus sesiones de [Claude Code](https://claude.com/claude-code)** —en cualquier sesión, ventana o panel— como bloques numerados cuyo color indica el estado, y un atajo para **saltar al instante** a la que te reclama.

```
▸1  2  3   4      ← un bloque por panel de Claude
🔵 🟢 🟡  🟢      (color = estado · ▸ = sesión donde estás parado)
```

| Color | Estado | Significado |
|-------|--------|-------------|
| 🔵 azul | trabajando | Claude está procesando, no lo molestes |
| 🟢 verde | terminó | terminó el turno / te espera |
| 🟡 dorado | aprobación | Claude pidió permiso para usar una herramienta |

El estado se deriva **en tiempo real** del estado real de tmux (no hay daemons ni estado persistente que se desincronice): presencia y trabajando/terminó salen del propio tmux; solo el 🟡 de aprobación usa hooks de Claude Code (opt-in).

## Requisitos

- **tmux** ≥ 3.2 (usa `display-popup` y key-tables)
- **jq** (solo para instalar los hooks de aprobación) — `brew install jq`
- **Claude Code** corriendo dentro de paneles de tmux
- macOS o Linux, bash

## Instalación

Con [TPM](https://github.com/tmux-plugins/tpm), agregá a tu `tmux.conf` (idealmente **después** de los temas que tocan la status line, como catppuccin):

```tmux
set -g @plugin 'jcatenagallo/tmux-claude-nav'
```

Recargá tmux y hacé `prefix + I` para instalar. Listo: ya ves la barra y podés saltar con `prefix + g + número`.

### Indicador 🟡 de aprobación (opt-in)

El color 🟡 necesita 3 hooks en tu `~/.claude/settings.json`. **Es opcional** (sin él tenés 🔵/🟢, solo te perdés el 🟡). Para activarlo, corré una vez (la ruta la resuelve el propio plugin, así que funciona sin importar dónde lo haya instalado TPM):

```sh
"$(tmux show-option -gqv @claude_nav_path)/install-hooks.sh"
```

> **¿Fuera de tmux o el plugin todavía no cargó?** La opción `@claude_nav_path` queda vacía. Usá la ruta directa (cubre instalaciones XDG y clásicas):
> ```sh
> P="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/plugins/tmux-claude-nav"
> [ -d "$P" ] || P="$HOME/.tmux/plugins/tmux-claude-nav"
> "$P/install-hooks.sh"
> ```

Es idempotente, hace backup de tu `settings.json` y no toca ningún otro hook tuyo. Para revertir: `uninstall-hooks.sh` (ver [Desinstalar](#desinstalar)).

## Atajos

Por default:

| Atajo | Acción |
|-------|--------|
| `prefix + g` + `número` | saltar al panel de Claude N de la barra |
| `prefix + a` | popup con la lista detallada (títulos) y salto |

`prefix + número` queda como lo nativo de tmux (ir a la ventana N). Si preferís que `prefix + número` salte directo a Claude (y mover "ir a ventana N" a `prefix + g + número`), ver `@claude_nav_jump_key 'direct'` abajo.

## Configuración

Poné estas opciones en tu `tmux.conf` **antes** de `run tpm`:

```tmux
set -g @claude_nav_position 'left'    # left | right | off   (default: left)
set -g @claude_nav_interval '2'       # segundos de refresco  (default: 2)
set -g @claude_nav_popup_key 'a'      # tecla del popup       (default: a)
set -g @claude_nav_jump_key 'g'       # g | direct            (default: g)
#   g      → prefix + g + número salta a Claude (no toca prefix + número)
#   direct → prefix + número salta a Claude; prefix + g + número va a la ventana N

# Colores (valores de color de tmux):
set -g @claude_nav_color_approval 'colour220'  # 🟡
set -g @claude_nav_color_waiting  'colour114'  # 🟢
set -g @claude_nav_color_working  'colour111'  # 🔵
set -g @claude_nav_color_fg       'colour16'   # texto
```

> **Nota:** `@claude_nav_interval` setea `status-interval`, que afecta el refresco de toda la status line. `position right` puede entrar en conflicto con temas/plugins que reconstruyen `status-right` (catppuccin, continuum); por eso el default es `left`.

## Cómo funciona

- **Presencia**: un panel corre Claude si su `pane_current_command` matchea un patrón de versión (`2.1.165`), que es lo que Claude Code expone como comando del panel.
- **Trabajando vs. terminó**: del primer glifo del `pane_title` — spinner braille (`⠂⠐…`) = trabajando, `✳` = espera. En tiempo real, sin estado guardado.
- **Aprobación**: el título no lo distingue, así que los hooks de Claude Code escriben un flag por panel (`scripts/flag.sh`) cuando se dispara `Notification`/`permission_prompt`, y lo borran en `Stop`/`SessionEnd`. El flag tiene un TTL de 10 min como red de seguridad.

Como presencia y trabajando/terminó no dependen de los hooks, el plugin sigue siendo útil aunque los hooks fallen o no estén instalados.

## Desinstalar

```sh
"$(tmux show-option -gqv @claude_nav_path)/uninstall-hooks.sh"   # quita los hooks (si los instalaste)
```
y sacá la línea `set -g @plugin 'jcatenagallo/tmux-claude-nav'` de tu `tmux.conf`.

## Licencia

[MIT](LICENSE) © Juan Catena
