# Testes dos scripts da barra (ping do pi e botões de música), com ping e
# playerctl falsos. Uso: bar-scripts-test.sh <pi-ping.sh> <music.sh>
set -u

pi_ping=$1
music=$2
failures=0
root=$(mktemp -d)
trap 'command rm -rf "$root"' EXIT
mkdir -p "$root/bin"

# ping falso: imprime a linha de resposta, ou falha com $PING_FALHA
cat > "$root/bin/ping" << 'EOF'
#!/bin/sh
[ -n "${PING_FALHA:-}" ] && exit 1
echo "64 bytes from 10.42.1.2: icmp_seq=1 ttl=64 time=3.21 ms"
EOF
# playerctl falso: $STATUS vazio = nenhum player
cat > "$root/bin/playerctl" << 'EOF'
#!/bin/sh
case "$1" in
  status) [ -n "${STATUS:-}" ] || exit 1; echo "$STATUS" ;;
  metadata) [ -n "${STATUS:-}" ] || exit 1; printf '%s\n' "$FAIXA" ;;
esac
EOF
chmod +x "$root/bin/"*

run() {
  PATH=$root/bin:$PATH bash "$@" > "$root/output" 2>&1
}

check() {
  if ! eval "$2"; then
    echo "FALHOU: $1 [$2]"
    sed 's/^/  | /' "$root/output"
    failures=$((failures + 1))
  fi
}

campo() { jq -r ".$1" "$root/output"; }

run "$pi_ping"
check "pi no ar" '[ "$(campo text)" = 3ms ] && [ "$(campo class)" = up ]'

PING_FALHA=1 run "$pi_ping"
check "pi fora" '[ "$(campo text)" = down ] && [ "$(campo class)" = down ]'

export FAIXA="Artista — Música"
STATUS= run "$music" play
check "sem player esconde" '[ "$(campo text)" = "" ] && [ "$(campo class)" = none ]'
STATUS= run "$music" mus
check "sem player esconde o líder" '[ "$(campo text)" = "" ] && [ "$(campo class)" = none ]'

STATUS=Playing run "$music" play
check "tocando mostra pausa" '[ "$(campo text)" = "⏸" ] && [ "$(campo tooltip)" = "Artista — Música" ]'
STATUS=Paused run "$music" play
check "pausado mostra tocar" '[ "$(campo text)" = "▶" ]'
STATUS=Playing run "$music" prev
check "anterior" '[ "$(campo text)" = "⏮" ]'
STATUS=Playing run "$music" next
check "próxima" '[ "$(campo text)" = "⏭" ]'

FAIXA='Rock & "Roll" <live>' STATUS=Playing run "$music" next
check "título com & aspas e <" 'jq -e . "$root/output" > /dev/null && campo tooltip | grep -q "Rock &amp; \"Roll\" &lt;live&gt;"'

if [ "$failures" -gt 0 ]; then
  echo "$failures teste(s) falharam"
  exit 1
fi
echo "bar-scripts: ok"
