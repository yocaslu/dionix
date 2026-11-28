#!/usr/bin/env bash
# Ping do pi para a gaveta "net" da Waybar (JSON). Uma tentativa de até 1 s,
# para a barra não travar com o pi fora do ar.
host=${PI_HOST:-10.42.1.2}

if ms=$(ping -c1 -W1 "$host" 2>/dev/null | sed -n 's/.*time=\([0-9.]*\) ms.*/\1/p') && [ -n "$ms" ]; then
  # Inteiro sem printf %f, que depende da vírgula ou do ponto do locale
  printf '{"text": "%sms", "class": "up", "tooltip": "pi %s"}\n' "${ms%.*}" "$host"
else
  printf '{"text": "down", "class": "down", "tooltip": "pi %s"}\n' "$host"
fi
