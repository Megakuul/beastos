# Keyboard layout and pointer devices. There is no X server and no display
# manager: the session is started by greetd (niri.nix).
{...}: {
  services = {
    # Also the layout niri uses (modules/home/desktop/niri.nix).
    xserver.xkb.layout = "ch";
    libinput.enable = true;
  };
}
