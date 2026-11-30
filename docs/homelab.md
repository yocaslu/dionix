# Homelab

Três hosts NixOS, na mesma rede de casa (`10.42.1.0/24`), sem hypervisor e sem containers:

| Host | Máquina | O que roda |
|---|---|---|
| `pi` | Raspberry Pi 4, `10.42.1.2` | proxy reverso (HTTPS de tudo), DNS (Technitium), LDAP (lldap), página de status (Gatus), página inicial (Glance), roteador Tailscale da rede de casa e exit node |
| `server` | i7-4790, 32 GB, iGPU HD 4600, `10.42.1.22` | Nextcloud + Collabora + Whiteboard + Talk (sinalização e Janus), Jellyfin, Seerr, suite Arr, qBittorrent, FTP dos jogos do Switch, Prometheus + Grafana |
| `forge` | i5-3470, 12 GB, SSD de 240 GB, `10.42.1.3` (antigo desktop) | sempre ligado, sem interface gráfica: builds (emulação ARM inclusive) e node exporter; Git, segredos, CI, cache, deploy e desenvolvimento nos próximos sub-projetos |

Divisão: o `server` cuida de mídia, Nextcloud e monitoramento e continua suspendendo; o `pi`, de rede, DNS, proxy e LDAP; o `forge` desliga quando ocioso (acorda por Wake-on-LAN) e cuida dos builds, do cache e das atualizações.

O `server` guarda tudo num espelho ZFS de dois HDs de 1 TB (1 TB úteis, aguenta perder um disco); o sistema fica num HD de 500 GB.

```
cliente ──HTTPS──▶ Pi (Nginx, *.vault76.com.br) ──HTTP──▶ server ──▶ ZFS (tank)
Switch ──FTP──▶ server
tailnet ──▶ Pi (rota da 10.42.1.0/24) ──▶ server
```

## Endereços

| Serviço | Endereço |
|---|---|
| Página inicial (status e links dos serviços, acordar as máquinas; também a página inicial do Firefox) | `home.vault76.com.br` (Pi) |
| Nextcloud | `nextcloud.vault76.com.br` |
| Collabora / Whiteboard / Talk | `collabora.` / `whiteboard.` / `talk.` (usados pelo Nextcloud) |
| Jellyfin | `jellyfin.vault76.com.br` |
| Pedidos (Seerr) | `pedidos.vault76.com.br` |
| Sonarr, Radarr, Lidarr, Readarr, Prowlarr, Bazarr | `<nome>.vault76.com.br` |
| qBittorrent | `qbittorrent.vault76.com.br` |
| Grafana | `grafana.vault76.com.br` (painel *Node Exporter Full* já provisionado) |
| Status | `status.vault76.com.br` (Pi) |
| LDAP / DNS | `ldap.` / `dns.vault76.com.br` (Pi) |
| Jogos do Switch (FTP) | `ftp://10.42.1.22`, usuário `switch`, só leitura e só na rede de casa |

## Tailscale

O Pi anuncia a `10.42.1.0/24` (`dionix.tailscaleRouter.routes` em `hosts/pi/default.nix`): de fora, pela tailnet, tudo é alcançado por ele. Aprove a rota e o exit node no painel do Tailscale (*Machines → pi → Edit route settings*) e, em *DNS → Nameservers*, aponte o DNS global para o IP 100.x do Pi.

## Sono do server e do forge

O server suspende (S3) depois de 45 minutos sem uso; o forge desliga (S5, a placa-mãe dele não tem S3) depois de 20 minutos. Os dois acordam sozinhos no próximo acesso, por Wake-on-LAN:

- **Acordar** (`modules/nixos/host-wake.nix`, no Pi): se o host não responde, o Nginx manda o pedido para o `host-wake`, que envia o Wake-on-LAN e mostra "Aguarde: o servidor está ligando". A página recarrega até o serviço voltar (poucos segundos no server, uns 40 a 60 s no forge, que faz um boot completo). Apps (Nextcloud, DAVx5, Jellyfin) recebem 503 com `Retry-After` e também acordam a máquina. O SSH e o FTP do Switch não passam pelo Pi: use *acordar server* em *Máquinas*, na página inicial (`https://home.vault76.com.br/acordar`); o forge acorda em *acordar forge* (`https://home.vault76.com.br/acordar/forge`).
- **Dormir** (`modules/nixos/host-sleep.nix`, no server e no forge): a cada 5 minutos, o `host-sleep` suspende (server) ou desliga (forge) se não houve acesso real pelo proxy (o Gatus e a página inicial não contam), não há conexões abertas nos serviços (vídeo, apps com websocket, SSH, FTP), nada de backup, dump, scrub, build ou deploy rodando, e o Wake-on-LAN está armado. No server, o dump do banco (02:30), o backup (03:00) e o scrub mensal acordam a máquina no horário.
- **Enquanto dormem**: o Gatus mostra os serviços do server como no ar (o Pi responde "dormindo"), mas as checagens TCP de SSH e FTP ficam vermelhas. O Prometheus não coleta (gráficos com buracos), o qBittorrent para de semear e a suíte Arr só busca lançamentos com a máquina ligada.

```sh
journalctl -u host-sleep -n 20      # no server ou no forge: por que dormiu ou não
journalctl -u host-wake -n 20       # no Pi
```

Para desligar o recurso, `dionix.sleep.enable = false` no host (`hosts/server/default.nix`, ou em `modules/nixos/forge.nix` para o forge); o tempo fica em `dionix.sleep.idleMinutes`.

## Forge (antigo desktop)

O antigo desktop foi convertido no lugar, sem reinstalar, no servidor `forge` (`hosts/forge`, papel `modules/nixos/forge.nix`): rede por systemd-networkd (como no server), dois builds por vez com 2 núcleos cada (`max-jobs = 2`, `cores = 2`), daemon do Nix com prioridade `idle`, zram mais um swapfile de 8 GB contra OOM, e o store do Nix contido no SSD (`nh clean` e `min-free`/`max-free`: com menos de 10 GiB livres, o Nix coleta lixo até sobrarem 30 GiB).

Converter o antigo desktop (a reserva de `10.42.1.3` já existe):

1. Da máquina de administração:

   ```sh
   nixos-rebuild boot --flake .#forge --target-host dio@10.42.1.3 --sudo --ask-sudo-password
   ssh -t dio@10.42.1.3 sudo reboot
   ```

   Ou, com acesso local: `sudo nixos-rebuild boot --flake .#forge` e reboot.
2. Depois do reboot: `ssh dio@10.42.1.3` e confira `hostname`, `ip -br a`, `swapon --show` e `nix config show | grep -E 'max-jobs|cores|min-free'`.
3. Aplique o server (`nixos-rebuild switch --flake .#server …`) para o Prometheus coletar o forge, e confira `forge` em *Status → Targets*.

O forge usa o Technitium do Pi como DNS (como o server), e `resolvectl query pi.vault76.com.br` nele deve dar `10.42.1.2`. O forge não aceita as rotas da tailnet (`--accept-routes=false`, como o Pi): a rede de casa que o Pi anuncia faria as respostas para a `10.42.1.0/24` saírem pelo Tailscale, e o forge sumiria da rede. Se ele ainda estiver sem a config nova, `sudo tailscale set --accept-routes=false` no console resolve na hora.

O `boot` só troca o sistema no próximo boot. Se a rede não subir (o antigo desktop usava NetworkManager), a geração anterior continua no menu do systemd-boot, mas para escolhê-la é preciso monitor e teclado.

### Sono, atualizações e cache do forge

O forge desliga sozinho (ver acima) e só liga quando alguém o usa ou quando há atualização para compilar:

- **Atualização** (`modules/nixos/update-watch.nix` no Pi, `modules/nixos/forge-update.nix` no forge): o Pi confere o canal `nixos-26.05` todo dia às 10h. Se ele andou, marca "pendente" e acorda o forge. O `forge-update` roda 1 minuto depois do boot e a cada 15 minutos, só entre 8h e 22h: atualiza o `flake.lock` na branch `atualizacao/flake-lock`, compila `notebook`, `forge`, `server` e `pi`, abre (ou atualiza) o PR no GitHub e, quando a `main` muda, aplica a `main` em si mesmo com `nixos-rebuild boot`. O estado aparece em `https://pi.vault76.com.br/forge/estado` e no módulo `upd` da Waybar do notebook. Uma revisão que falhou só é tentada de novo quando o canal anda ou pelo clique no widget. Um build sem resposta do forge por mais de 6 h (o `forge-update` tem `TimeoutStartSec = 6h` e avisa `falhou` no TERM) vira `falhou` no Pi. Se o `flake update` não muda o `flake.lock` (a `main` já tem o nixpkgs do canal, por exemplo depois de um `syu`), o forge fecha o PR aberto e avisa `POST /forge/em-dia` (só o IP do forge): o estado volta a `nada` e essa revisão não é tentada de novo.
- **O forge segue a `main` sozinho**: um deploy manual com `--target-host` a partir de outra branch é substituído no próximo ciclo.
- **Cache** (`modules/nixos/forge-cache.nix`): o store do forge é servido por Harmonia em `https://cache.vault76.com.br`. Com o forge desligado, o Pi responde 404 (o notebook segue para o cache oficial, sem acordar nada): o upstream `forge-cache` do Nginx marca o forge como fora após a primeira falha (`max_fails=1`, 30 s) e passa a um backup que recusa na hora, então só o primeiro pedido espera até 500 ms. O notebook consulta o cache do forge depois do oficial (`?priority=50`), só para o que falta lá. O notebook só passa a usar esse cache depois que `cachePublicKey` é preenchida.
- **Logs**: `journalctl -u forge-update` (forge), `journalctl -u update-watch` e `journalctl -u update-watch-conferir` (Pi).

Passos manuais:

1. No forge, antes do primeiro boot com a config nova, crie `/var/lib/secrets/github-token`: token fine-grained, só no repositório `yocaslu/dionix`, com permissões *Contents* e *Pull requests* (leitura e escrita).
2. Depois do primeiro boot do forge, copie `/var/lib/secrets/cache-key.pub` para `cachePublicKey` em `modules/nixos/homelab.nix` (commit pequeno) e aplique o notebook.
3. Ordem de aplicação: **Pi antes do server** (o server passa a chamar `/sono/server/…`, que só o Pi novo atende); depois forge, server e notebook. O diretório de estado do Pi mudou de `server-wake` para `host-wake`, então a marca "dormindo" do server se perde nesse deploy: o Gatus pode mostrar os serviços do server fora do ar por pouco tempo, até ele acordar ou dormir de novo.
4. Confira o cache com o forge desligado: `curl -s -o /dev/null -w '%{http_code} %{time_total}' https://cache.vault76.com.br/nix-cache-info` deve dar `404` em menos de 1 s (os seguintes, instantâneos), e o forge continua desligado.

## 1. Rede

No roteador da operadora, reserve por DHCP:

| IP | Para |
|---|---|
| `10.42.1.2` | Pi |
| `10.42.1.3` | forge: o MAC da rede cabeada (DHCP em qualquer porta Ethernet) |
| `10.42.1.22` | server: o **MAC da rede onboard** (`eno1`, `64:1c:67:73:ae:b1`; o server pega IP por DHCP em qualquer porta Ethernet) |

## 2. Instalar o server (HD gravado no forge)

O server não instala a si mesmo: o HD de 500 GB é gravado no forge, ligado por SATA, com o `server-bootstrap` (só rede e SSH). O HD é de 3,5" e precisa de 12 V, então não funciona num adaptador USB simples no notebook. Com o HD de volta no server, o pool é criado lá e a configuração completa é aplicada por SSH. Os serviços só sobem depois que o pool existe.

> **Apaga o HD de 500 GB (passo 2) e os dois HDs de 1 TB (passo 4).** Tudo que estiver neles se perde.

**No forge** (pelo SSH, com o repositório clonado nele):

1. **Chave SSH.** A máquina de onde você administra precisa entrar no server. Confira se a chave dela (`cat ~/.ssh/*.pub`) está em `openssh.authorizedKeys.keys`, no `modules/nixos/common.nix`; se não estiver, crie uma (`ssh-keygen -t ed25519`) e adicione a pública.

2. **Grave o HD.** Com o forge desligado, ligue o HD na SATA. Depois, ache o ID dele pelo tamanho e pelo modelo, e use sempre o caminho `by-id`:

   ```sh
   lsblk -o NAME,SIZE,TRAN,MODEL,SERIAL          # ~465G
   ls -l /dev/disk/by-id/ | grep ata-

   sudo nix run github:nix-community/disko/latest#disko-install -- \
     --flake .#server-bootstrap \
     --disk sistema /dev/disk/by-id/ata-…
   ```

   O flake só enxerga arquivos no git: dê `git add` no que for novo antes de gravar. Desligue o forge e passe o HD para o server.

**No server**, com o HD na SATA, o firmware em modo UEFI (CSM desligado) e o HD como primeiro no boot, depois de reservar o IP (seção 1):

3. **Primeiro acesso e senha.** Se a máquina não aparecer na rede, ligue monitor e teclado: o login local pede senha, que ainda não existe, então regrave o HD ou use um pendrive do NixOS para investigar.

   ```sh
   ssh -t dio@10.42.1.22 sudo passwd dio
   ```

   Faça isso antes do passo 5: o `.#server` volta a pedir a senha no sudo.

4. **Crie o pool.** Veja os IDs e os coloque em `hosts/server/tank.nix`. Confira os tamanhos: os de 1 TB, nunca o de 500 GB.

   ```sh
   ssh dio@10.42.1.22 'lsblk -o NAME,SIZE,MODEL,SERIAL; ls -l /dev/disk/by-id/ | grep -v part'
   ```

   Depois, da máquina de administração (o disko mostra os discos e pede confirmação; o `--override-input` usa o ZFS do próprio sistema):

   ```sh
   scp hosts/server/tank.nix dio@10.42.1.22:
   ssh -t dio@10.42.1.22 'sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest --override-input nixpkgs nixpkgs -- --mode destroy,format,mount tank.nix && sudo zpool export tank'
   ```

5. **Ajustes da máquina.** Compare a detecção real com `hosts/server/hardware-configuration.nix` e traga o que faltar (sem `fileSystems`/`swapDevices`). Confira o endereço da GPU (`lspci | grep VGA`; a iGPU é `00:02.0`) e, se for outro, ajuste o `device` do Jellyfin em `modules/nixos/media.nix`.

   ```sh
   ssh dio@10.42.1.22 'nixos-generate-config --show-hardware-config; lspci | grep VGA'
   ```

6. **Aplique a configuração completa**, da máquina de administração, e faça commit dos IDs e dos ajustes:

   ```sh
   nixos-rebuild switch --flake .#server --target-host dio@10.42.1.22 --sudo --ask-sudo-password
   ```

Atualizações depois, de qualquer máquina com a chave SSH:

```sh
nixos-rebuild switch --flake .#server --target-host dio@10.42.1.22 --sudo --ask-sudo-password
```

## 3. Primeiro boot

Os segredos são gerados em `/var/lib/secrets` (nada vai para o repositório):

| Arquivo | Para quê |
|---|---|
| `nextcloud-admin-pass` | senha do `admin` do Nextcloud |
| `grafana-admin-pass` | senha do `admin` do Grafana |
| `talk-*`, `whiteboard.env`, `grafana-secret-key` | usados só pelos serviços |

Crie à mão:

```sh
# Senha do usuário "switch" do FTP (hash SHA-512); depois, aplique de novo a configuração
nix shell nixpkgs#mkpasswd -c mkpasswd -m sha-512 | sudo install -Dm600 /dev/stdin /var/lib/secrets/switch-ftp.hash
```

E os do backup ([`docs/backup.md`](backup.md)).

No Pi, crie à mão (com `read -rs`, a senha não fica no histórico do shell):

```sh
sudo install -d -m700 /var/lib/secrets
# Senha do admin do lldap
read -rs p && sudo install -Dm600 /dev/stdin /var/lib/secrets/lldap-admin-pass <<< "$p"
# Token da Cloudflare para o certificado (Zone → DNS → Edit em vault76.com.br)
read -rs t && sudo install -Dm600 /dev/stdin /var/lib/secrets/acme.env <<< "CF_DNS_API_TOKEN=$t"
```

**DNS.** O `technitium-zona.service` cria no Technitium a zona `vault76.com.br` com o curinga `*` → `10.42.1.2` (e `@`, `server`, `pi`), a partir de `dionix.dns` em `hosts/pi/default.nix`. Ele precisa de um token da API. Troque a senha padrão do painel (`admin`/`admin`), gere o token em *Administration → Sessions → Create Token* e grave-o no Pi:

```sh
read -rs t && sudo install -Dm600 /dev/stdin /var/lib/secrets/technitium-token <<< "$t"
sudo systemctl restart technitium-zona && journalctl -u technitium-zona -n 3
```

Na Cloudflare, crie o mesmo curinga, para quem não usa o Pi como DNS (o próprio server, o roteador, celulares fora da tailnet): *DNS → Records → Add*, tipo `A`, nome `*`, IP `10.42.1.2`, **DNS only** (nuvem cinza). Ele só funciona dentro de casa ou pela tailnet, porque o IP é da rede local.

O Pi não deve usar o MagicDNS (`--accept-dns=false`). Se um `tailscale up` manual desfez isso (`/etc/resolv.conf` com `100.100.100.100`), rode `sudo systemctl restart tailscaled-set`.

Confira:

```sh
zpool status tank          # espelho ONLINE nos dois discos
vainfo --display drm --device /dev/dri/by-path/pci-0000:00:02.0-render   # VA-API da iGPU
```

**Wake-on-LAN.** Na BIOS do server, ative *Wake on LAN* / *Power On by PCI-E* e desligue *ErP* / *Deep Sleep* (com eles, a placa de rede fica sem energia). Depois confira e teste, primeiro com a suspensão e depois com o desligamento:

```sh
ssh dio@10.42.1.22 'ethtool eno1 | grep Wake-on; cat /sys/power/mem_sleep'   # "Wake-on: g" e "[deep]"
ssh -t dio@10.42.1.22 sudo systemctl suspend      # ou: sudo poweroff
ssh dio@10.42.1.2 nix run nixpkgs#wakeonlan -- -i 10.42.1.255 64:1c:67:73:ae:b1
```

O server deve voltar a responder em segundos (suspenso) ou em um a três minutos (desligado).

## 4. Ligar os serviços pelos painéis

**Nextcloud**: Collabora, Whiteboard, Talk e a pasta *Jogos do Switch* são configurados sozinhos (`nextcloud-apps-config.service`). Confira em *Administração → Talk* que o servidor de sinalização aparece com ✔. Para o login pelo lldap, ative o app *LDAP user and group backend*:

| Campo | Valor |
|---|---|
| Servidor | `ldaps://ldap.vault76.com.br`, porta `6360` |
| Usuário (bind) | `uid=nextcloud,ou=people,dc=vault76,dc=com,dc=br` (crie no lldap, grupo `lldap_strict_readonly`) |
| Base | `dc=vault76,dc=com,dc=br` |
| Filtro de usuários | `(&(objectClass=person)(memberOf=cn=nextcloud,ou=groups,dc=vault76,dc=com,dc=br))` |
| Atributo de login | `uid` ou `mail` |

**qBittorrent**: a senha temporária do `admin` aparece em `journalctl -u qbittorrent` no primeiro start; troque em *Opções → WebUI*. Crie as categorias `filmes`, `series`, `musica` e `livros` (vão para `/srv/data/torrents/<categoria>`) e `switch` com o caminho `/srv/data/games/switch`.

**Prowlarr**: indexadores e, em *Settings → Apps*, o Sonarr, o Radarr, o Lidarr e o Readarr (`http://localhost:<porta>` e a API key de cada um). Para indexadores atrás da Cloudflare, use o FlareSolverr (`http://localhost:8191`).

**Sonarr / Radarr / Lidarr / Readarr**: *Download Client* → qBittorrent em `localhost:8081` com a categoria correspondente; *Root Folder* em `/srv/data/media/<categoria>`.

**Jellyfin**: bibliotecas em `/srv/data/media/{filmes,series,musica}`. A transcodificação na iGPU já vem configurada. Login pelo lldap: plugin *LDAP Authentication* (mesmos dados do Nextcloud).

**Seerr**: conecte ao Jellyfin (`http://localhost:8096`), ao Sonarr e ao Radarr. **Bazarr**: ao Sonarr e ao Radarr.

**Jogos do Switch**: torrents na categoria `switch` caem em `/srv/data/games/switch`, que aparece no Nextcloud (*Jogos do Switch*, grupo `admin`) e no FTP. No Switch, no gerenciador que você usar (DBI, Tinfoil, Goldleaf…), adicione uma fonte FTP: host `10.42.1.22`, porta `21`, usuário `switch`, modo passivo.

**Grafana**: o Prometheus já é a fonte de dados. Painéis prontos: *Dashboards → New → Import* → `1860` (Node Exporter Full) e um de ZFS (procure "ZFS" em grafana.com/dashboards).

## Observações

- **Snapshots do ZFS**: a cada hora (24), dia (14) e mês (3), em `tank/data` e `tank/nextcloud`. Arquivo apagado: copie de `/srv/data/.zfs/snapshot/<snapshot>/…`.
- **Disco com defeito**: o pool continua funcionando com um disco. `zpool status` mostra qual falhou; troque e rode `zpool replace tank <antigo> /dev/disk/by-id/<novo>`.
- **Readarr**: descontinuado pelos autores em 2025. O pacote continua no nixpkgs, mas sem atualizações; se parar de funcionar, remova-o de `media.nix`.
- **iGPU HD 4600**: decodifica H.264, MPEG-2 e VC-1 e codifica H.264. HEVC, VP9 e AV1 ficam com a CPU.
- **Chamadas do Talk** funcionam em casa e pela tailnet. Para liberar pela internet, seria preciso um TURN com IP público e portas abertas no roteador.
- **Torrents**: para receber conexões de entrada, encaminhe a porta `51413` (TCP/UDP) no roteador para `10.42.1.22`.
- **NUT (servidor para o Tinfoil)**: pausado. O pacote (`pkgs/nut`) e o módulo (`modules/nixos/switch-nut.nix`) ficam no repositório; para voltar, importe o módulo no `server` e adicione `nut` ao proxy do Pi (com `basicAuthFile`, porque o NUT não tem login próprio).
