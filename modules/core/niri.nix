# niri: the scrollable-tiling compositor, and the session this machine boots
# into. What runs inside the session (bar, launcher, lock screen, key
# bindings) is in modules/home/desktop.
#
# Should the session ever fail to start, a console is at Ctrl+Alt+F2, and the
# boot menu still holds the previous generations.
{
  config,
  pkgs,
  ...
}: let
  user = config.beast.profile.username;
  session = "${config.programs.niri.package}/bin/niri-session";
in {
  # Installs niri with its systemd session, the GNOME portal (screen sharing:
  # one dialog listing every monitor by name and every window) and gnome-keyring.
  programs.niri.enable = true;

  # No display manager and no greeter: at boot greetd logs the user in and
  # starts niri right away, and niri starts the lock screen as its first
  # client (modules/home/desktop/niri.nix), so the lock screen is the login.
  # The greeter below only appears after logging out of the session.
  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        inherit user;
        command = session;
      };
      default_session.command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd ${session}";
    };
  };

  # hyprlock checks the password through PAM. Since nobody typed a password
  # to log in, the keyring (browser and git credentials) is unlocked with the
  # one typed into the lock screen.
  security.pam.services.hyprlock.enableGnomeKeyring = true;

  # X11 apps (Steam, some Electron and Java apps): niri starts
  # xwayland-satellite on demand when it is on the PATH.
  environment.systemPackages = [pkgs.xwayland-satellite];
}
