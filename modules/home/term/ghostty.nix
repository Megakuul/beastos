{pkgs, ...}: let
  p = import ../desktop/palette.nix;
in {
  home.packages = with pkgs; [ghostty];

  xdg.configFile."ghostty/config".text = ''
    # Font
    font-family = "Maple Mono"
    font-size = 16
    font-feature = calt
    font-feature = ss03

    bold-is-bright = false
    selection-invert-fg-bg = true

    # Theme
    theme = "beast"
    background-opacity = 0.66

    cursor-style = bar
    cursor-style-blink = false
    adjust-cursor-thickness = 1

    resize-overlay = never
    copy-on-select = false
    confirm-close-surface = false
    mouse-hide-while-typing = true

    window-theme = ghostty
    # window-padding-x = 4
    # window-padding-y = 6
    window-padding-balance = true
    window-padding-color = background
    window-inherit-working-directory = true
    window-inherit-font-size = true
    window-decoration = false

    gtk-titlebar = false
    gtk-single-instance = false
    gtk-tabs-location = bottom
    gtk-wide-tabs = false

    auto-update = off
    term = ghostty
    clipboard-paste-protection = false

    keybind = shift+end=unbind
    keybind = shift+home=unbind
    keybind = ctrl+shift+left=unbind
    keybind = ctrl+shift+right=unbind
    keybind = shift+enter=text:\n

    # same as kitty: ctrl+hjkl are arrow keys (vim-style completion and
    # cursor movement), ctrl+shift+h/l jump words, alt+1..8 switch tabs
    keybind = ctrl+h=text:\x1b[D
    keybind = ctrl+j=text:\x1b[B
    keybind = ctrl+k=text:\x1b[A
    keybind = ctrl+l=text:\x1b[C
    keybind = ctrl+shift+h=text:\x1b[1;5D
    keybind = ctrl+shift+l=text:\x1b[1;5C
    keybind = alt+1=goto_tab:1
    keybind = alt+2=goto_tab:2
    keybind = alt+3=goto_tab:3
    keybind = alt+4=goto_tab:4
    keybind = alt+5=goto_tab:5
    keybind = alt+6=goto_tab:6
    keybind = alt+7=goto_tab:7
    keybind = alt+8=goto_tab:8
  '';
  # The desktop's palette (desktop/palette.nix): Dracula.
  xdg.configFile."ghostty/themes/beast".text = ''
    background = ${p.bg}
    foreground = ${p.fg}

    palette = 0=${p.bgDark}
    palette = 1=${p.red}
    palette = 2=${p.green}
    palette = 3=${p.yellow}
    palette = 4=${p.purple}
    palette = 5=${p.pink}
    palette = 6=${p.cyan}
    palette = 7=${p.fg}

    palette = 8=${p.muted}
    palette = 9=#ff6e6e
    palette = 10=#69ff94
    palette = 11=#ffffa5
    palette = 12=#d6acff
    palette = 13=#ff92df
    palette = 14=#a4ffff
    palette = 15=#ffffff

    cursor-color = ${p.fg}

    selection-foreground = ${p.fg}
    selection-background = ${p.surface}
  '';
}
