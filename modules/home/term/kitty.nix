{
  config,
  osConfig,
  pkgs,
  ...
}: let
  p = import ../desktop/palette.nix;
  kitty = config.programs.kitty.package;
  niri = "${osConfig.programs.niri.package}/bin/niri";
  jq = "${pkgs.jq}/bin/jq";
  # Opens files in nvim as a new tab of the most recent kitty (and focuses it),
  # or in a new kitty when none is running. Used for text files in Nautilus.
  nvimTab = pkgs.writeShellScriptBin "nvim-tab" ''
    cwd=$(dirname -- "''${1:-$HOME/.}")
    for sock in $(ls -t "$XDG_RUNTIME_DIR"/kitty-* 2>/dev/null); do
      if ${kitty}/bin/kitten @ --to "unix:$sock" launch --type=tab --cwd="$cwd" ${pkgs.neovim}/bin/nvim "$@" >/dev/null 2>&1; then
        window=$(${niri} msg --json windows 2>/dev/null | ${jq} -r --argjson pid "''${sock##*-}" 'first(.[] | select(.pid == $pid) | .id)' 2>/dev/null)
        [ -n "$window" ] && ${niri} msg action focus-window --id "$window" >/dev/null 2>&1
        exit 0
      fi
    done
    exec ${kitty}/bin/kitty --directory "$cwd" ${pkgs.neovim}/bin/nvim "$@"
  '';
in {
  home.packages = [nvimTab];

  xdg.desktopEntries.nvim-tab = {
    name = "Neovim (kitty tab)";
    exec = "nvim-tab %F";
    icon = "nvim";
    terminal = false;
    noDisplay = true; # only for "Open with", not the app launcher
    mimeType = ["text/plain"];
  };

  programs.kitty = {
    enable = true;

    # Dracula, like the rest of the desktop (desktop/palette.nix).
    themeFile = "Dracula";

    font = {
      name = "Maple Mono";
      size = 16;
    };

    extraConfig = ''
      font_features MapleMono-Regular +ss01 +ss02 +ss04
      font_features MapleMono-Bold +ss01 +ss02 +ss04
      font_features MapleMono-Italic +ss01 +ss02 +ss04
      font_features MapleMono-Light +ss01 +ss02 +ss04
    '';

    settings = {
      # control socket for nvim-tab, one per kitty, only reachable by this user
      allow_remote_control = "socket-only";
      listen_on = "unix:\${XDG_RUNTIME_DIR}/kitty-{kitty_pid}";
      confirm_os_window_close = 0;
      background_opacity = "0.66";
      scrollback_lines = 10000;
      enable_audio_bell = false;
      mouse_hide_wait = 60;
      window_padding_width = 5;

      ## Tabs
      tab_title_template = "{index}";
      active_tab_font_style = "normal";
      inactive_tab_font_style = "normal";
      tab_bar_style = "powerline";
      tab_powerline_style = "angled";
      active_tab_foreground = p.bgDarker;
      active_tab_background = p.accent;
      inactive_tab_foreground = p.fg;
      inactive_tab_background = p.surface;
    };

    keybindings = {
      ## Tabs
      "alt+1" = "goto_tab 1";
      "alt+2" = "goto_tab 2";
      "alt+3" = "goto_tab 3";
      "alt+4" = "goto_tab 4";
      "alt+5" = "goto_tab 5";
      "alt+6" = "goto_tab 6";
      "alt+7" = "goto_tab 7";
      "alt+8" = "goto_tab 8";

      "ctrl+h" = "send_text all \\x1b[D";
      "ctrl+j" = "send_text all \\x1b[B";
      "ctrl+k" = "send_text all \\x1b[A";
      "ctrl+l" = "send_text all \\x1b[C";
      "shift+ctrl+h" = "send_text all \\e[1;5D";
      "shift+ctrl+l" = "send_text all \\e[1;5C";

      ## Unbind
      "ctrl+shift+left" = "no_op";
      "ctrl+shift+right" = "no_op";
    };
  };
}
