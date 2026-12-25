# The lock screen (hyprlock). It is also the login: niri starts it before
# anything else at boot (niri.nix). SUPER+G locks, and so does going to sleep.
{
  config,
  lib,
  pkgs,
  theme,
  ...
}: let
  p = import ./palette.nix;
  # "#rrggbb" and an opacity in hex, in hyprlock's notation.
  c = hex: alpha: "rgba(${lib.removePrefix "#" hex}${alpha})";
  hyprlock = "${config.programs.hyprlock.package}/bin/hyprlock";
  lock = "${pkgs.procps}/bin/pidof hyprlock || ${hyprlock}";
in {
  programs.hyprlock = {
    enable = true;

    settings = {
      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };

      background = [
        {
          monitor = "";
          path = theme.lockpaper;
          blur_passes = 3;
          blur_size = 7;
          brightness = 0.55;
          contrast = 0.95;
          vibrancy = 0.2;
          noise = 0.012;
        }
      ];

      label = [
        # Time
        {
          monitor = "";
          text = "$TIME";
          color = c p.fg "ff";
          font_size = 128;
          font_family = "${p.font} Bold";
          shadow_passes = 3;
          shadow_size = 6;
          shadow_color = c p.bgDarker "99";
          position = "0, 250";
          halign = "center";
          valign = "center";
        }
        # Date
        {
          monitor = "";
          text = ''cmd[update:60000] date +"%A, %d %B"'';
          color = c p.accent "ff";
          font_size = 22;
          font_family = "${p.font} SemiBold";
          shadow_passes = 2;
          shadow_color = c p.bgDarker "99";
          position = "0, 135";
          halign = "center";
          valign = "center";
        }
        # Who is logging in
        {
          monitor = "";
          text = "$USER";
          color = c p.fg "e6";
          font_size = 15;
          font_family = "${p.font} SemiBold";
          position = "0, -110";
          halign = "center";
          valign = "center";
        }
      ];

      image = [
        {
          monitor = "";
          path = theme.profile;
          size = 130;
          rounding = -1;
          border_size = 3;
          border_color = "${c p.accent "ff"} ${c p.accentAlt "ff"} 45deg";
          shadow_passes = 2;
          shadow_color = c p.bgDarker "99";
          position = "0, -15";
          halign = "center";
          valign = "center";
        }
      ];

      input-field = [
        {
          monitor = "";
          size = "320, 54";
          rounding = -1;
          outline_thickness = 2;
          outer_color = "${c p.accent "ff"} ${c p.accentAlt "ff"} 45deg";
          inner_color = c p.bgDark "cc";
          font_color = c p.fg "ff";
          check_color = "${c p.cyan "ff"} ${c p.accent "ff"} 45deg";
          fail_color = "${c p.red "ff"} ${c p.orange "ff"} 45deg";
          capslock_color = c p.orange "ff";
          font_family = "${p.font} SemiBold";
          # "##": a single # starts a comment in hyprlock's config
          placeholder_text = "<span foreground='##${lib.removePrefix "#" p.muted}'>Password</span>";
          fail_text = "$FAIL ($ATTEMPTS)";
          dots_size = 0.22;
          dots_spacing = 0.35;
          dots_center = true;
          fade_on_empty = false;
          shadow_passes = 2;
          shadow_color = c p.bgDarker "99";
          position = "0, -185";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };

  # Locks when the machine goes to sleep, and on `loginctl lock-session`.
  services.swayidle = {
    enable = true;
    events = {
      lock = lock;
      before-sleep = "${pkgs.systemd}/bin/loginctl lock-session";
    };
  };
}
