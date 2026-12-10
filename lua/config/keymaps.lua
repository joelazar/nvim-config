-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua

local map = vim.keymap.set

map({ "n", "x" }, "gy", '"+y', { desc = "Copy to system clipboard" })
map("n", "gp", '"+p', { desc = "Paste from system clipboard" })
-- P keeps the replaced text out of the register (:h v_P)
map("x", "gp", '"+P', { desc = "Paste from system clipboard" })

map(
  "n",
  "gV",
  '"`[" . strpart(getregtype(), 0, 1) . "`]"',
  { expr = true, replace_keycodes = false, desc = "Visually select changed text" }
)

-- Search inside visually highlighted text. Use `silent = false` for it to
-- make effect immediately.
map("x", "g/", "<esc>/\\%V", { silent = false, desc = "Search inside visual selection" })

-- Alternative way to save and exit in Normal mode.
-- NOTE: Adding `redraw` helps with `cmdheight=0` if buffer is not modified
map("n", "<C-S>", "<Cmd>silent! update | redraw<CR>", { desc = "Save" })
map({ "i", "x" }, "<C-S>", "<Esc><Cmd>silent! update | redraw<CR>", { desc = "Save and go to Normal mode" })

map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")

-- deleting a blank line goes to the black hole register, so it doesn't clobber the last yank
map("n", "dd", function()
  return vim.api.nvim_get_current_line():match("^%s*$") and '"_dd' or "dd"
end, { expr = true, desc = "Delete line" })

map({ "n", "t", "i" }, "<D-b>", function()
  Snacks.explorer()
end, { desc = "Toggle Explorer" })

map({ "n", "t" }, "<D-j>", function()
  local cwd
  if vim.bo.buftype ~= "" then
    for _, t in ipairs(Snacks.terminal.list()) do
      local info = vim.b[t.buf].snacks_terminal
      if info and info.cmd == nil then
        cwd = info.cwd
        break
      end
    end
  end
  Snacks.terminal(nil, { cwd = cwd or LazyVim.root.git() })
end, { desc = "Terminal (Git Root)" })

map("n", "<leader>cD", "<cmd>%s/\\s\\+$//e<cr>", { desc = "Delete trailing spaces" })

-- AI completions: Copilot inline (native LSP) and Sidekick next-edit suggestions
local function inline_enabled()
  return vim.lsp.inline_completion.is_enabled()
end

local function nes_enabled()
  local ok, nes = pcall(require, "sidekick.nes")
  return ok and nes.enabled ~= false
end

local function set_inline(on)
  vim.lsp.inline_completion.enable(on)
end

local function set_nes(on)
  vim.g.sidekick_nes = on
  pcall(function()
    require("sidekick.nes").enable(on)
  end)
end

-- Stops/starts the copilot LSP client itself (what the lualine icon reflects)
local function set_copilot_lsp(on)
  vim.lsp.enable("copilot", on)
  if on then
    return
  end
  for _, client in ipairs(vim.lsp.get_clients({ name = "copilot" })) do
    client:stop()
  end
end

local function copilot_lsp_enabled()
  return #vim.lsp.get_clients({ name = "copilot" }) > 0
end

-- Scheduled so LazyVim's own <leader>u toggles are already registered.
-- Sidekick NES alone already has <leader>uN from the sidekick extra.
vim.schedule(function()
  Snacks.toggle({
    name = "Copilot Inline",
    get = inline_enabled,
    set = set_inline,
  }):map("<leader>uk")

  Snacks.toggle({
    name = "AI Completions (Inline + NES)",
    get = function()
      return copilot_lsp_enabled() and inline_enabled() and nes_enabled()
    end,
    set = function(on)
      set_inline(on)
      set_nes(on)
      set_copilot_lsp(on)
    end,
  }):map("<leader>uK")
end)

vim.cmd(":packadd nvim.undotree")
map("n", "<leader>bu", "<cmd>Undotree<cr>", { desc = "Undotree" })

-- Cmd+S to save (works in Neovide and terminals that forward Cmd, e.g. Kitty/WezTerm/Ghostty)
map({ "i", "x", "n", "s" }, "<D-s>", "<cmd>w<cr><esc>", { desc = "Save File" })
map({ "i", "x", "n", "s" }, "<D-S>", "<cmd>noautocmd w<cr><esc>", { desc = "Save File (no format)" })

-- Code review with tuicr (replaces agent-review.nvim)
local function tuicr(args)
  local root = LazyVim.root.git()
  Snacks.terminal("tuicr " .. args, { cwd = root, interactive = true })
end

map("n", "<leader>rr", function()
  tuicr("-w")
end, { desc = "Review working tree" })

map("n", "<leader>rb", function()
  local out =
    vim.fn.systemlist({ "git", "-C", LazyVim.root.git(), "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
  local base = vim.v.shell_error == 0 and out[1] and out[1]:gsub("^origin/", "") or "main"
  tuicr("-r " .. base .. "..HEAD")
end, { desc = "Review branch vs base" })

map("n", "<leader>rf", function()
  tuicr("--file " .. vim.fn.shellescape(vim.fn.expand("%:p")))
end, { desc = "Review current file" })

map("n", "<leader>rp", function()
  local pr = vim.fn.systemlist("gh pr view --json number --jq .number")[1]
  if vim.v.shell_error ~= 0 or not pr or pr == "" then
    vim.notify("No PR for the current branch", vim.log.levels.WARN)
    return
  end
  tuicr("pr " .. pr)
end, { desc = "Review PR for current branch" })

-- Neovide: macOS Cmd keys
if vim.g.neovide then
  local all = { "n", "v", "i", "c", "s", "t" }

  -- Clipboard (explicit "+" register, since vim.o.clipboard is empty on purpose)
  map({ "n", "v" }, "<D-c>", '"+y', { desc = "Copy to clipboard" })
  map({ "n", "v" }, "<D-x>", '"+d', { desc = "Cut to clipboard" })
  map({ "n", "v" }, "<D-v>", '"+p', { desc = "Paste from clipboard" })
  map({ "i", "c" }, "<D-v>", "<C-r>+", { desc = "Paste from clipboard" })
  map("t", "<D-v>", '<C-\\><C-n>"+pi', { desc = "Paste from clipboard" })
  map("n", "<D-a>", "ggVG", { desc = "Select all" })

  -- Font size (Neovide scales guifont via neovide_scale_factor)
  local function scale(delta)
    return function()
      local factor = vim.g.neovide_scale_factor or 1
      vim.g.neovide_scale_factor = math.min(math.max(factor + delta, 0.5), 4)
    end
  end
  map(all, { "<D-=>", "<D-+>" }, scale(0.1), { desc = "Increase font size" })
  map(all, "<D-->", scale(-0.1), { desc = "Decrease font size" })
  map(all, "<D-0>", function()
    vim.g.neovide_scale_factor = 1
  end, { desc = "Reset font size" })

  -- Window
  map(all, "<D-CR>", function()
    vim.g.neovide_fullscreen = not vim.g.neovide_fullscreen
  end, { desc = "Toggle fullscreen" })
  map({ "n", "v", "i" }, "<D-w>", "<cmd>confirm close<cr>", { desc = "Close window" })
  map({ "n", "v", "i" }, "<D-q>", "<cmd>confirm qa<cr>", { desc = "Quit Neovide" })
  map({ "n", "v", "i" }, "<D-n>", "<cmd>enew<cr>", { desc = "New buffer" })

  -- Ghostty remaps: Cmd+<key> behaves like the terminal equivalent
  map({ "n", "v", "i" }, "<D-p>", "<C-p>", { remap = true, desc = "Cmd+P -> Ctrl+P" })
  map({ "n", "v", "i" }, "<D-S-g>", "<C-S-g>", { remap = true })
  map({ "n", "v", "i" }, "<D-S-e>", "<C-S-e>", { remap = true })
  map({ "n", "v", "i" }, "<D-S-m>", "<C-S-m>", { remap = true })

  -- Cmd+Left/Right -> start/end of line (like \x01 / \x05 in the shell)
  map({ "n", "v" }, "<D-Left>", "^", { desc = "Start of line" })
  map({ "n", "v" }, "<D-Right>", "$", { desc = "End of line" })
  map("i", "<D-Left>", "<C-o>^", { desc = "Start of line" })
  map("i", "<D-Right>", "<End>", { desc = "End of line" })
end

vim.keymap.set("n", "<leader>gO", function()
  local file = vim.fn.expand("%:p")
  local line = vim.fn.line(".")
  local out =
    vim.fn.systemlist({ "git", "-C", vim.fn.expand("%:p:h"), "blame", "-L", line .. "," .. line, "--porcelain", file })
  local sha = vim.v.shell_error == 0 and out[1] and out[1]:match("^(%x+)")
  if not sha or sha:match("^0+$") then
    return Snacks.notify.warn("Line not committed yet")
  end
  Snacks.gitbrowse({ what = "commit", commit = sha })
end, { desc = "Open blamed commit in browser" })
