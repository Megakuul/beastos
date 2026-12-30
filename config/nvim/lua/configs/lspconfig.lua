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
  "jinja_lsp",
  "helm_ls",
  "twig",
  "html_templates",
  "caddy",
  "nginx_language_server",
}

-- Go templates: gopls checks the {{ }} parts (it needs `go` from the dev shell)
local gopls_root_dir = vim.lsp.config.gopls.root_dir

vim.lsp.config("gopls", {
  -- the default root_dir runs `go env` and errors on every file without go
  root_dir = function(bufnr, on_dir)
    if vim.fn.executable "go" == 1 then
      gopls_root_dir(bufnr, on_dir)
    end
  end,
  settings = {
    gopls = { templateExtensions = { "tmpl", "gotmpl", "gohtml" } },
  },
})

-- htmldjango is what neovim calls .html files with {% %} tags
vim.lsp.config("jinja_lsp", {
  filetypes = { "jinja", "htmldjango" },
  -- variables come from the backend (flask, ansible, ...), so it can't know them
  init_options = { hide_undefined = true },
  handlers = {
    -- it scans the whole project; ignore what it says about other files, like
    -- Go templates
    ["textDocument/publishDiagnostics"] = function(err, result, ctx)
      local client = vim.lsp.get_client_by_id(ctx.client_id)
      if client and result and client.attached_buffers[vim.uri_to_bufnr(result.uri)] then
        vim.lsp.diagnostic.on_publish_diagnostics(err, result, ctx)
      end
    end,
  },
})

-- twig and caddy are not in nvim-lspconfig
vim.lsp.config("twig", {
  cmd = { "twig-language-server", "--stdio" },
  filetypes = { "twig" },
  root_markers = { "composer.json", ".git" },
  -- where nvim.nix puts the parser it needs (out/tree-sitter-twig.wasm)
  init_options = {
    extensionPath = vim.fs.joinpath(vim.fs.dirname(vim.fn.stdpath "data"), "twig-language-server"),
  },
})

vim.lsp.config("caddy", {
  cmd = { "caddy-language-server" },
  filetypes = { "caddy" },
  root_markers = { ".git" },
})

-- The html server for templates that produce html. No formatting and no
-- css/js checks: it doesn't know the template tags and would break them.
vim.lsp.config("html_templates", {
  cmd = { "vscode-html-language-server", "--stdio" },
  filetypes = { "gotmpl", "jinja", "htmldjango", "twig", "liquid", "handlebars", "mustache", "eruby" },
  root_dir = function(bufnr, on_dir)
    if require("templates").is_html(bufnr) then
      on_dir(vim.fs.root(bufnr, { "package.json", ".git" }))
    end
  end,
  get_language_id = function()
    return "html"
  end,
  init_options = {
    provideFormatter = false,
    embeddedLanguages = { css = true, javascript = true },
    configurationSection = { "html", "css", "javascript" },
  },
  settings = {
    html = { validate = { scripts = false, styles = false } },
  },
})

vim.lsp.config("tailwindcss", {
  filetypes = vim.list_extend({ "gotmpl", "jinja" }, vim.lsp.config.tailwindcss.filetypes),
  settings = {
    tailwindCSS = { includeLanguages = { gotmpl = "html", jinja = "html" } },
  },
})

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
