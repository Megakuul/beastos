-- Filetypes for template languages and server configs (Caddyfile, nginx, ...).
-- The matching language servers are set up in configs/lspconfig.lua.
local M = {}

-- "page.html.tmpl" -> "page.html"; files without a template extension are
-- returned as they are ("templates/page.html").
local template_exts = { tmpl = true, gotmpl = true, j2 = true, jinja = true, jinja2 = true }

local function inner_name(path)
  local name = vim.fs.basename(path)
  local stem, ext = name:match "^(.+)%.([^.]+)$"
  return ext and template_exts[ext] and stem or name
end

-- Extensions that are always HTML with something mixed in.
local html_exts = {
  html = true,
  htm = true,
  gohtml = true,
  njk = true,
  twig = true,
  liquid = true,
  hbs = true,
  mustache = true,
  erb = true,
}

-- Does this template produce HTML (and not yaml, a config file, ...)?
function M.is_html(bufnr)
  local ext = inner_name(vim.api.nvim_buf_get_name(bufnr)):match "%.([^.]+)$"
  return html_exts[ext] or false
end

local function in_chart(path)
  return vim.fs.root(path, "Chart.yaml") ~= nil
end

local function helm(path)
  if in_chart(path) then
    return "helm"
  end
end

-- Plain .html files that are Go templates. Anything else keeps the detection
-- of neovim (html, htmldjango, ...).
local function go_html(_, bufnr)
  if not bufnr then
    return
  end
  for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, 200, false)) do
    if
      line:find '{{%-?%s*define%s+"'
      or line:find '{{%-?%s*template%s+"'
      or line:find '{{%-?%s*block%s+"'
      or line:find "{{%-?%s*end%s*%-?}}"
      or line:find "{{%-?%s*range%s+[.$]"
    then
      return "gotmpl"
    end
  end
end

vim.filetype.add {
  extension = {
    tmpl = "gotmpl",
    gotmpl = "gotmpl",
    gohtml = "gotmpl",
    j2 = "jinja",
    jinja = "jinja",
    jinja2 = "jinja",
    njk = "jinja",
    caddy = "caddy",
    caddyfile = "caddy",
  },
  filename = {
    Caddyfile = "caddy",
  },
  pattern = {
    ["Caddyfile%..+"] = "caddy",
    [".*/templates/.*%.ya?ml"] = helm,
    [".*/templates/.*%.tpl"] = helm,
    [".*/templates/NOTES%.txt"] = helm,
    [".*/values.*%.ya?ml"] = function(path)
      return in_chart(path) and "yaml.helm-values" or nil
    end,
    [".*%.html"] = go_html,
  },
}

-- Highlights the text around the tags in the language of the file: x.html.tmpl
-- as html, x.yaml.j2 as yaml (after/queries/*/injections.scm).
vim.treesitter.query.add_directive("template-language!", function(_, _, source, _, metadata)
  -- helm inherits the gotmpl queries but already does this for yaml
  if type(source) ~= "number" or vim.bo[source].filetype == "helm" then
    return
  end
  local ft = M.is_html(source) and "html"
    or vim.filetype.match { filename = inner_name(vim.api.nvim_buf_get_name(source)) }
  if ft and ft ~= vim.bo[source].filetype then
    metadata["injection.language"] = vim.treesitter.language.get_lang(ft)
  end
end, { force = true })

vim.api.nvim_create_autocmd("FileType", {
  pattern = "caddy",
  callback = function()
    vim.bo.commentstring = "# %s"
  end,
})

return M
