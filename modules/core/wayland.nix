{pkgs, ...}: {
  environment.variables = {
    GTK_IM_MODULE = "simple"; # fixes gtk dead-key issues
  };

  # In the niri session the GNOME portal answers screen sharing and file
  # dialogs (programs.niri in niri.nix); the GTK backend covers the rest.
  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    config.common.default = ["gtk"];
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };
}
