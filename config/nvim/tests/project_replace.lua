-- Run from the config directory: nvim --headless -u NONE -i NONE -l tests/project_replace.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
local pr = require "project_replace"
pr.setup()

local root = vim.uv.fs_realpath(vim.fn.tempname()) or vim.fn.tempname()
vim.fn.mkdir(root .. "/sub", "p")
root = vim.uv.fs_realpath(root)

local function eq(a, b, what)
  assert(vim.deep_equal(a, b), (what or "") .. ": " .. vim.inspect(a) .. " ~= " .. vim.inspect(b))
end
local function write(path, bytes)
  local f = assert(io.open(root .. "/" .. path, "wb"))
  f:write(bytes)
  f:close()
end
local function read(path)
  local f = assert(io.open(root .. "/" .. path, "rb"))
  local d = f:read "*a"
  f:close()
  return d
end
local function search(q)
  q = vim.tbl_extend("force", { search = "", files = "", case = true, word = false, regex = false, preserve = false, ignored = false }, q)
  local result
  pr.search(q, root, function(r)
    result = r
  end)
  assert(vim.wait(5000, function()
    return result ~= nil
  end), "search timed out")
  assert(not result.error, result.error)
  return result
end
local function texts(result)
  local out = {}
  for _, f in ipairs(result.files) do
    for _, m in ipairs(f.matches) do
      out[#out + 1] = f.path .. ":" .. m.lnum .. ":" .. m.text .. "->" .. tostring(m.repl)
    end
  end
  table.sort(out)
  return out
end

-- variants
local v = {}
for _, p in ipairs(pr.variants("userName", "accountId")) do
  v[p[1]] = p[2]
end
eq(v, {
  userName = "accountId",
  UserName = "AccountId",
  user_name = "account_id",
  USER_NAME = "ACCOUNT_ID",
  ["user-name"] = "account-id",
}, "variants")
eq(pr.variants("user", "fooBar")[1], { "user", "fooBar" }, "typed form wins")

-- case sensitive literal (the spectre bug)
write("a.txt", "foo Foo FOO foo\n")
eq(texts(search { search = "foo", replace = "bar" }), { "a.txt:1:foo->bar", "a.txt:1:foo->bar" }, "case sensitive")
eq(#texts(search { search = "foo", replace = "bar", case = false }), 4, "ignore case")
eq(texts(search { search = "Foo", replace = "Bar" }), { "a.txt:1:Foo->Bar" }, "capitalized only")

-- literal mode: regex chars and $ are literal
write("b.txt", "a.b axb\n")
eq(texts(search { search = "a.b", replace = "$1$x" }), { "b.txt:1:a.b->$1$x" }, "literal")
-- regex mode with captures
eq(
  texts(search { search = [[a(.)b]], replace = "<$1>", regex = true }),
  { "b.txt:1:a.b-><.>", "b.txt:1:axb-><x>" },
  "regex captures"
)
-- whole word
write("c.txt", "foo foobar barfoo\n")
eq(texts(search { search = "foo", replace = "x", word = true, files = "c.txt" }), { "c.txt:1:foo->x" }, "word")

-- preserve case
write(
  "sub/d.lua",
  "local userName = UserName.new(USER_NAME)\r\nuser_name = 'user-name' -- usernames\r\nusername"
)
local r = search { search = "userName", replace = "accountId", preserve = true, files = "sub/**" }
eq(texts(r), {
  "sub/d.lua:1:USER_NAME->ACCOUNT_ID",
  "sub/d.lua:1:UserName->AccountId",
  "sub/d.lua:1:userName->accountId",
  "sub/d.lua:2:user-name->account-id",
  "sub/d.lua:2:user_name->account_id",
}, "preserve")
eq(pr.apply(root, r.files).replaced, 5, "preserve apply count")
eq(
  read "sub/d.lua",
  "local accountId = AccountId.new(ACCOUNT_ID)\r\naccount_id = 'account-id' -- usernames\r\nusername",
  "preserve apply keeps CRLF + missing final newline"
)

-- deselect + multibyte + many matches per line, applied on disk
write("e.txt", "ä foo ü foo\nfoo\n")
r = search { search = "foo", replace = "bärbar", files = "e.txt" }
r.files[1].matches[2].selected = false
local s = pr.apply(root, r.files)
eq({ s.replaced, s.files, s.skipped }, { 2, 1, 0 }, "summary")
eq(read "e.txt", "ä bärbar ü foo\nbärbar\n", "deselect")

-- file changed between search and apply -> skipped, not corrupted
write("f.txt", "foo\n")
r = search { search = "foo", replace = "bar", files = "f.txt" }
write("f.txt", "xfoo\n")
s = pr.apply(root, r.files)
eq({ s.replaced, s.skipped }, { 0, 1 }, "stale")
eq(read "f.txt", "xfoo\n", "stale untouched")

-- loaded buffers: unmodified -> edited in buffer + saved; modified -> untouched
write("g.txt", "foo\n")
write("h.txt", "foo\n")
vim.cmd.edit(root .. "/g.txt")
local gbuf = vim.api.nvim_get_current_buf()
vim.cmd.edit(root .. "/h.txt")
local hbuf = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_lines(hbuf, 0, 0, false, { "dirty" })
r = search { search = "foo", replace = "bar", files = "g.txt h.txt" }
s = pr.apply(root, r.files)
eq({ s.replaced, s.unsaved }, { 1, { "h.txt" } }, "buffers")
eq(read "g.txt", "bar\n", "buffer saved")
eq(vim.api.nvim_buf_get_lines(gbuf, 0, -1, false), { "bar" }, "buffer content")
eq(vim.bo[gbuf].modified, false, "buffer not modified")
eq(read "h.txt", "foo\n", "dirty buffer untouched on disk")
vim.cmd.enew()
vim.api.nvim_buf_delete(gbuf, { force = true })
vim.api.nvim_buf_delete(hbuf, { force = true })

-- panel end-to-end: prompts, render, toggle a file row, apply
write("z1.txt", "zap zap\n")
write("z2.txt", "zap\n")
vim.cmd.cd(root)
local answers = { "zap", "zip" }
vim.ui.input = function(_, cb)
  cb(table.remove(answers, 1))
end
vim.fn.confirm = function()
  return 1
end
local messages = {}
vim.notify = function(msg)
  messages[#messages + 1] = msg
end
pr.open()
assert(vim.wait(5000, function()
  return vim.api.nvim_buf_get_lines(0, 0, -1, false)[6]:match "3 matches in"
end), "panel search")
-- move to z2.txt file row and deselect it
local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
for i, l in ipairs(lines) do
  if l:match "z2%.txt" then
    vim.api.nvim_win_set_cursor(0, { i, 0 })
  end
end
vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Tab>", true, false, true), "x", false)
assert(vim.api.nvim_buf_get_lines(0, 0, -1, false)[6]:match "2 selected", "toggle file")
vim.api.nvim_feedkeys("R", "x", false)
eq(read "z1.txt", "zip zip\n", "panel apply")
eq(read "z2.txt", "zap\n", "panel deselected file")
assert(messages[#messages]:match "replaced 2 matches in 1 files", messages[#messages])

vim.fn.delete(root, "rf")
print "project_replace: all tests passed"
