# Waybar em gavetas e hyprlock — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Waybar com as gavetas `mus`, `net`, `vol` e `hw` (sem título, sem `mpd`, `bat2` e `sys`), ping do `pi` na Waybar e no tmux, e tela de bloqueio TUI no hyprlock no lugar do swaylock-effects.

**Architecture:** só Home Manager (`home/desktop`, `home/cli/tmux.nix`) e o PAM em `modules/nixos/workstation.nix`. Scripts da barra seguem o padrão `script` do `waybar.nix` (`writeShellApplication`, shellcheck no build).

**Tech Stack:** Waybar (drawer groups, `custom`), playerctl, hyprlock (`programs.hyprlock` do HM e do NixOS).

**Spec:** `docs/superpowers/specs/2026-11-28-waybar-hyprlock-design.md`

## Global Constraints

- Comentários em português; `nix fmt`; Conventional Commits; commit com `git -c user.name="Lucas Santos" -c user.email="fdscomvc69@gmail.com" commit` e `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Cores só pelo tema (`config.dionix.colors` / tokens `@baseXX@` no CSS); visual TUI (cantos retos, bordas de 1px); rótulos `<span alpha='55%'>xxx</span>`.
- Ping do pi: `10.42.1.2`, rótulo `pi`.
- Não rodar `nixos-rebuild switch`.
- Validação: `nix build .#nixosConfigurations.notebook.config.home-manager.users.dio.home-files` e `nix flake check`.

## Review Focus

1. Pi fora do ar → `pi down` em `base08`, sem travar a barra (timeout do ping ≤ 1 s). Teste: `pi-ping` com ping falso falhando (Task 1).
2. Nenhum player aberto → a gaveta `mus` some inteira (os três botões também). Teste: `music` com `playerctl` falso sem player (Task 1).
3. Música com aspas/`&`/`<` no título → tooltip não quebra o JSON nem o Pango. Teste: `music` com título `Rock & "Roll" <live>` (Task 1).
4. Sem bateria ou sem player na tela de bloqueio → rodapé sem lixo (texto vazio em vez de erro). Verificação na Task 2.
5. Toda chamada antiga de `swaylock` trocada (atalho, swayidle, wlogout, which-key). Verificação por `grep` na Task 2.

---

### Task 1: Waybar em gavetas, música, ping do pi e tmux

**Files:**
- Modify: `home/desktop/settings/waybar.nix`, `home/desktop/waybar.nix`, `home/desktop/files/waybar/style.css`, `home/cli/tmux.nix`, `flake.nix`
- Create: `home/desktop/files/waybar/scripts/pi-ping.sh`, `home/desktop/files/waybar/scripts/music.sh`, `home/desktop/files/waybar/scripts/bar-scripts-test.sh`

**Interfaces:**
- `pi-ping.sh` → uma linha JSON da Waybar: no ar `{"text": "<ms>ms", "class": "up", "tooltip": "pi 10.42.1.2"}`; fora `{"text": "down", "class": "down", "tooltip": "pi 10.42.1.2"}`. Host por `PI_HOST` (padrão `10.42.1.2`). `ping -c1 -W1`.
- `music.sh <prev|play|next>` → JSON por botão: texto `⏮` / `⏸` (tocando) ou `▶` (pausado) / `⏭`; `tooltip` "Artista — Música" (escapado para JSON e Pango); sem player → texto vazio (a Waybar esconde o módulo). Usa `playerctl status` e `playerctl metadata --format '{{artist}} — {{title}}'`.
- Waybar:
  - `modules-center = [ ]`.
  - `modules-right`: `group/mus`, `group/net`, `group/vol`, `group/hw`, `battery`, `custom/updates`, `custom/weather`, `sway/language`, `custom/notification`, `clock`, `tray`, `custom/power`.
  - Grupos com o mesmo `drawer` do `group/sys` atual. O líder é o primeiro módulo de cada grupo:
    - `mus`: `custom/mus`, `custom/mus-prev`, `custom/mus-play`, `custom/mus-next`.
    - `net`: `network`, `custom/pi`, `bluetooth`.
    - `vol`: `pulseaudio`, `backlight`, `idle_inhibitor`.
    - `hw`: `cpu`, `memory`, `disk`, `temperature`, `power-profiles-daemon`.
  - O `cpu` tem `on-click = "alacritty -e btop"`. O `disk` mostra o espaço livre em `/`.
  - Saem: `sway/window`, `mpd`, `battery#bat2`, `group/sys`, `custom/sys`.
  - Os botões `custom/mus-*` usam `interval = 2`, `return-type = "json"` e cliques `playerctl previous`, `play-pause` e `next`.
- Check novo `bar-scripts` no `flake.nix`, no estilo do `theme-script`.

- [ ] **Step 1: Testes** (`bar-scripts-test.sh`, `ping`/`playerctl` falsos no PATH):
  - `pi_no_ar`: ping falso imprime `time=3.21 ms` → `"text": "3ms"`, `"class": "up"`.
  - `pi_fora`: ping falso sai 1 → `"text": "down"`, `"class": "down"`.
  - `mus_sem_player`: `playerctl status` sai 1 → `music.sh play` imprime `"text": ""`.
  - `mus_tocando`: status `Playing` → `music.sh play` `"text": "⏸"`; `Paused` → `"▶"`.
  - `mus_escape`: título `Rock & "Roll" <live>` → a saída é JSON válido (`jq -e .`) e o tooltip contém `&amp;` e `&lt;`.
- [ ] **Step 2:** `nix build .#checks.x86_64-linux.bar-scripts` → FAIL.
- [ ] **Step 3:** implementar os scripts, os módulos, os grupos, o CSS (classes `#custom-pi.down` em `@base08@`; cores dos líderes novos; remover `#window`, `#mpd`, `#custom-sys`; `.drawer-child` aplicado aos grupos novos) e o tmux (`@ping_host '10.42.1.2'`, rótulo `pi`).
- [ ] **Step 4:** check → PASS; `home-files` → OK; `nix flake check` → passa.
- [ ] **Step 5:** commit `feat(waybar): gavetas de música, rede, volume e hardware`.

### Task 2: hyprlock no lugar do swaylock

**Files:**
- Create: `home/desktop/settings/hyprlock.nix` (função de `colors`, como os outros `settings/`)
- Modify: `home/desktop/sway.nix` (o `swaylock` vira `hyprlock`; sai o `programs.swaylock`; entra o `programs.hyprlock`), `home/desktop/settings/wlogout.nix`, `home/desktop/settings/wlr-which-key.nix`, `modules/nixos/workstation.nix` (`programs.hyprlock.enable = true` para o PAM; o comentário do swaylock é atualizado)
- Delete: `home/desktop/settings/swaylock.nix`

**Interfaces:**
- Comando de bloqueio: `hyprlock` (o `--immediate` não é necessário). Ele substitui o `swaylock -f` no `Super+Esc`, no swayidle (timeout de 300 s, `before-sleep` e `lock`) e no wlogout `lock`. No which-key fica `p → l` com `pidof hyprlock || hyprlock` em todos os pontos, para não abrir duas telas.
- `settings/hyprlock.nix colors` → attrset para `programs.hyprlock.settings`:
  - **Fundo:** `background` liso `rgb(base00)`.
  - **Caixa:** um `shape` retangular com `rounding = 0`, `border_size = 1` e `border_color` `base02`, centrado.
  - **Labels** (fonte `JetBrainsMono Nerd Font`):
    - título ` vault76 ` sobre a borda;
    - `$USER@$(hostname)`;
    - relógio `cmd[update:1000] date +%H:%M`;
    - data `cmd[update:60000] date '+%a %d/%m/%Y'`;
    - rodapé `cmd[update:5000]` com a bateria (`/sys/class/power_supply/BAT*/capacity`) e a música (`playerctl metadata --format '♪ {{artist}} — {{title}}'`). Vazio quando faltam os dois.
  - **Campo de senha:** `input-field` com `rounding = 0` e `outline_thickness = 1`, placeholder `senha ❯` e pontos. As cores são `outer_color` `base02`, `check_color` `base0D`, `fail_color` `base08` e `capslock_color` `base09`.
  - Todas as cores vêm de `colors` em `rgb(xxxxxx)`.

- [ ] **Step 1:** implementar.
- [ ] **Step 2: Verificar**:
  - `grep -rn swaylock home modules` devolve só comentários históricos, ou nada;
  - `home-files` → OK, e o `~/.config/hypr/hyprlock.conf` gerado tem os 5 labels e o `input-field` com `rounding = 0`;
  - `nix eval .#nixosConfigurations.notebook.config.security.pam.services.hyprlock` existe;
  - `nix flake check` → passa;
  - o `cmd` do rodapé, rodado à mão no notebook sem player, imprime só a bateria.
- [ ] **Step 3:** commit `feat(sway): tela de bloqueio TUI no hyprlock`.
