# brave was dropped from nixpkgs (2026-11-03, no committer among its
# maintainers); its former maintainer ships the same prebuilt package as a flake.
{
  pkgs,
  inputs,
  ...
}: {
  programs.chromium = {
    enable = true;
    package = inputs.brave.packages.${pkgs.stdenv.hostPlatform.system}.brave;
    extensions = [
      {id = "nngceckbapebfimnlniiiahkandclblb";} # Bitwarden
      {id = "pkehgijcmpdhfbdbbnkijodmdjhbjlgp";} # Privacy Badger
    ];
  };
}
