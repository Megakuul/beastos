# The one palette of the desktop: Dracula, the same theme GTK, Qt and KDE apps
# use (theming.nix). niri, the bar, the launcher, notifications, the OSD, the
# lock screen and the terminals all take their colors and fonts from here.
rec {
  bg = "#282a36";
  bgDark = "#21222c";
  bgDarker = "#191a21";
  surface = "#44475a";
  muted = "#6272a4";
  fg = "#f8f8f2";

  cyan = "#8be9fd";
  green = "#50fa7b";
  orange = "#ffb86c";
  pink = "#ff79c6";
  purple = "#bd93f9";
  red = "#ff5555";
  yellow = "#f1fa8c";

  accent = purple;
  accentAlt = pink;

  font = "Quicksand";
  mono = "Maple Mono";
  icons = "Symbols Nerd Font";

  # Corner radius shared by windows, the bar, popups and the launcher.
  radius = 12;

  # "#rrggbb" -> "rr, gg, bb" in decimal, for rgba() in CSS and hyprlock.
  rgb = hex: let
    digit = c:
      {
        "0" = 0;
        "1" = 1;
        "2" = 2;
        "3" = 3;
        "4" = 4;
        "5" = 5;
        "6" = 6;
        "7" = 7;
        "8" = 8;
        "9" = 9;
        "a" = 10;
        "b" = 11;
        "c" = 12;
        "d" = 13;
        "e" = 14;
        "f" = 15;
      }
      .${
        c
      };
    byte = i: toString (16 * digit (builtins.substring i 1 hex) + digit (builtins.substring (i + 1) 1 hex));
  in "${byte 1}, ${byte 3}, ${byte 5}";

  rgba = hex: alpha: "rgba(${rgb hex}, ${toString alpha})";
}
