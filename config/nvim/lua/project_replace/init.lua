-- Project-wide search & replace on top of ripgrep.
--
-- <leader>fr (normal: word under cursor, visual: selection) -> prompt search -> prompt replace
-- -> review every match in a panel, deselect what you don't want -> R applies.
--
-- Replacements are applied at the exact byte offsets ripgrep reported (no sed), every match is
-- verified before it is written, loaded buffers are edited in place (undo works) and buffers
-- with unsaved changes are never touched.
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace "project_replace"

local defaults = {
  mapping = "<leader>fr",
  height = 20,
  max_matches = 20000,
  keymaps = {
    toggle = "<Tab>",
    all = "a",
    none = "n",
    open = "<CR>",
    apply = "R",
    search = "s",
    replace = "r",
    files = "f",
    case = "C",
    word = "W",
    regex = "X",
    preserve = "P",
    ignored = "I",
    refresh = "<C-r>",
    close = "q",
    help = "?",
  },
}
local config = vim.deepcopy(defaults)

-- Query survives closing the panel.
local query = {
  search = "",
  replace = nil, -- nil = not set yet (preview only)
  files = "", -- space/comma separated rg globs, e.g. "*.lua !tests/**"
  case = true, -- case sensitive
  word = false, -- whole word
  regex = false, -- regex (with $1 / ${name} in replacement) instead of literal
  preserve = false, -- case-preserving rename (foo_bar -> baz_qux, FooBar -> BazQux, ...)
  ignored = false, -- also search .gitignored files
}

local state -- { buf, win, prev_win, root, files, rows, total, selected, truncated, error, running, job, gen }
local generation = 0

local function notify(msg, level)
  vim.notify("ProjectReplace: " .. msg, level or vim.log.levels.INFO)
end

---------------------------------------------------------------------------------------------
-- Case-preserving variants
---------------------------------------------------------------------------------------------
local function split_words(s)
  s = s:gsub("(%l)(%u)", "%1 %2")
  s = s:gsub("(%d)(%u)", "%1 %2")
  s = s:gsub("(%u)(%u%l)", "%1 %2")
  local words = {}
  for w in s:gmatch "[^%s_%-]+" do
    words[#words + 1] = w:lower()
  end
  return words
end

local function cap(w)
  return w:sub(1, 1):upper() .. w:sub(2)
end

local styles = {
  function(ws) -- camelCase
    local t = {}
    for i, w in ipairs(ws) do
      t[i] = i == 1 and w or cap(w)
    end
    return table.concat(t)
  end,
  function(ws) -- PascalCase
    local t = {}
    for i, w in ipairs(ws) do
      t[i] = cap(w)
    end
    return table.concat(t)
  end,
  function(ws) -- snake_case
    return table.concat(ws, "_")
  end,
  function(ws) -- SCREAMING_SNAKE
    return table.concat(ws, "_"):upper()
  end,
  function(ws) -- kebab-case
    return table.concat(ws, "-")
  end,
}

--- Returns an ordered list of { from, to } pairs; the typed form always wins on collisions.
function M.variants(search, replace)
  local list, seen = {}, {}
  local function add(from, to)
    if from ~= "" and not seen[from] then
      seen[from] = true
      list[#list + 1] = { from, to }
    end
  end
  add(search, replace)
  if search:match "^[%w_%-]+$" then
    local sw, rw = split_words(search), split_words(replace)
    for _, style in ipairs(styles) do
      add(style(sw), style(rw))
    end
  else
    add(search:lower(), replace:lower())
    add(search:upper(), replace:upper())
    add(cap(search:lower()), cap(replace:lower()))
  end
  return list
end

---------------------------------------------------------------------------------------------
-- Search
---------------------------------------------------------------------------------------------
local function root_dir()
  local cwd = vim.fn.getcwd()
  local out = vim.system({ "git", "rev-parse", "--show-toplevel" }, { cwd = cwd, text = true }):wait()
  if out.code == 0 and out.stdout ~= "" then
    return vim.trim(out.stdout)
  end
  return cwd
end

local function rg_command(q)
  local cmd = { "rg", "--json", "--no-config", "--sort=path", "--hidden", "--glob=!.git/" }
  if q.ignored then
    cmd[#cmd + 1] = "--no-ignore"
  end
  if q.word then
    cmd[#cmd + 1] = "--word-regexp"
  end
  for glob in q.files:gmatch "[^%s,]+" do
    cmd[#cmd + 1] = "--glob=" .. glob
  end
  local map
  if q.preserve then
    vim.list_extend(cmd, { "--case-sensitive", "--fixed-strings" })
    map = {}
    for _, v in ipairs(M.variants(q.search, q.replace or q.search)) do
      vim.list_extend(cmd, { "-e", v[1] })
      map[v[1]] = v[2]
    end
  else
    cmd[#cmd + 1] = q.case and "--case-sensitive" or "--ignore-case"
    if not q.regex then
      cmd[#cmd + 1] = "--fixed-strings"
    end
    vim.list_extend(cmd, { "-e", q.search })
    if q.replace then
      -- literal mode: "$" must not be interpreted as a capture group
      cmd[#cmd + 1] = "--replace=" .. (q.regex and q.replace or q.replace:gsub("%$", "$$"))
    end
  end
  cmd[#cmd + 1] = "."
  return cmd, map
end

--- Runs rg for `q` inside `root`, calls cb(result) on the main loop.
--- result = { files = { { path, matches = { {lnum, col, end_col, offset, text, repl, line, selected} } } },
---            total, truncated, error }
function M.search(q, root, cb)
  local cmd, map = rg_command(q)
  local has_replace = q.replace ~= nil
  return vim.system(cmd, { cwd = root, text = true }, function(out)
    local result = { files = {}, total = 0, truncated = false }
    if out.code == 2 or (out.code ~= 0 and out.code ~= 1) then
      result.error = vim.trim(out.stderr or "") ~= "" and vim.trim(out.stderr) or ("rg exited " .. out.code)
    end
    local current
    for raw in (out.stdout or ""):gmatch "[^\n]+" do
      local ok, ev = pcall(vim.json.decode, raw)
      if ok and ev.type == "match" and ev.data.path.text and ev.data.lines.text then
        local d = ev.data
        local path = d.path.text:gsub("^%./", "")
        if not current or current.path ~= path then
          current = { path = path, matches = {} }
          result.files[#result.files + 1] = current
        end
        local line = d.lines.text:gsub("\r?\n$", "")
        for _, sm in ipairs(d.submatches) do
          local text = sm.match.text
          local repl
          if map then
            repl = has_replace and map[text] or nil
          elseif has_replace then
            repl = sm.replacement and sm.replacement.text
          end
          if text and (not map or map[text]) and result.total < config.max_matches then
            result.total = result.total + 1
            current.matches[#current.matches + 1] = {
              lnum = d.line_number,
              col = sm.start,
              end_col = sm["end"],
              offset = d.absolute_offset + sm.start,
              text = text,
              repl = repl,
              line = line,
              selected = true,
            }
          elseif result.total >= config.max_matches then
            result.truncated = true
          end
        end
        if #current.matches == 0 then
          table.remove(result.files)
          current = nil
        end
      end
    end
    vim.schedule(function()
      cb(result)
    end)
  end)
end

---------------------------------------------------------------------------------------------
-- Apply
---------------------------------------------------------------------------------------------
local function apply_buffer(buf, matches)
  table.sort(matches, function(a, b)
    return a.lnum == b.lnum and a.col > b.col or a.lnum > b.lnum
  end)
  local done, skipped = 0, 0
  for _, m in ipairs(matches) do
    local ok, cur = pcall(api.nvim_buf_get_text, buf, m.lnum - 1, m.col, m.lnum - 1, m.end_col, {})
    if ok and #cur == 1 and cur[1] == m.text
      and pcall(api.nvim_buf_set_text, buf, m.lnum - 1, m.col, m.lnum - 1, m.end_col, { m.repl })
    then
      done = done + 1
    else
      skipped = skipped + 1
    end
  end
  if done > 0 then
    -- noautocmd: no format-on-save rewriting files we did not intend to touch
    local ok, err = pcall(api.nvim_buf_call, buf, function()
      vim.cmd "silent noautocmd write"
    end)
    if not ok then
      return done, skipped, err
    end
  end
  return done, skipped
end

local function apply_disk(abs, matches)
  local f = io.open(abs, "rb")
  if not f then
    return 0, #matches
  end
  local content = f:read "*a"
  f:close()
  table.sort(matches, function(a, b)
    return a.offset < b.offset
  end)
  local parts, pos, done, skipped = {}, 1, 0, 0
  for _, m in ipairs(matches) do
    local s = m.offset + 1
    if s >= pos and content:sub(s, s + #m.text - 1) == m.text then
      parts[#parts + 1] = content:sub(pos, s - 1)
      parts[#parts + 1] = m.repl
      pos = s + #m.text
      done = done + 1
    else
      skipped = skipped + 1
    end
  end
  if done == 0 then
    return 0, skipped
  end
  parts[#parts + 1] = content:sub(pos)
  f = io.open(abs, "wb")
  if not f then
    return 0, #matches
  end
  f:write(table.concat(parts))
  f:close()
  return done, skipped
end

--- Applies all selected matches of `files` (relative to root). Returns a summary table.
local function realpath(path)
  return vim.uv.fs_realpath(path) or vim.fs.normalize(path)
end

local function loaded_buffers()
  local by_path = {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    local name = api.nvim_buf_get_name(buf)
    if api.nvim_buf_is_loaded(buf) and name ~= "" and vim.bo[buf].buftype == "" then
      by_path[realpath(name)] = buf
    end
  end
  return by_path
end

function M.apply(root, files)
  local summary = { replaced = 0, files = 0, skipped = 0, unsaved = {}, errors = {} }
  local buffers = loaded_buffers()
  for _, file in ipairs(files) do
    local matches = {}
    for _, m in ipairs(file.matches) do
      if m.selected and m.repl then
        matches[#matches + 1] = m
      end
    end
    if #matches > 0 then
      local abs = root .. "/" .. file.path
      local buf = buffers[realpath(abs)]
      local done, skipped, err
      if buf then
        if vim.bo[buf].modified then
          summary.unsaved[#summary.unsaved + 1] = file.path
          done, skipped = 0, #matches
        else
          done, skipped, err = apply_buffer(buf, matches)
          if err then
            summary.errors[#summary.errors + 1] = file.path .. ": " .. tostring(err)
          end
        end
      else
        done, skipped = apply_disk(abs, matches)
      end
      summary.replaced = summary.replaced + done
      summary.skipped = summary.skipped + skipped
      if done > 0 then
        summary.files = summary.files + 1
      end
    end
  end
  return summary
end

---------------------------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------------------------
local HEADER = 7

local function valid_win(win)
  return win and api.nvim_win_is_valid(win)
end

local function onoff(v)
  return v and "on " or "off"
end

local function count_selected()
  local n = 0
  for _, f in ipairs(state.files or {}) do
    for _, m in ipairs(f.matches) do
      if m.selected then
        n = n + 1
      end
    end
  end
  return n
end

local function preview(m)
  -- keep a window of context around the match
  local before = m.line:sub(1, m.col):gsub("^%s+", "")
  if #before > 50 then
    before = "…" .. before:sub(-50)
  end
  local after = m.line:sub(m.end_col + 1)
  if #after > 60 then
    after = after:sub(1, 60) .. "…"
  end
  return before, after
end

local function render()
  if not state or not api.nvim_buf_is_valid(state.buf) then
    return
  end
  local k = config.keymaps
  local lines, hls, rows = {}, {}, {}
  local function hl(group, row, s, e)
    hls[#hls + 1] = { group, row, s, e }
  end
  local q = query
  lines[1] = "  Search   " .. vim.fn.strtrans(q.search)
  lines[2] = "  Replace  " .. (q.replace and vim.fn.strtrans(q.replace) or "(not set — press " .. k.replace .. ")")
  lines[3] = "  Files    " .. (q.files ~= "" and q.files or "*") .. "   in " .. vim.fn.fnamemodify(state.root, ":~")
  lines[4] = ("  %s case:%s  %s word:%s  %s regex:%s  %s preserve-case:%s  %s gitignored:%s"):format(
    k.case,
    q.preserve and "on*" or onoff(q.case),
    k.word,
    onoff(q.word),
    k.regex,
    q.preserve and "off*" or onoff(q.regex),
    k.preserve,
    onoff(q.preserve),
    k.ignored,
    onoff(q.ignored)
  )
  lines[5] = ("  %s toggle  %s/%s all/none  %s open  %s REPLACE  %s/%s/%s edit  %s help  %s close"):format(
    k.toggle,
    k.all,
    k.none,
    k.open,
    k.apply,
    k.search,
    k.replace,
    k.files,
    k.help,
    k.close
  )
  local status
  if state.error then
    status = "  error: " .. state.error:gsub("\n", " ")
  elseif state.running then
    status = "  searching…"
  elseif q.search == "" then
    status = "  press " .. k.search .. " to search"
  else
    status = ("  %d matches in %d files, %d selected%s"):format(
      state.total or 0,
      #(state.files or {}),
      count_selected(),
      state.truncated and ("  (TRUNCATED at %d)"):format(config.max_matches) or ""
    )
  end
  lines[6] = status
  lines[7] = ""
  for i = 1, 3 do
    hl("Title", i - 1, 2, 9)
  end
  hl("Comment", 3, 0, -1)
  hl("Comment", 4, 0, -1)
  hl(state.error and "DiagnosticError" or "DiagnosticInfo", 5, 0, -1)

  for _, file in ipairs(state.files or {}) do
    local sel = 0
    for _, m in ipairs(file.matches) do
      sel = sel + (m.selected and 1 or 0)
    end
    lines[#lines + 1] = ("%s %s (%d/%d)"):format(
      sel == #file.matches and "[x]" or sel == 0 and "[ ]" or "[-]",
      vim.fn.strtrans(file.path),
      sel,
      #file.matches
    )
    rows[#lines] = { file = file }
    hl("Directory", #lines - 1, 0, -1)
    for _, m in ipairs(file.matches) do
      local before, after = preview(m)
      local prefix = ("  %s %5d:%-4d "):format(m.selected and "[x]" or "[ ]", m.lnum, m.col + 1)
      local s1 = #prefix + #before
      local s2 = s1 + #m.text
      local repl = m.repl or ""
      local line = prefix .. before .. m.text .. repl .. after
      lines[#lines + 1] = line:gsub("[\r\n]", " ")
      rows[#lines] = { file = file, match = m }
      local r = #lines - 1
      hl(m.selected and "Comment" or "NonText", r, 0, #prefix)
      if m.selected then
        hl(m.repl and "ProjectReplaceOld" or "Search", r, s1, s2)
        if m.repl then
          hl("ProjectReplaceNew", r, s2, s2 + #repl)
        end
      else
        hl("NonText", r, #prefix, -1)
      end
    end
  end

  state.rows = rows
  vim.bo[state.buf].modifiable = true
  api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
  vim.bo[state.buf].modifiable = false
  api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  for _, h in ipairs(hls) do
    local len = #lines[h[2] + 1]
    local e = h[4] == -1 and len or math.min(h[4], len)
    if h[3] < e then
      api.nvim_buf_set_extmark(state.buf, ns, h[2], h[3], { end_col = e, hl_group = h[1] })
    end
  end
end

local function refresh()
  if not state then
    return
  end
  generation = generation + 1
  local gen = generation
  if state.job then
    pcall(function()
      state.job:kill "sigterm"
    end)
    state.job = nil
  end
  state.error = nil
  if query.search == "" then
    state.files, state.total, state.running = {}, 0, false
    render()
    return
  end
  state.running = true
  render()
  state.job = M.search(query, state.root, function(result)
    if gen ~= generation or not state then
      return
    end
    state.job = nil
    state.running = false
    state.files, state.total, state.truncated, state.error =
      result.files, result.total, result.truncated, result.error
    render()
  end)
end

local function prompt(field, label, after)
  vim.ui.input({ prompt = label, default = query[field] or (field == "replace" and query.search) or "" }, function(v)
    if v ~= nil then
      if field == "search" and v ~= query.search then
        query.replace = nil
      end
      query[field] = v
      refresh()
    end
    if after then
      after(v)
    end
  end)
end

local function toggle_rows(first, last)
  local targets = {}
  for lnum = first, last do
    local row = state.rows[lnum]
    if row then
      for _, m in ipairs(row.match and { row.match } or row.file.matches) do
        targets[#targets + 1] = m
      end
    end
  end
  local any_off = false
  for _, m in ipairs(targets) do
    any_off = any_off or not m.selected
  end
  for _, m in ipairs(targets) do
    m.selected = any_off
  end
  render()
end

local function set_all(v)
  for _, f in ipairs(state.files or {}) do
    for _, m in ipairs(f.matches) do
      m.selected = v
    end
  end
  render()
end

local function open_match()
  local row = state.rows[api.nvim_win_get_cursor(0)[1]]
  if not row then
    return
  end
  local m = row.match or row.file.matches[1]
  local win = state.prev_win
  if not valid_win(win) or win == state.win then
    vim.cmd "aboveleft split"
    win = api.nvim_get_current_win()
    api.nvim_win_set_height(state.win, config.height)
    state.prev_win = win
  end
  api.nvim_set_current_win(win)
  vim.cmd.edit(vim.fn.fnameescape(state.root .. "/" .. row.file.path))
  pcall(api.nvim_win_set_cursor, win, { m.lnum, m.col })
  vim.cmd "normal! zz"
end

local function do_apply()
  if query.replace == nil then
    return notify("no replacement set (press " .. config.keymaps.replace .. ")", vim.log.levels.WARN)
  end
  if state.running then
    return notify("search still running", vim.log.levels.WARN)
  end
  local n, files = 0, 0
  for _, f in ipairs(state.files or {}) do
    local had = false
    for _, m in ipairs(f.matches) do
      if m.selected then
        n, had = n + 1, true
      end
    end
    files = files + (had and 1 or 0)
  end
  if n == 0 then
    return notify("nothing selected", vim.log.levels.WARN)
  end
  local msg = ("Replace %d matches in %d files?"):format(n, files)
  if vim.fn.confirm(msg, "&Yes\n&No", 2) ~= 1 then
    return
  end
  local s = M.apply(state.root, state.files)
  local level = (s.skipped > 0) and vim.log.levels.WARN or vim.log.levels.INFO
  local text = ("replaced %d matches in %d files"):format(s.replaced, s.files)
  if #s.unsaved > 0 then
    text = text .. "\nskipped (unsaved changes, save and retry): " .. table.concat(s.unsaved, ", ")
  end
  if s.skipped > 0 then
    text = text .. ("\n%d matches skipped (file changed since search)"):format(s.skipped)
  end
  if #s.errors > 0 then
    level = vim.log.levels.ERROR
    text = text .. "\nedited but NOT saved:\n" .. table.concat(s.errors, "\n")
  end
  vim.cmd "checktime"
  notify(text, level)
  refresh()
end

local function help()
  local k = config.keymaps
  notify(table.concat({
    k.toggle .. "  toggle match / whole file (works on a visual range)",
    k.all .. " / " .. k.none .. "  select all / none",
    k.open .. "  open match",
    k.apply .. "  replace selected matches",
    k.search .. " / " .. k.replace .. " / " .. k.files .. "  edit search / replacement / file globs (e.g. *.lua !tests/**)",
    k.case .. " case-sensitive, " .. k.word .. " whole word, " .. k.regex .. " regex ($1 / ${name} in replacement)",
    k.preserve .. " preserve case: userName→accountId also renames UserName, user_name, USER_NAME, user-name",
    k.ignored .. " include .gitignored files",
    k.refresh .. " re-run search, " .. k.close .. " close",
  }, "\n"))
end

local function flag(name)
  return function()
    query[name] = not query[name]
    refresh()
  end
end

local function create_panel()
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "projectreplace"
  vim.bo[buf].modifiable = false
  pcall(api.nvim_buf_set_name, buf, "project-replace://")
  vim.cmd(("botright %dsplit"):format(config.height))
  local win = api.nvim_get_current_win()
  api.nvim_win_set_buf(win, buf)
  for opt, v in pairs { number = false, relativenumber = false, wrap = false, signcolumn = "no", cursorline = true } do
    vim.wo[win][opt] = v
  end
  vim.wo[win].winfixheight = true

  local k = config.keymaps
  local function map(mode, lhs, fn)
    if lhs then
      vim.keymap.set(mode, lhs, fn, { buffer = buf, nowait = true, silent = true })
    end
  end
  map("n", k.toggle, function()
    local l = api.nvim_win_get_cursor(0)[1]
    toggle_rows(l, l)
    if l < api.nvim_buf_line_count(buf) then
      api.nvim_win_set_cursor(0, { l + 1, 0 })
    end
  end)
  map("x", k.toggle, function()
    local a, b = vim.fn.line "v", vim.fn.line "."
    api.nvim_feedkeys(api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
    toggle_rows(math.min(a, b), math.max(a, b))
  end)
  map("n", k.all, function()
    set_all(true)
  end)
  map("n", k.none, function()
    set_all(false)
  end)
  map("n", k.open, open_match)
  map("n", k.apply, do_apply)
  map("n", k.search, function()
    prompt("search", "Search: ")
  end)
  map("n", k.replace, function()
    prompt("replace", "Replace with: ")
  end)
  map("n", k.files, function()
    prompt("files", "File globs (e.g. *.lua !tests/**): ")
  end)
  map("n", k.case, flag "case")
  map("n", k.word, flag "word")
  map("n", k.regex, flag "regex")
  map("n", k.preserve, flag "preserve")
  map("n", k.ignored, flag "ignored")
  map("n", k.refresh, refresh)
  map("n", k.help, help)
  map("n", k.close, function()
    M.close()
  end)

  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      if state and state.job then
        pcall(function()
          state.job:kill "sigterm"
        end)
      end
      state = nil
    end,
  })
  return buf, win
end

function M.close()
  if state and valid_win(state.win) then
    api.nvim_win_close(state.win, true)
  end
  state = nil
end

--- Opens the panel. `initial` (optional) pre-fills the search prompt.
function M.open(initial, literal)
  local prev = api.nvim_get_current_win()
  if state and valid_win(state.win) then
    api.nvim_set_current_win(state.win)
  else
    state = { root = root_dir(), files = {}, rows = {}, total = 0, prev_win = prev }
    state.buf, state.win = create_panel()
  end
  if prev ~= state.win then
    state.prev_win = prev
  end
  if literal then
    query.regex = false
  end
  render()
  vim.ui.input({ prompt = "Search: ", default = initial or query.search }, function(search)
    if search == nil or search == "" then
      refresh()
      return
    end
    if search ~= query.search then
      query.replace = nil
    end
    query.search = search
    refresh()
    prompt("replace", "Replace with: ")
  end)
end

local function visual_selection()
  local ok, region = pcall(vim.fn.getregion, vim.fn.getpos "v", vim.fn.getpos ".", { type = vim.fn.mode() })
  api.nvim_feedkeys(api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
  return ok and region[1] or nil
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
  api.nvim_set_hl(0, "ProjectReplaceOld", { default = true, link = "DiffDelete" })
  api.nvim_set_hl(0, "ProjectReplaceNew", { default = true, link = "DiffAdd" })
  api.nvim_create_user_command("ProjectReplace", function(o)
    M.open(o.args ~= "" and o.args or nil)
  end, { nargs = "?", desc = "Project-wide search & replace" })
  if config.mapping then
    vim.keymap.set("n", config.mapping, function()
      local word = vim.fn.expand "<cword>"
      M.open(word ~= "" and word or nil)
    end, { desc = "Project search & replace" })
    vim.keymap.set("x", config.mapping, function()
      M.open(visual_selection(), true)
    end, { desc = "Project search & replace selection" })
  end
end

return M
