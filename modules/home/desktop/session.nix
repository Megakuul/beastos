# What runs beside niri in the session: notifications, the volume and
# brightness display, the password prompt for root, the network tray icon and
# the clipboard. All of them start with the session as systemd user services.
{pkgs, ...}: let
  p = import ./palette.nix;
in {
  # Notifications. SUPER+N dismisses them.
  services.mako = {
    enable = true;
    settings = {
      font = "${p.font} 12";
      background-color = "${p.bgDark}8c";
      text-color = p.fg;
      border-color = "${p.accent}73";
      progress-color = "over ${p.surface}";
      border-size = 1;
      border-radius = p.radius;
      padding = "14";
      # No gaps between stacked notifications: niri blurs the whole surface.
      margin = "0";
      outer-margin = "10";
      width = 380;
      height = 180;
      max-icon-size = 48;
      max-visible = 5;
      default-timeout = 6000;
      anchor = "top-right";
      layer = "overlay";
      format = "<b>%s</b>\\n%b";

      "urgency=low" = {
        border-color = "${p.surface}";
        default-timeout = 4000;
      };
      "urgency=critical" = {
        border-color = p.red;
        default-timeout = 0;
      };
    };
  };

  # The pill shown when the volume or the brightness changes.
  services.swayosd = {
    enable = true;
    stylePath = pkgs.writeText "swayosd.css" ''
      window#osd {
        border-radius: 999px;
        border: 1px solid ${p.rgba p.accent 0.35};
        background: ${p.rgba p.bgDark 0.5};
      }

      window#osd #container {
        margin: 14px 18px;
      }

      window#osd image,
      window#osd label {
        color: ${p.fg};
        font-family: "${p.font}";
        font-weight: 600;
      }

      window#osd progressbar:disabled,
      window#osd image:disabled {
        opacity: 0.5;
      }

      window#osd progressbar,
      window#osd segmentedprogress {
        min-height: 6px;
        border-radius: 999px;
        background: transparent;
        border: none;
      }

      window#osd trough,
      window#osd segment {
        min-height: inherit;
        border-radius: inherit;
        border: none;
        background: ${p.surface};
      }

      window#osd progress,
      window#osd segment.active {
        min-height: inherit;
        border-radius: inherit;
        border: none;
        background: linear-gradient(90deg, ${p.accent}, ${p.accentAlt});
      }
    '';
  };

  # The password prompt when something asks for root (pkexec, virt-manager,
  # mounting a disk). Without an agent those requests fail.
  services.polkit-gnome.enable = true;

  # Wi-Fi and VPN from the tray of the bar.
  services.network-manager-applet.enable = true;

  # What was copied stays on the clipboard after the application closes.
  services.wl-clip-persist.enable = true;
}
