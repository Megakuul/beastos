# Neovim plus every language server and formatter its config uses
# (config/nvim/lua/configs/{lspconfig,conform}.lua), always on PATH. Keep the
# lists in sync. Compilers/runtimes (go, cargo, ...) still come from dev flakes.
{pkgs, ...}: {
  home.packages = with pkgs; [
    neovim
    wl-clipboard
    fd
    ripgrep

    # nvim-treesitter compiles its parsers
    tree-sitter
    gcc

    # language servers (lspconfig.lua)
    lua-language-server # lua_ls
    vscode-langservers-extracted # html, cssls, eslint
    typescript-language-server # ts_ls
    typescript
    svelte-language-server # svelte
    tailwindcss-language-server # tailwindcss
    templ # templ (lsp + formatter)
    gopls # gopls
    golangci-lint-langserver # golangci_lint_ls
    golangci-lint # run by golangci-lint-langserver
    clang-tools # clangd + clang-format
    ocamlPackages.ocaml-lsp # ocamllsp
    yaml-language-server # yamlls
    rust-analyzer # rust_analyzer
    pyright # pyright
    bash-language-server # bashls
    buf # buf_ls + buf formatter
    jinja-lsp # jinja_lsp
    helm-ls # helm_ls
    twig-language-server # twig
    nginx-language-server # nginx_language_server
    (callPackage ./caddy-language-server.nix {}) # caddy

    # formatters (conform.lua)
    stylua
    prettierd
    gotools # goimports
    gofumpt
    ocamlPackages.ocamlformat
    alejandra
    yamlfmt
    rustfmt
    ruff
    shfmt
    caddy # caddy fmt
  ];

  xdg.configFile.nvim.source = ../../../../config/nvim;

  # twig-language-server crashes without this; lspconfig.lua points it here.
  xdg.dataFile."twig-language-server/out/tree-sitter-twig.wasm".source = "${pkgs.twig-language-server}/lib/node_modules/tree-sitter-twig/tree-sitter-twig.wasm";
}
