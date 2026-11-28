#!/usr/bin/env bash
# Gaveta "mus" da Waybar (JSON), por MPRIS (playerctl): o líder e os botões.
#   music.sh mus    líder: "mus ▶" / "mus ‖"
#   music.sh prev   ⏮
#   music.sh play   ⏸ tocando, ▶ pausado
#   music.sh next   ⏭
# Sem player aberto, o texto fica vazio e a Waybar esconde o módulo.
# O tooltip de todos é "Artista — Música".

if ! status=$(playerctl status 2>/dev/null) || [ -z "$status" ] || [ "$status" = Stopped ]; then
  printf '{"text": "", "class": "none"}\n'
  exit 0
fi

faixa=$(playerctl metadata --format '{{artist}} — {{title}}' 2>/dev/null)

case "${1:-mus}" in
  prev) texto="⏮" ;;
  next) texto="⏭" ;;
  play) if [ "$status" = Playing ]; then texto="⏸"; else texto="▶"; fi ;;
  *) if [ "$status" = Playing ]; then texto="<span alpha='55%'>mus</span> ▶ «"; else texto="<span alpha='55%'>mus</span> ‖ «"; fi ;;
esac

# Escapa para o Pango (a Waybar interpreta o tooltip como markup) e para o JSON
tooltip=$(printf '%s' "$faixa" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/\\/\\\\/g' -e 's/"/\\"/g')
texto_json=$(printf '%s' "$texto" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')

printf '{"text": "%s", "class": "%s", "tooltip": "%s"}\n' "$texto_json" "${status,,}" "$tooltip"
