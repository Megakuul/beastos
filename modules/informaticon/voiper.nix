# Voiper: SIP softphone, built from nixomaticon's custom/voiper flake.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: {
  config = lib.mkIf config.beast.nixomaticon {
    environment.systemPackages = [
      inputs.voiper.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
