# Waybar config, one module for every host (style: waybar-style.nix). Same layout everywhere:
#   workspaces | clock | [brightness] volume (slider on hover) [microphone, wheel changes the volume] [bluetooth] [network] [temperature] [battery]
# Modules that depend on the hardware are switched on per host with my.waybar.*. CPU, memory and
# disk are not in the bar: the Mod+I popup (system-information-popup, scripts.nix) shows them for a few seconds.
{ config, lib, ... }:

let
  cfg = config.my.waybar;

  sep = "custom/sep";

  # Enabled modules, in layout order.
  right = lib.concatLists [
    (lib.optional cfg.backlight "group/brightness")
    [ "group/audio" ]
    (lib.optional cfg.microphone "group/microphone")
    (lib.optional cfg.bluetooth "bluetooth")
    (
      if cfg.wifiInterface == null && cfg.ethernetInterface == null then [ "network" ]
      else
        lib.optional (cfg.ethernetInterface != null) "network#ethernet"
        ++ lib.optional (cfg.wifiInterface != null) "network#wifi"
    )
    (lib.optional (cfg.temperatureHwmon != null) "temperature")
    (lib.optional cfg.battery "battery")
  ];

  # A separator between modules, but none between the ethernet and the wifi icon.
  isNet = m: lib.hasPrefix "network" m;
  withSeps = lib.foldl'
    (acc: m:
      if acc == [ ] then [ m ]
      else if isNet m && isNet (lib.last acc) then acc ++ [ m ]
      else acc ++ [ sep m ])
    [ ]
    right;

  netCommon = {
    format-wifi = "󰤨";
    format-ethernet = "󰈀";
    format-disconnected = "󰤭";
    tooltip-format-wifi = "{essid} ({signalStrength}%)\n{ifname}: {ipaddr}";
    tooltip-format-ethernet = "{ifname}: {ipaddr}";
    tooltip-format-disconnected = "{ifname}: disconnected";
  };

  # A module with its slider. On a normal PC the slider slides out on hover (drawer). A tablet has no hover, so with
  # touchButtons the slider is always visible.
  withSlider = modules: {
    orientation = "inherit";
    inherit modules;
  } // lib.optionalAttrs (!cfg.touchButtons) { drawer.transition-duration = 250; };

  settings = {
    layer = "top";
    position = "top";
    height = 32;
    spacing = 4;
    modules-left = [ "niri/workspaces" ] ++ lib.optionals cfg.touchButtons [ "custom/term" "custom/grid" "custom/launcher" "custom/on-screen-keyboard" ];
    modules-center = [ "clock" ];
    modules-right = withSeps;

    ${sep} = {
      format = "|";
      tooltip = false;
    };

    "niri/workspaces".format = "{index}";

    # Touch buttons (my.waybar.touchButtons): for a tablet with no keyboard, where the Mod+key bindings cannot be pressed.
    "custom/term" = { format = ""; tooltip = false; on-click = "foot"; };
    "custom/grid" = { format = "󰕰"; tooltip = false; on-click = "~/.local/bin/term-grid 2x2"; };
    "custom/launcher" = { format = "󰀻"; tooltip = false; on-click = "fuzzel"; };
    "custom/on-screen-keyboard" = { format = "󰌌"; tooltip = false; on-click = "~/.local/bin/on-screen-keyboard toggle"; };

    clock = {
      format = "{:%H:%M}";
      format-alt = "{:%a %d %b %Y}";
      # Same shape as the example in the waybar man page. The calendar already has its own month header (calendar.format.months), so no
      # extra title line. <tt> gives a monospace font, which the column alignment of the calendar needs.
      tooltip-format = "<tt>{calendar}</tt>";
      calendar = {
        mode = "month";
        weeks-pos = "left";
        on-scroll = 1;
        format = {
          months = "<span color='#c6d0f5'><b>{}</b></span>";
          days = "<span color='#c6d0f5'>{}</span>";
          weeks = "<span color='#626880'><b>W{}</b></span>";
          weekdays = "<span color='#8caaee'><b>{}</b></span>";
          today = "<span color='#e78284'><b><u>{}</u></b></span>";
        };
      };
      actions = {
        on-click-right = "mode";
        on-scroll-up = "shift_up";
        on-scroll-down = "shift_down";
      };
    };

    # Output volume: the text always visible, the slider revealed on hover (drawer). "orientation": "inherit" keeps
    # the group horizontal inside the horizontal bar (the default is orthogonal to the parent).
    "group/audio" = withSlider [ "pulseaudio" "pulseaudio/slider" ];
    "group/brightness" = withSlider [ "backlight" "backlight/slider" ];
    "group/microphone" = withSlider [ "pulseaudio#mic" "pulseaudio/slider#mic" ];

    "pulseaudio/slider" = {
      min = 0;
      max = 100;
      orientation = "horizontal";
    };

    # Microphone slider: same slider module, aimed at the default input. If it ever moves the speaker volume instead
    # (a bug of waybar 0.15), remove this block and the slider in "group/microphone": the wheel still works.
    "pulseaudio/slider#mic" = {
      target = "source";
      min = 0;
      max = 100;
      orientation = "horizontal";
    };

    pulseaudio = {
      format = "{icon} {volume}%";
      format-muted = "󰝟 muted";
      format-icons.default = [ "󰕿" "󰖀" "󰕾" ];
      on-click = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
      scroll-step = 5;
    };

    # "{format_source}" prints only the input device part.
    "pulseaudio#mic" = {
      format = "{format_source}";
      format-source = "󰍬 {volume}%";
      format-source-muted = "󰍭 muted";
      on-click = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
      # The wheel on the module sets the input volume too.
      on-scroll-up = "wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%+ -l 1.0";
      on-scroll-down = "wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%-";
    };

    backlight = {
      format = "{icon} {percent}%";
      format-icons = [ "󰃞" "󰃟" "󰃠" ];
      scroll-step = 5;
    } // lib.optionalAttrs (cfg.backlightDevice != null) { device = cfg.backlightDevice; };

    "backlight/slider" = {
      min = 0;
      max = 100;
      orientation = "horizontal";
    } // lib.optionalAttrs (cfg.backlightDevice != null) { device = cfg.backlightDevice; };

    bluetooth = {
      format = "󰂯";
      format-connected = "󰂱";
      format-off = "󰂲";
      format-disabled = "󰂲";
      tooltip-format = "{controller_alias}\t{controller_address}\n\n{num_connections} connected";
      tooltip-format-connected = "{controller_alias}\t{controller_address}\n\n{num_connections} connected\n\n{device_enumerate}";
      tooltip-format-enumerate-connected = "{device_alias}\t{device_address}";
      on-click = "blueman-manager";
    };

    battery = {
      states = {
        warning = 30;
        critical = 15;
      };
      format = "{icon} {capacity}%";
      format-charging = "󰂄 {capacity}%";
      # Plugged in but held by the TLP charge thresholds: the kernel reports "Not charging"
      format-plugged = "󰚥 {capacity}%";
      format-full = "󰚥 {capacity}%";
      format-icons = [ "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹" ];
    };

    # CPU package sensor picked by device path, never by thermal_zone number (they change, and
    # thermal_zone0 can be a virtual sensor such as INT3400).
    temperature = {
      hwmon-path-abs = cfg.temperatureHwmon;
      input-filename = "temp1_input";
      format = "{icon} {temperatureC}°C";
      format-icons = [ "󱃃" "󰔏" "󱃂" ];
      critical-threshold = 85;
      interval = 5;
    };

    # Without "interface" waybar follows the default route, which is the static ethernet one even
    # when the cable is unplugged: hosts that know their interfaces get one module each.
    network = netCommon;
    "network#wifi" = netCommon // lib.optionalAttrs (cfg.wifiInterface != null) {
      interface = cfg.wifiInterface;
    };
    "network#ethernet" = netCommon // {
      format-disconnected = "";
    } // lib.optionalAttrs (cfg.ethernetInterface != null) {
      interface = cfg.ethernetInterface;
    };
  };
in
{
  options.my.waybar = {
    backlight = lib.mkEnableOption "brightness module (laptop panel)";
    backlightDevice = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "intel_backlight";
      description = "Backlight device for the brightness module and slider (name in /sys/class/backlight). Null: waybar chooses.";
    };
    microphone = lib.mkEnableOption "microphone module (hosts with a microphone: t480, hp, master)";
    bluetooth = lib.mkEnableOption "bluetooth module";
    battery = lib.mkEnableOption "battery module";
    touchButtons = lib.mkEnableOption "touch buttons on the left of the bar: terminal, 2x2 terminal grid, launcher, on-screen keyboard (the hp tablet)";
    temperatureHwmon = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/sys/devices/platform/coretemp.0/hwmon";
      description = ''
        Directory that holds the hwmon* folder of the CPU package sensor (its temp1_input is read).
        Null = no CPU sensor known on this host: the temperature module is not shown.
      '';
    };
    wifiInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Wi-Fi interface name; with ethernetInterface unset too, one generic network module is used.";
    };
    ethernetInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Ethernet interface name.";
    };
  };

  config.home.file.".config/waybar/config.jsonc".text = builtins.toJSON settings;
}
