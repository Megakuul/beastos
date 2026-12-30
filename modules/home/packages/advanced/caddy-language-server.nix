# Caddyfile language server for neovim. nixpkgs has none: it dropped
# caddyfile-language-server as unmaintained.
{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule rec {
  pname = "caddy-language-server";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "teemuteemu";
    repo = "caddy-language-server";
    tag = "v${version}";
    hash = "sha256-qmrQhiBkZwJ+rXQklk9Q5ZdwyOfVnMgipuCLpdI4GqU=";
  };

  vendorHash = "sha256-FzmXpw81y9pKWuwPi8zJJfr2nTSCvExfgdZKnyAKnN4=";
  subPackages = ["."];

  meta = {
    description = "Language server for Caddyfiles";
    homepage = "https://github.com/teemuteemu/caddy-language-server";
    license = lib.licenses.mit;
    mainProgram = "caddy-language-server";
  };
}
