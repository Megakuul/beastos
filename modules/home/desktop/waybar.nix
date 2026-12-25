# The bar: a glass rail with three islands at the top of every monitor. Workspaces and the
# window title on the left, the clock in the middle, and on the right what is
# being shared or recorded, the tray, CPU / memory / GPU load, network,
# bluetooth, volume, battery and the power menu.
{pkgs, ...}: let
  p = import ./palette.nix;

  # A glyph of the Symbols Nerd Font by its code point, e.g. icon "f011".
  icon = code: builtins.fromJSON ''"\u${code}"'';
  tint = color: code: "<span color='${color}'>${icon code}</span>";

  # Load of the first GPU that reports it (amdgpu, i915/xe); prints nothing,
  # which hides the module, where none does.
  gpuLoad = pkgs.writeShellScript "gpu-load" ''
    for f in /sys/class/drm/card*/device/gpu_busy_percent; do
      [ -r "$f" ] && { cat "$f"; exit 0; }
    done
  '';

  # Whether screen-record (niri.nix) is recording.
  recording = pkgs.writeShellScript "recording-status" ''
    pidfile="$XDG_RUNTIME_DIR/screen-record.pid"
    if [ -e "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
      echo '{"text": "${icon "f03d"}  REC", "class": "on", "tooltip": "Recording, click to stop"}'
    else
      echo '{"text": ""}'
    fi
  '';
in {
  programs.waybar = {
    enable = true;
    systemd.enable = true;

    settings.mainBar = {
      layer = "top";
      position = "top";
      height = 36;
      margin-top = 6;
      margin-left = 8;
      margin-right = 8;
      spacing = 0;

      modules-left = ["custom/launcher" "niri/workspaces" "niri/window"];
      modules-center = ["clock"];
      modules-right = [
        "custom/recording"
        "privacy"
        "tray"
        "cpu"
        "memory"
        "custom/gpu"
        "network"
        "bluetooth"
        "pulseaudio"
        "battery"
        "custom/power"
      ];

      "custom/launcher" = {
        format = icon "f313";
        tooltip-format = "Search (SUPER+Space)";
        on-click = "vicinae toggle";
      };

      "niri/workspaces" = {
        format = "{icon}";
        format-icons.default = "";
      };

      "niri/window" = {
        format = "{title}";
        max-length = 60;
        separate-outputs = true;
      };

      clock = {
        format = "{:%a %d %b    %H:%M}";
        format-alt = "{:%A, %d %B %Y    %H:%M:%S}";
        interval = 1;
        tooltip-format = "<tt>{calendar}</tt>";
        calendar = {
          mode = "month";
          weeks-pos = "left";
          format = {
            months = "<span color='${p.accent}'><b>{}</b></span>";
            weeks = "<span color='${p.muted}'>{}</span>";
            weekdays = "<span color='${p.cyan}'>{}</span>";
            today = "<span color='${p.pink}'><b>{}</b></span>";
          };
        };
      };

      "custom/recording" = {
        exec = "${recording}";
        return-type = "json";
        interval = "once";
        signal = 8;
        on-click = "screen-record";
      };

      privacy = {
        icon-size = 14;
        icon-spacing = 6;
        transition-duration = 200;
        modules = [
          {type = "screenshare";}
          {type = "audio-in";}
        ];
      };

      tray = {
        icon-size = 16;
        spacing = 10;
      };

      cpu = {
        interval = 3;
        format = "${tint p.cyan "f2db"} {usage}%";
        on-click = "resources";
      };

      memory = {
        interval = 5;
        format = "${tint p.green "f233"} {percentage}%";
        tooltip-format = "{used:0.1f} of {total:0.1f} GiB used";
        on-click = "resources";
      };

      "custom/gpu" = {
        exec = "${gpuLoad}";
        interval = 3;
        format = "${tint p.orange "f108"} {}%";
        tooltip-format = "GPU load";
        on-click = "resources";
      };

      network = {
        interval = 5;
        format-wifi = "${tint p.accent "f1eb"} {essid}";
        format-ethernet = "${tint p.accent "f0e8"} Wired";
        format-linked = "${tint p.yellow "f0e8"} No address";
        format-disconnected = "${tint p.red "f071"} Offline";
        tooltip-format = "{ifname}: {ipaddr}/{cidr}\n${icon "f063"} {bandwidthDownBytes}   ${icon "f062"} {bandwidthUpBytes}";
        tooltip-format-wifi = "{essid} ({signalStrength}%)\n{ifname}: {ipaddr}/{cidr}\n${icon "f063"} {bandwidthDownBytes}   ${icon "f062"} {bandwidthUpBytes}";
        on-click = "nm-connection-editor";
      };

      bluetooth = {
        format = "";
        format-connected = "${tint p.cyan "f294"} {device_alias}";
        format-connected-battery = "${tint p.cyan "f294"} {device_alias} {device_battery_percentage}%";
        tooltip-format-connected = "{device_enumerate}";
        tooltip-format-enumerate-connected = "{device_alias}  {device_address}";
      };

      pulseaudio = {
        format = "<span color='${p.pink}'>{icon}</span> {volume}%";
        format-muted = "${tint p.muted "f026"} muted";
        format-icons = {
          headphone = icon "f025";
          default = [(icon "f026") (icon "f027") (icon "f028")];
        };
        scroll-step = 5;
        on-click = "pavucontrol";
        on-click-right = "swayosd-client --output-volume mute-toggle";
      };

      battery = {
        states = {
          warning = 25;
          critical = 10;
        };
        format = "<span color='${p.green}'>{icon}</span> {capacity}%";
        format-charging = "${tint p.yellow "f0e7"} {capacity}%";
        format-icons = map icon ["f244" "f243" "f242" "f241" "f240"];
      };

      "custom/power" = {
        format = icon "f011";
        tooltip-format = "Power (SUPER+Shift+E)";
        on-click = "power-menu";
      };
    };

    style = ''
      * {
        font-family: "${p.font}", "${p.icons}";
        font-size: 14px;
        font-weight: 600;
        min-height: 0;
        border: none;
        border-radius: 0;
      }

      /* The bar is a rail of frosted glass (niri blurs what is behind it,
         niri.nix) that carries three darker islands. */
      window#waybar {
        background: ${p.rgba p.bgDarker 0.22};
        border: 1px solid ${p.rgba p.fg 0.12};
        border-radius: ${toString (p.radius + 2)}px;
        color: ${p.fg};
      }

      .modules-left,
      .modules-center,
      .modules-right {
        background: ${p.rgba p.bgDarker 0.38};
        border-radius: ${toString (p.radius - 2)}px;
        margin: 4px;
        padding: 0 6px;
      }

      #custom-launcher,
      #window,
      #clock,
      #custom-recording,
      #privacy,
      #tray,
      #cpu,
      #memory,
      #custom-gpu,
      #network,
      #bluetooth,
      #pulseaudio,
      #battery,
      #custom-power {
        padding: 0 9px;
      }

      #custom-launcher {
        color: ${p.accent};
        font-size: 17px;
        padding-right: 12px;
      }

      #custom-power {
        color: ${p.red};
        padding-right: 11px;
      }

      #custom-launcher:hover,
      #custom-power:hover,
      #cpu:hover,
      #memory:hover,
      #custom-gpu:hover,
      #network:hover,
      #pulseaudio:hover {
        background: ${p.rgba p.surface 0.6};
        border-radius: ${toString (p.radius - 2)}px;
      }

      /* workspaces: a row of dots, the one on screen stretched and lit */
      #workspaces {
        padding: 0 4px;
      }

      #workspaces button {
        min-width: 9px;
        min-height: 9px;
        margin: 12px 4px;
        padding: 0;
        border-radius: 99px;
        background: ${p.surface};
        transition: min-width 150ms ease, background 150ms ease;
      }

      #workspaces button:hover {
        background: ${p.muted};
        box-shadow: none;
        text-shadow: none;
      }

      #workspaces button.active {
        min-width: 26px;
        background: ${p.muted};
      }

      #workspaces button.focused {
        min-width: 26px;
        background: linear-gradient(90deg, ${p.accent}, ${p.accentAlt});
      }

      #workspaces button.urgent {
        background: ${p.red};
      }

      #window {
        color: ${p.rgba p.fg 0.8};
        font-weight: 500;
      }

      window#waybar.empty #window {
        padding: 0;
      }

      #clock {
        padding: 0 14px;
      }

      #custom-recording.on {
        color: ${p.bgDarker};
        background: ${p.red};
        border-radius: 99px;
        margin: 6px 4px;
        padding: 0 12px;
      }

      #privacy {
        color: ${p.orange};
      }

      #battery.warning {
        color: ${p.orange};
      }

      #battery.critical {
        color: ${p.red};
      }

      #tray > .needs-attention {
        -gtk-icon-effect: highlight;
      }

      /* Not fully opaque on purpose: GTK then tells the compositor that the
         whole square is opaque, and the rounded corners come out black. */
      tooltip {
        background: ${p.rgba p.bgDark 0.55};
        border: 1px solid ${p.rgba p.accent 0.35};
        border-radius: ${toString p.radius}px;
      }

      tooltip label {
        color: ${p.fg};
        padding: 4px 6px;
      }

      menu {
        background: ${p.rgba p.bgDark 0.6};
        border: 1px solid ${p.surface};
        border-radius: ${toString p.radius}px;
        padding: 4px;
      }

      menuitem {
        border-radius: 6px;
        padding: 4px 8px;
      }

      menuitem:hover {
        background: ${p.surface};
      }
    '';
  };
}
