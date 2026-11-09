{
  pkgs,
  inputs,
  ...
}: {
  # pin Hyprland (see the nixpkgs-hyprland input in flake.nix)
  nixpkgs.overlays = [
    (final: prev: let
      pinned = inputs.nixpkgs-hyprland.legacyPackages.${prev.stdenv.hostPlatform.system};
    in {
      inherit (pinned) hyprland xdg-desktop-portal-hyprland;
    })
  ];

  programs.hyprland = {
    enable = true;
    package = pkgs.hyprland;
    portalPackage = pkgs.xdg-desktop-portal-hyprland;
  };

  environment.variables = {
    GTK_IM_MODULE = "simple"; # fixes gtk dead-key issues
  };

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    config = {
      common.default = ["gtk"];
      hyprland.default = [
        "gtk"
        "hyprland"
      ];
    };

    extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };
}
