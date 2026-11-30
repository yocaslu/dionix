#!/usr/bin/env bash
# Linhas da caixa do hyprlock, com largura fixa: na fonte monoespaçada, textos
# centrados de mesma largura ficam alinhados à esquerda dentro da caixa.
#   info.sh topo     "usuário@host                      HH:MM"
#   info.sh data     "sex 28/11/2026"
#   info.sh rodape   "bat 80% · ♪ Artista — Música" (vazio sem bateria nem player)
largura=${LARGURA:-44}

linha() {
  # Corta no limite e completa com espaços (conta caracteres, não bytes)
  local texto=$1
  texto=${texto:0:$largura}
  printf '%s%*s\n' "$texto" $((largura - ${#texto})) ''
}

case "${1:-}" in
  topo)
    quem="${USER:-$(id -un)}@$(cat /proc/sys/kernel/hostname)"
    hora=$(date +%H:%M)
    linha "$(printf '%s%*s' "$quem" $((largura - ${#quem})) "$hora")"
    ;;
  data)
    linha "$(date '+%a %d/%m/%Y')"
    ;;
  rodape)
    partes=()
    for bat in /sys/class/power_supply/BAT*/capacity; do
      [ -r "$bat" ] && partes+=("bat $(cat "$bat")%") && break
    done
    if faixa=$(playerctl metadata --format '{{artist}} — {{title}}' 2>/dev/null) && [ -n "$faixa" ]; then
      partes+=("♪ $faixa")
    fi
    texto=""
    for p in "${partes[@]}"; do
      texto="${texto:+$texto · }$p"
    done
    linha "$texto"
    ;;
esac
