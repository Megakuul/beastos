{pkgs, ...}: {
  security.rtkit.enable = true;
  security.sudo.enable = true;
  # pkexec: root for GUI apps (vibebender), prompted by the session's polkit
  # agent (modules/home/desktop/session.nix).
  security.polkit.enable = true;
  security.polkit.enablePkexecWrapper = true;

  security.apparmor = {
    enable = true;
    packages = [pkgs.apparmor-profiles];
  };
}
