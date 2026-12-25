# Vibebender: SonicWall NetExtender VPN client with a GUI, built from
# nixomaticon's custom/vibebender flake. Connect runs `pkexec vibebender
# helper`; pkexec is enabled in core/security.nix.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: {
  config = lib.mkIf config.beast.nixomaticon {
    environment.systemPackages = [
      inputs.vibebender.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
