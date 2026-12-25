# brave was dropped from nixpkgs (2026-11-03, no committer among its
# maintainers); its former maintainer ships the same prebuilt package as a flake.
{
  pkgs,
  inputs,
  ...
}: {
  programs.chromium = {
    enable = true;
    # Chromium blocklists WebGPU on Linux, so sites get no GPU adapter without
    # this. Don't use enableVulkan instead: it breaks VA-API video decode.
    package = inputs.brave.packages.${pkgs.stdenv.hostPlatform.system}.brave.override {
      commandLineArgs = "--ignore-gpu-blocklist";
    };
    extensions = [
      {id = "nngceckbapebfimnlniiiahkandclblb";} # Bitwarden
      {id = "pkehgijcmpdhfbdbbnkijodmdjhbjlgp";} # Privacy Badger
    ];
  };
}
