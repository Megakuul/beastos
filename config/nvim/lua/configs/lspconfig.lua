local nvlsp = require "nvchad.configs.lspconfig"

nvlsp.defaults()

local servers = {
  "lua_ls",
  "html",
  "cssls",
  "ts_ls",
  "eslint",
  "svelte",
  "tailwindcss",
  "templ",
  "gopls",
  "golangci_lint_ls",
  "clangd",
  "ocamllsp",
  "yamlls",
  "rust_analyzer",
  "pyright",
  "bashls",
  "buf_ls",
  "alles",
}

-- alles (nix) is not in nvim-lspconfig, so it is defined here. The binary
-- comes from modules/home/packages/toolchains.nix.
vim.lsp.config("alles", {
  cmd = { "alles" },
  filetypes = { "nix" },
  root_markers = { "flake.nix", ".git" },
})

local custom_on_attach = function(client, bufnr)
  nvlsp.on_attach(client, bufnr)

  client.server_capabilities.semanticTokensProvider = nil
end

vim.lsp.config("*", {
  on_attach = custom_on_attach,
  on_init = nvlsp.on_init,
  capabilities = nvlsp.capabilities,
})

for _, lsp in ipairs(servers) do
  vim.lsp.enable(lsp)
end
