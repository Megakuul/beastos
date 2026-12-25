# Language toolchains (go, rust, node, python, c/c++, ocaml, flutter, ...)
# come from each project's dev flake via direnv, e.g. custom/voiper. Language
# servers and formatters for neovim live in advanced/nvim.nix.
{
  pkgs,
  inputs,
  ...
}: {
  home.packages = with pkgs; [
    # nix (alles is the language server for neovim and helix)
    inputs.alles.packages.${pkgs.stdenv.hostPlatform.system}.default
    nixfmt

    # one-off python scripts (uv fetches interpreters itself)
    uv
  ];
}
