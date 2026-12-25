# The spotlight (SUPER+Space): vicinae. One search field for applications,
# files, maths and unit conversions, the clipboard history, emoji and open
# windows. A small native daemon, so it is on screen the moment the key is
# pressed. The power menu (niri.nix) is drawn by it as well.
{...}: let
  p = import ./palette.nix;
in {
  programs.vicinae = {
    enable = true;
    systemd.enable = true;

    # What is set here wins; anything else changed in vicinae's own settings
    # window (shortcuts, extensions) is kept in its settings.json.
    mutableSettings = true;

    settings = {
      telemetry.system_info = false;
      # No reading of the raw keyboard devices (only needed for snippet
      # expansion and pasting into the focused window).
      input_server.enabled = false;
      tray.enabled = false;

      # Files show up in the main search, not only in "Search Files".
      search_files_in_root = true;
      pop_to_root_on_close = true;
      escape_key_behavior = "close_window";
      # Ctrl+J / Ctrl+K move through the results.
      keybinding = "vim";

      font.normal.family = p.font;

      theme = {
        dark.name = "beast";
        light.name = "beast";
      };

      launcher_window = {
        opacity = 0.72;
        rounding = p.radius + 4;
        client_side_decorations = {
          enabled = true;
          border_width = 1;
        };
      };

      favorites = ["clipboard:history"];
      fallbacks = ["files:search"];
    };

    themes.beast = {
      meta = {
        version = 1;
        name = "Beast";
        description = "Dracula with the purple accent of the desktop";
        variant = "dark";
        inherits = "dracula";
      };
      colors = {
        core = {
          background = p.bg;
          foreground = p.fg;
          secondary_background = p.bgDark;
          border = p.surface;
          accent = p.accent;
        };
        accents = {
          blue = p.cyan;
          green = p.green;
          magenta = p.pink;
          orange = p.orange;
          purple = p.purple;
          red = p.red;
          yellow = p.yellow;
          cyan = p.cyan;
        };
      };
    };
  };
}
