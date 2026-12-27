# Convertido de dot_config/waybar/config.jsonc (yocaslu/dotfiles)
colors: {
  position = "bottom";
  height = 28;
  spacing = 4;
  modules-left = [
    "sway/workspaces"
    "sway/mode"
    "sway/scratchpad"
  ];
  # Sem o título da janela no centro
  modules-center = [ ];
  # Gavetas (mus, net, vol, hw): só o primeiro módulo fica visível; os outros
  # aparecem ao passar o mouse
  modules-right = [
    "group/mus"
    "group/net"
    "group/vol"
    "group/hw"
    "battery"
    "custom/updates"
    "custom/weather"
    "sway/language"
    "custom/notification"
    "clock"
    "tray"
    "custom/power"
  ];
  "sway/workspaces" = {
    disable-scroll = true;
    all-outputs = true;
    warp-on-scroll = false;
    format = "{name}";
  };
  "sway/mode" = {
    format = "-- {} --";
  };
  "sway/scratchpad" = {
    format = "<span alpha='55%'>scr</span> {count}";
    show-empty = false;
    tooltip = true;
    tooltip-format = "{app}: {title}";
  };
  idle_inhibitor = {
    format = "<span alpha='55%'>idle</span> {icon}";
    format-icons = {
      activated = "off";
      deactivated = "on";
    };
  };
  tray = {
    spacing = 8;
  };
  clock = {
    format = "{:%H:%M}";
    format-alt = "{:%a %d/%m/%Y}";
    tooltip-format = "<tt><small>{calendar}</small></tt>";
    calendar = {
      format = {
        months = "<span color='${colors.base0E}'><b>{}</b></span>";
        weekdays = "<span color='${colors.base03}'>{}</span>";
        today = "<span color='${colors.base08}'><b><u>{}</u></b></span>";
      };
    };
  };
  temperature = {
    critical-threshold = 80;
    format = "<span alpha='55%'>tmp</span> {icon} {temperatureC}°C";
    format-icons = [
      "▁"
      "▂"
      "▃"
      "▄"
      "▅"
      "▆"
      "▇"
      "█"
    ];
  };
  backlight = {
    format = "<span alpha='55%'>lum</span> {icon} {percent}%";
    format-icons = [
      "▁"
      "▂"
      "▃"
      "▄"
      "▅"
      "▆"
      "▇"
      "█"
    ];
  };
  battery = {
    states = {
      warning = 30;
      critical = 15;
    };
    format = "<span alpha='55%'>bat</span> {icon} {capacity}%";
    format-full = "<span alpha='55%'>bat</span> █ 100%";
    format-charging = "<span alpha='55%'>bat</span> ↑ {capacity}%";
    format-plugged = "<span alpha='55%'>bat</span> = {capacity}%";
    format-alt = "<span alpha='55%'>bat</span> {icon} {time}";
    format-icons = [
      "▁"
      "▂"
      "▃"
      "▄"
      "▅"
      "▆"
      "▇"
      "█"
    ];
  };
  power-profiles-daemon = {
    format = "<span alpha='55%'>pwr</span> {icon}";
    tooltip-format = "Power profile: {profile}\nDriver: {driver}";
    tooltip = true;
    format-icons = {
      default = "?";
      performance = "perf";
      balanced = "bal";
      power-saver = "eco";
    };
  };
  network = {
    format-wifi = "<span alpha='55%'>net</span> {icon} {essid} «";
    format-ethernet = "<span alpha='55%'>eth</span> {ipaddr} «";
    tooltip-format = "{ifname} via {gwaddr}";
    tooltip-format-wifi = "{essid} {signalStrength}%\n{ifname} via {gwaddr}";
    format-linked = "<span alpha='55%'>net</span> no ip «";
    format-disconnected = "<span alpha='55%'>net</span> down «";
    # Gerenciadores em TUI numa janela flutuante (regra tui-float no sway.nix)
    on-click = "alacritty --class tui-float -e nmtui";
    format-icons = [
      "▁"
      "▂"
      "▃"
      "▄"
      "▅"
      "▆"
      "▇"
      "█"
    ];
  };
  bluetooth = {
    format = "<span alpha='55%'>bt</span> {status}";
    format-connected = "<span alpha='55%'>bt</span> {device_alias}";
    format-connected-battery = "<span alpha='55%'>bt</span> {device_alias} {device_battery_percentage}%";
    on-click = "alacritty --class tui-float -e bluetui";
    # Desbloqueia o rfkill antes (bloqueado, o bluetoothctl não consegue ligar)
    on-click-right = "rfkill unblock bluetooth; bluetoothctl power toggle";
  };
  pulseaudio = {
    format = "<span alpha='55%'>vol</span> {icon} {volume}%{format_source} «";
    format-bluetooth = "<span alpha='55%'>vol</span> {icon} {volume}% bt{format_source} «";
    format-bluetooth-muted = "<span alpha='55%'>vol</span> mute bt{format_source} «";
    format-muted = "<span alpha='55%'>vol</span> mute{format_source} «";
    format-source = "";
    format-source-muted = " <span alpha='55%'>mic</span> off";
    format-icons = {
      default = [
        "▁"
        "▂"
        "▃"
        "▄"
        "▅"
        "▆"
        "▇"
        "█"
      ];
    };
    on-click = "alacritty --class tui-float -e wiremix";
  };
  "custom/notification" = {
    format = "<span alpha='55%'>ntf</span> {icon}";
    format-icons = {
      notification = "●";
      none = "○";
      dnd-notification = "dnd ●";
      dnd-none = "dnd ○";
      inhibited-notification = "●";
      inhibited-none = "○";
      dnd-inhibited-notification = "dnd ●";
      dnd-inhibited-none = "dnd ○";
    };
    tooltip = false;
    return-type = "json";
    exec-if = "which swaync-client";
    exec = "swaync-client -swb";
    on-click = "swaync-client -t -sw";
    on-click-right = "swaync-client -d -sw";
    escape = true;
  };
  # Gavetas: o primeiro módulo é o visível
  "group/mus" = {
    orientation = "inherit";
    drawer = {
      transition-duration = 300;
      children-class = "drawer-child";
      transition-left-to-right = false;
    };
    modules = [
      "custom/mus"
      "custom/mus-prev"
      "custom/mus-play"
      "custom/mus-next"
    ];
  };
  "group/net" = {
    orientation = "inherit";
    drawer = {
      transition-duration = 300;
      children-class = "drawer-child";
      transition-left-to-right = false;
    };
    modules = [
      "network"
      "custom/pi"
      "bluetooth"
    ];
  };
  "group/vol" = {
    orientation = "inherit";
    drawer = {
      transition-duration = 300;
      children-class = "drawer-child";
      transition-left-to-right = false;
    };
    modules = [
      "pulseaudio"
      "backlight"
      "idle_inhibitor"
    ];
  };
  "group/hw" = {
    orientation = "inherit";
    drawer = {
      transition-duration = 300;
      children-class = "drawer-child";
      transition-left-to-right = false;
    };
    modules = [
      "cpu"
      "memory"
      "disk"
      "temperature"
      "power-profiles-daemon"
    ];
  };
  # Hardware: carga da CPU visível; o clique abre o btop
  cpu = {
    format = "<span alpha='55%'>hw</span> {usage}% «";
    interval = 5;
    tooltip = false;
    on-click = "alacritty -e btop";
  };
  memory = {
    format = "<span alpha='55%'>ram</span> {percentage}%";
    tooltip-format = "{used:0.1f} de {total:0.1f} GiB";
    interval = 10;
  };
  disk = {
    path = "/";
    format = "<span alpha='55%'>disk</span> {free}";
    tooltip-format = "{used} de {total} em {path}";
    interval = 60;
  };
  # Ping do pi (10.42.1.2)
  "custom/pi" = {
    return-type = "json";
    format = "<span alpha='55%'>pi</span> {}";
    interval = 10;
  };
  # Música por MPRIS (spotify_player): líder e botões anterior/tocar/próxima
  "custom/mus" = {
    return-type = "json";
    interval = 2;
    on-click = "playerctl play-pause";
  };
  "custom/mus-prev" = {
    return-type = "json";
    interval = 2;
    on-click = "playerctl previous";
  };
  "custom/mus-play" = {
    return-type = "json";
    interval = 2;
    on-click = "playerctl play-pause";
  };
  "custom/mus-next" = {
    return-type = "json";
    interval = 2;
    on-click = "playerctl next";
  };
  "custom/updates" = {
    exec = "~/.config/waybar/scripts/forge-update.sh";
    return-type = "json";
    format = "<span alpha='55%'>upd</span> {}";
    interval = 1800;
    signal = 8;
    on-click = "alacritty -e ~/.config/waybar/scripts/forge-update.sh --aplicar";
  };
  "custom/weather" = {
    exec = "~/.config/waybar/scripts/weather.sh";
    return-type = "json";
    format = "<span alpha='55%'>wx</span> {}";
    interval = 1800;
    on-click = "alacritty --hold -e ~/.config/waybar/scripts/weather.sh --full";
  };
  "custom/power" = {
    format = "⏻";
    tooltip = false;
    on-click = "wlogout -b 5 -T 440 -B 440";
  };
  "sway/language" = {
    format = "<span alpha='55%'>kbd</span> {short}";
    on-click = "swaymsg input type:keyboard xkb_switch_layout next";
  };
}
