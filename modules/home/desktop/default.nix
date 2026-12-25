{...}: {
  imports = [
    ./theming.nix
    ./xdg-mimes.nix
    ./config.nix
    ./explorer.nix

    # the niri desktop; colors and fonts for all of it are in palette.nix
    ./niri.nix
    ./waybar.nix
    ./launcher.nix
    ./lock.nix
    ./session.nix
  ];
}
