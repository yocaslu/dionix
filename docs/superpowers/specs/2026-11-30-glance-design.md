# Página inicial no Glance

Data: 2026-11-30. Mudança pequena, decidida em conversa com o usuário.

## Por quê

A página inicial (`home.vault76.com.br`, homepage-dashboard no Pi) serve para
ver o status dos serviços e abri-los sem digitar a URL. O usuário quer trocá-la
pelo Glance, com visual TUI, e usá-la também como página inicial do Firefox.

## Objetivos

1. Glance no Pi (`services.glance`, NixOS 26.05, Glance 0.8.7) no lugar do
   homepage-dashboard, no mesmo endereço `home.<domínio>`.
2. Status e link de cada serviço do proxy, por grupo (Nuvem, Mídia, Downloads,
   Infraestrutura, Outros), gerados de `dionix.proxy.hosts` como hoje: serviço
   novo no proxy aparece sozinho em "Outros".
3. Visual TUI: cantos retos, bordas de 1px, JetBrainsMono, cores do Catppuccin
   Mocha (a paleta padrão do repositório, `home/cli/colors.nix`).
4. Página inicial do Firefox apontando para ela.

## Não objetivos

- Métricas das máquinas (CPU, memória, disco, temperatura do Prometheus): saem.
- Feeds de notícias e vídeos do YouTube: ficam para depois (o layout deixa
  espaço para eles).

## Desenho

```
┌ vault76 ─────────────────────────────────────────────────────────────┐
│ [ buscar no DuckDuckGo…                                            ] │
├──────────────────┬───────────────────────────────────────────────────┤
│ sáb 28/11 14:32  │ Nuvem                                             │
│                  │ ● Nextcloud   ● Collabora   ● Talk   ● Whiteboard │
│ Máquinas         │ Mídia                                             │
│ ⏻ acordar server │ ● Jellyfin    ● Pedidos                           │
│ ⏻ acordar forge  │ Downloads                                         │
│                  │ ● Sonarr  ● Radarr  ● Lidarr  ● Readarr  …        │
│                  │ Infraestrutura                                    │
│                  │ ● Grafana  ● Status  ● DNS  ● LDAP                │
└──────────────────┴───────────────────────────────────────────────────┘
```

- **Coluna larga:** um widget `monitor` por grupo; cada site com título,
  ícone (dashboard-icons, prefixo `di:` do Glance), link e checagem de status.
  O `catalogo` atual (nome → grupo, título, ícone, descrição) é mantido.
- **Coluna estreita:** relógio/calendário e "Máquinas" com os links
  `home.<domínio>/acordar` (server) e `/acordar/forge` (forge) — os mesmos
  endpoints do `host-wake`, que continuam no vhost `home`.
- **Topo:** busca (DuckDuckGo), útil como página inicial do navegador.
- **Tema:** `theme` do Glance com as cores do Mocha convertidas para HSL
  (fundo `base00`, primária `base0E`, positivo `base0B`, negativo `base08`) e
  `custom-css` para cantos retos, bordas de 1px (`base02`) e a fonte.
- **Firefox:** política do Home Manager (`programs.firefox.policies.Homepage`)
  com `URL = https://home.<domínio>` e abrir a página inicial ao iniciar. A nova
  aba continua a padrão (o Firefox não aceita URL de nova aba por política).
- O módulo `homepage.nix` sai; documentação (README, CLAUDE.md, homelab.md)
  atualizada.

## Escolhas do autor (o usuário pode corrigir)

- Busca no topo com o DuckDuckGo.
- Cores fixas do Mocha (o Glance roda no Pi e não acompanha o comando `theme`
  do notebook).
- Com o server dormindo, os serviços dele aparecem como no ar (o Pi responde
  "dormindo"), como na página atual.

## Fica para quem constrói

- Conversão hex → HSL (função Nix ou valores calculados com comentário).
- Porta do Glance (a atual do homepage é 8082).
- Intervalos de checagem do `monitor`.
