# Página inicial do homelab (Glance) em home.<domínio>: o status e o link de
# cada serviço do proxy (dionix.proxy.hosts), por grupo, e os atalhos para
# acordar o server e o forge. Também é a página inicial do Firefox.
#
# Serviço novo no proxy aparece sozinho em "Outros"; para dar nome, grupo e
# ícone, acrescente-o em `catalogo` (ícones: https://dashboardicons.com).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.dionix.homelab) domain;
  port = 8082;
  url = name: "https://${name}.${domain}";

  # Grupos na ordem em que aparecem
  grupos = [
    "Nuvem"
    "Mídia"
    "Downloads"
    "Infraestrutura"
    "Outros"
  ];

  # Nome no proxy → grupo, título e ícone (prefixos do Glance: "di:" para o
  # dashboard-icons, "sh:" para o selfh.st; sem o .png só quando há SVG)
  item = grupo: titulo: icone: { inherit grupo titulo icone; };
  catalogo = {
    nextcloud = item "Nuvem" "Nextcloud" "di:nextcloud";
    collabora = item "Nuvem" "Collabora" "di:collabora-online";
    talk = item "Nuvem" "Talk" "di:nextcloud-talk.png";
    whiteboard = item "Nuvem" "Whiteboard" "sh:excalidraw";
    jellyfin = item "Mídia" "Jellyfin" "di:jellyfin";
    pedidos = item "Mídia" "Pedidos" "di:jellyseerr";
    sonarr = item "Downloads" "Sonarr" "di:sonarr";
    radarr = item "Downloads" "Radarr" "di:radarr";
    lidarr = item "Downloads" "Lidarr" "di:lidarr";
    readarr = item "Downloads" "Readarr" "di:readarr";
    bazarr = item "Downloads" "Bazarr" "di:bazarr";
    prowlarr = item "Downloads" "Prowlarr" "di:prowlarr";
    qbittorrent = item "Downloads" "qBittorrent" "di:qbittorrent";
    grafana = item "Infraestrutura" "Grafana" "di:grafana";
    status = item "Infraestrutura" "Status" "sh:gatus";
    dns = item "Infraestrutura" "DNS" "di:technitium";
    ldap = item "Infraestrutura" "LDAP" "di:lldap";
    cache = item "Infraestrutura" "Cache do forge" "di:nixos";
  };

  # Serviços do proxy, menos a própria página
  servicos = lib.removeAttrs config.dionix.proxy.hosts [ "home" ];
  site =
    name:
    let
      c = catalogo.${name} or (item "Outros" name "");
    in
    {
      inherit (c) grupo;
      valor = {
        title = c.titulo;
        url = url name;
        # Com o host dormindo, o Pi leva alguns segundos para responder
        # "dormindo" (o padrão do Glance, 3 s, daria "Timed Out")
        timeout = "10s";
      }
      // lib.optionalAttrs (c.icone != "") { icon = c.icone; }
      # O sinalizador do Talk responde 404 na raiz
      // lib.optionalAttrs (name == "talk") { check-url = "${url name}/api/v1/welcome"; }
      # Com o forge desligado o cache responde 404 de propósito (hosts/pi)
      // lib.optionalAttrs (name == "cache") { alt-status-codes = [ 404 ]; };
    };
  sites = map site (lib.attrNames servicos);
  doGrupo =
    g: lib.sort (a: b: a.title < b.title) (map (s: s.valor) (lib.filter (s: s.grupo == g) sites));

  monitor = g: {
    type = "monitor";
    title = g;
    cache = "1m";
    sites = doGrupo g;
  };

  # Visual TUI: cantos retos, bordas de 1px e fonte monoespaçada
  estilo = pkgs.writeTextDir "tui.css" ''
    :root {
      --border-radius: 0;
      --font-size-base: 14px;
    }
    * { border-radius: 0 !important; }
    body, input, button {
      font-family: "JetBrainsMono Nerd Font", "JetBrains Mono", monospace !important;
    }
    .widget-content, .search {
      border: 1px solid #45475a !important; /* base02 */
      box-shadow: none !important;
    }
  '';
in
{
  imports = [ ./homelab.nix ];

  services.glance = {
    enable = true;
    settings = {
      server = {
        host = "127.0.0.1";
        inherit port;
        assets-path = "${estilo}";
      };
      branding.hide-footer = true;

      # Catppuccin Mocha (home/cli/colors.nix) em "matiz saturação luminosidade"
      theme = {
        background-color = "240 21 15"; # base00 #1e1e2e
        primary-color = "267 84 81"; # base0E #cba6f7
        positive-color = "115 54 76"; # base0B #a6e3a1
        negative-color = "343 81 75"; # base08 #f38ba8
        contrast-multiplier = 1.2;
        custom-css-file = "/assets/tui.css";
      };

      pages = [
        {
          name = "vault76";
          columns = [
            {
              size = "small";
              widgets = [
                {
                  type = "clock";
                  hour-format = "24h";
                }
                { type = "calendar"; }
                # O server e o forge dormem quando ninguém usa (host-sleep.nix);
                # acessar um serviço já os acorda, e estes atalhos servem para o
                # SSH, o FTP do Switch e o cache
                {
                  type = "bookmarks";
                  title = "Máquinas";
                  groups = [
                    {
                      links = [
                        {
                          title = "acordar server";
                          url = "${url "home"}/acordar";
                        }
                        {
                          title = "acordar forge";
                          url = "${url "home"}/acordar/forge";
                        }
                      ];
                    }
                  ];
                }
              ];
            }
            {
              size = "full";
              widgets = [
                {
                  type = "search";
                  search-engine = "duckduckgo";
                  autofocus = true;
                }
              ]
              ++ map monitor (lib.filter (g: doGrupo g != [ ]) grupos);
            }
          ];
        }
      ];
    };
  };

  dionix.proxy.hosts.home = "http://127.0.0.1:${toString port}";
}
