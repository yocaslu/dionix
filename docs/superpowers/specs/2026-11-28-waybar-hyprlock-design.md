# Waybar em gavetas e tela de bloqueio TUI (hyprlock)

Data: 2026-11-28. Mudança pequena, decidida em conversa com o usuário.

## Por quê

A barra está cheia demais: o usuário quer economizar espaço agrupando widgets
parecidos em gavetas (como o `sys «` já faz), ver o hardware de relance e ter
controles de música. A tela de bloqueio (swaylock-effects: anel redondo sobre o
print desfocado) não combina com o visual TUI do resto do sistema.

## Waybar (`home/desktop/settings/waybar.nix`, `home/desktop/waybar.nix`, `files/waybar/`)

```
1 2 3                          mus ▶ «  net wifi «  vol ▅ 60% «  hw 12% «  bat ▆ 80%  upd #31  wx 24°  kbd br  ntf ○  14:32  ⏻
                               └ ⏮ ⏸ ⏭   └ pi 3ms · bt   └ lum · idle  └ ram · disk · tmp · pwr
```

- **Sai:** o título da janela (`sway/window`, o centro fica vazio), o `mpd`
  (não há MPD instalado), a `battery#bat2` (o notebook só tem uma bateria) e
  o `group/sys` com o `custom/sys`.
- **Gavetas** (drawer da Waybar, abrem ao passar o mouse, mesmo estilo do
  `sys «` de hoje; o primeiro módulo fica visível):
  - `mus «` — música por MPRIS (`playerctl`; o player é o `spotify_player`).
    Só aparece com um player tocando ou pausado. Filhos: `⏮`, `⏸`/`▶`
    (alterna com o estado), `⏭`, cada um com clique `playerctl previous`,
    `play-pause`, `next`; o tooltip de qualquer um é "Artista — Música".
  - `net «` — visível: rede (Wi-Fi). Filhos: `pi` (ping para `10.42.1.2`, em
    ms; `down` em `base08` quando não responde) e Bluetooth.
  - `vol «` — visível: volume. Filhos: brilho e `idle_inhibitor`.
  - `hw «` — visível: carga da CPU. Filhos: RAM usada, espaço livre em `/`,
    temperatura e perfil de energia. Clique no `hw` abre `alacritty -e btop`.
- **Soltos:** bateria, `upd` (some sem atualização), clima, `kbd`,
  notificações, relógio, bandeja, desligar.
- **tmux** (`home/cli/tmux.nix`): o ping da barra passa de `DietPi`/`10.42.1.10`
  para `pi`/`10.42.1.2`.
- Visual: rótulos `<span alpha='55%'>xxx</span>` e barras `▁…█` como hoje;
  cores só por tokens do tema no `style.css`.

## Tela de bloqueio (hyprlock)

```
┌─ vault76 ───────────────────────────────┐
│ dio@notebook                     14:32  │
│ sex 28/11/2026                          │
│                                         │
│ senha ❯ ••••••••█                       │
│                                         │
│ bat 80% · ♪ Artista — Música            │
└─────────────────────────────────────────┘
```

- **hyprlock** no lugar do swaylock-effects (`programs.hyprlock` do Home
  Manager; PAM `hyprlock` no NixOS, em `workstation.nix`, no lugar do swaylock).
- Fundo liso `base00`; uma caixa retangular, borda 1px (`base02`), cantos retos,
  toda em JetBrainsMono Nerd Font. Título `vault76` na borda superior.
- Conteúdo: `usuário@host` e relógio `HH:MM` na primeira linha; data
  (`dia-da-semana dd/mm/aaaa`) na segunda; campo `senha ❯` com pontos; rodapé
  com bateria e a música atual (`playerctl`, some sem player), atualizados a
  cada poucos segundos.
- Estados: senha errada → borda e texto do campo em `base08`; Caps Lock →
  aviso em `base09`; verificando → `base0D`.
- Cores do tema ativo (`config.dionix.colors`; padrão Catppuccin Mocha), então o
  comando `theme` também muda a tela de bloqueio.
- Todo lugar que chamava `swaylock -f` passa a chamar o hyprlock: `Super+Esc`
  (`sway.nix`), swayidle (timeout, `before-sleep`, `lock`), wlogout e o menu
  `Super+x` (wlr-which-key). O `settings/swaylock.nix` sai.

## Abordagens consideradas (tela de bloqueio)

| | Troca |
|---|---|
| **hyprlock (escolhida)** | Layout livre (caixas, textos de comandos, campo retangular): o único que reproduz o desenho. |
| gtklock + CSS | Caixa e cantos retos por CSS, mas o layout fica preso aos módulos dele; parece formulário GTK. |
| swaylock-effects restilizado | Menor mudança, mas o anel redondo continua e não há caixa nem texto livre. |

## Não objetivos

- Mudar os demais módulos da Waybar além do agrupamento e das remoções acima.
- Bloqueio no XFCE.

## Fica para quem constrói

- Ícones exatos dos filhos e textos dos tooltips (manter o estilo dos rótulos).
- Como o `pi` faz o ping (script `custom` com `ping -c1 -W1`, intervalo ~10 s).
- Validar a config do Sway com o build do `home-files` (as chamadas trocadas).
