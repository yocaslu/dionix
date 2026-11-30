# Tela de bloqueio TUI (hyprlock): uma caixa de 1px e cantos retos sobre o
# fundo liso, com usuário, relógio, data, senha, bateria e música.
# `info` é o script das linhas de texto (files/hyprlock/info.sh).
# `fundo` (fundo e caixas) é desenhado antes de `frente` (textos e senha).
{ colors, info }:
let
  rgb = c: "rgb(${builtins.substring 1 6 c})";
  fonte = "JetBrainsMono Nerd Font";
  tamanho = 16;
  # Caixa centrada: 520 x 260
  meiaAltura = 130;

  texto = y: cmd: atualizacao: {
    text = "cmd[update:${toString atualizacao}] ${info} ${cmd}";
    color = rgb colors.base05;
    font_family = fonte;
    font_size = tamanho;
    position = "0, ${toString y}";
    halign = "center";
    valign = "center";
  };
in
{
  fundo.general = {
    # Mantém os espaços das linhas de largura fixa (senão o hyprlock os corta
    # e as linhas curtas ficam centradas em vez de alinhadas à esquerda)
    text_trim = false;
    hide_cursor = true;
    ignore_empty_input = true;
  };

  fundo.background = [
    {
      path = "";
      color = rgb colors.base00;
    }
  ];

  fundo.shape = [
    # A caixa
    {
      size = "520, ${toString (2 * meiaAltura)}";
      color = rgb colors.base00;
      rounding = 0;
      border_size = 1;
      border_color = rgb colors.base02;
      position = "0, 0";
      halign = "center";
      valign = "center";
    }
    # Fundo do título, que apaga a borda atrás dele
    {
      size = "120, 4";
      color = rgb colors.base00;
      rounding = 0;
      border_size = 0;
      position = "-170, ${toString meiaAltura}";
      halign = "center";
      valign = "center";
    }
  ];

  frente.label = [
    # Título na borda superior
    {
      text = " vault76 ";
      color = rgb colors.base0E;
      font_family = fonte;
      font_size = tamanho;
      position = "-170, ${toString meiaAltura}";
      halign = "center";
      valign = "center";
    }
    (texto 80 "topo" 1000)
    (texto 50 "data" 60000)
    (
      texto (-80) "rodape" 5000
      // {
        color = rgb colors.base04;
      }
    )
  ];

  frente.input-field = [
    {
      size = "440, 36";
      position = "0, -10";
      halign = "center";
      valign = "center";
      rounding = 0;
      outline_thickness = 1;
      dots_size = 0.25;
      dots_spacing = 0.3;
      dots_center = false;
      fade_on_empty = false;
      font_family = fonte;
      placeholder_text = "senha ❯";
      fail_text = "senha incorreta";
      capslock_color = rgb colors.base09;
      inner_color = rgb colors.base00;
      outer_color = rgb colors.base02;
      font_color = rgb colors.base05;
      check_color = rgb colors.base0D;
      fail_color = rgb colors.base08;
    }
  ];
}
