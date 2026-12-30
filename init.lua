-- Neovim config: C/C++ and Python (uv)
-- Update plugins with :lua vim.pack.update()

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Options --------------------------------------------------------------------
local o = vim.opt
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.scrolloff = 6
o.wrap = false
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = 4
o.ignorecase = true
o.smartcase = true
o.splitright = true
o.splitbelow = true
o.undofile = true
o.updatetime = 250
o.termguicolors = true
o.background = "dark"
o.clipboard = "unnamedplus" -- yank/paste use the macOS clipboard

-- Plugins --------------------------------------------------------------------
-- Keep tree-sitter parsers in step with the plugin. Must precede vim.pack.add.
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
      if not ev.data.active then vim.cmd.packadd("nvim-treesitter") end
      vim.cmd("TSUpdate")
    end
  end,
})

vim.pack.add({
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/nvim-treesitter/nvim-treesitter",
  { src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1") },
  "https://github.com/ibhagwan/fzf-lua",
  "https://github.com/stevearc/conform.nvim",
  "https://github.com/sainnhe/everforest",
}, { confirm = false })

vim.cmd.colorscheme("everforest")

-- Syntax highlighting --------------------------------------------------------
require("nvim-treesitter").install({
  "c", "cpp", "python", "cmake", "make", "bash", "toml", "json", "yaml", "lua",
})
vim.api.nvim_create_autocmd("FileType", {
  -- pcall: filetypes without a parser fall back to regex highlighting
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})

-- Completion -----------------------------------------------------------------
require("blink.cmp").setup({
  keymap = {
    preset = "enter",
    ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
    ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
  },
  completion = {
    -- Nothing is preselected, so Enter is a plain newline until you pick an item
    list = { selection = { preselect = false, auto_insert = true } },
    documentation = { auto_show = true, auto_show_delay_ms = 300 },
    -- Text labels instead of icons, so no Nerd Font is needed
    menu = { draw = { columns = { { "label", "label_description", gap = 1 }, { "kind" } } } },
  },
  signature = { enabled = true },
})

-- Language servers -----------------------------------------------------------
vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })

-- clangd may run these compilers to discover their system headers
local drivers = { "/usr/bin/*", "/opt/homebrew/bin/*", "/opt/homebrew/opt/llvm/bin/*" }
vim.lsp.config("clangd", {
  root_markers = { { "compile_commands.json", "compile_flags.txt" }, ".git", "CMakeLists.txt" },
  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--query-driver=" .. table.concat(drivers, ","),
  },
})

vim.lsp.config("basedpyright", {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- ruff does this
      analysis = { typeCheckingMode = "basic", autoImportCompletions = true },
    },
  },
  -- Use uv's .venv, searching upwards so uv workspaces work too
  before_init = function(_, config)
    local venv = vim.fs.find(".venv", {
      path = config.root_dir or vim.fn.getcwd(), upward = true, type = "directory",
    })[1]
    if venv then
      config.settings = vim.tbl_deep_extend("force", config.settings or {}, {
        python = { pythonPath = venv .. "/bin/python" },
      })
    end
  end,
})

vim.lsp.enable({ "clangd", "basedpyright", "ruff" })

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded", source = true },
})

-- Formatting on save ---------------------------------------------------------
require("conform").setup({
  formatters_by_ft = {
    python = { "ruff_organize_imports", "ruff_format" },
    c = { "clang-format" },
    cpp = { "clang-format" },
  },
  format_on_save = function(buf)
    local ft = vim.bo[buf].filetype
    -- Only reformat C/C++ in projects that have chosen a style
    if (ft == "c" or ft == "cpp") and not vim.fs.root(buf, { ".clang-format", "_clang-format" }) then
      return
    end
    return { timeout_ms = 2000 }
  end,
})

-- Keymaps --------------------------------------------------------------------
-- Built in: K hover, grn rename, gra code action, grr references, [d ]d diagnostics
local fzf = require("fzf-lua")
fzf.setup({
  files = {
    fd_opts = "--color=never --hidden --type f --type l --exclude .git --exclude .cache"
      .. " --exclude .venv --exclude __pycache__ --exclude CMakeFiles --exclude .DS_Store",
  },
})
local my_keys = {} -- everything set through map() shows up in :Keys
local function map(lhs, rhs, desc)
  vim.keymap.set("n", lhs, rhs, { desc = desc })
  table.insert(my_keys, { (lhs:gsub("<leader>", "Space ")), desc })
end

map("<leader>f", fzf.files, "Find files")
map("<leader>/", fzf.live_grep, "Search text in project")
map("<leader>*", fzf.grep_cword, "Search word under cursor")
map("<leader>b", fzf.buffers, "Buffers")
map("<leader>r", fzf.oldfiles, "Recent files")
map("<leader>s", fzf.lsp_document_symbols, "Symbols in file")
map("<leader>S", fzf.lsp_live_workspace_symbols, "Symbols in project")
map("<leader>d", fzf.diagnostics_document, "Diagnostics in file")
map("<leader>k", fzf.keymaps, "Search all key mappings")
map("<leader>?", "<cmd>Keys<cr>", "Show this help")

map("gd", vim.lsp.buf.definition, "Go to definition")
map("gD", vim.lsp.buf.declaration, "Go to declaration")
map("<leader>e", vim.diagnostic.open_float, "Show diagnostic")
map("<leader>=", function() require("conform").format({ timeout_ms = 2000 }) end, "Format file")
map("<leader>h", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
map("<Esc>", "<cmd>nohlsearch<cr>", "Clear search highlight")

-- :Keys cheat sheet ----------------------------------------------------------
vim.api.nvim_create_user_command("Keys", function()
  local sections = {
    { "My mappings", my_keys },
    { "Built in", {
      { "Ctrl-o / Ctrl-i", "Jump back / forward" },
      { "K", "Show documentation" },
      { "grr", "References" },
      { "gri", "Implementations" },
      { "grt", "Type definition" },
      { "grn", "Rename" },
      { "gra", "Code actions" },
      { "]d / [d", "Next / previous diagnostic" },
      { "gcc", "Toggle comment" },
    } },
    { "Completion (insert mode)", {
      { "Tab / Shift-Tab", "Next / previous item" },
      { "Enter", "Accept selected item" },
      { "Ctrl-Space", "Open menu / toggle docs" },
      { "Ctrl-e", "Close menu" },
    } },
  }
  local lines, headings = {}, {}
  for _, section in ipairs(sections) do
    if #lines > 0 then table.insert(lines, "") end
    table.insert(lines, " " .. section[1])
    table.insert(headings, #lines)
    for _, key in ipairs(section[2]) do
      table.insert(lines, ("   %-17s %s"):format(key[1], key[2]))
    end
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local ns = vim.api.nvim_create_namespace("keys_help")
  for _, l in ipairs(headings) do
    vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = "Title" })
  end

  local width = math.min(52, vim.o.columns - 4)
  local height = math.min(#lines, vim.o.lines - 6)
  vim.api.nvim_open_win(buf, true, {
    relative = "editor", style = "minimal", border = "rounded",
    title = " Keys (q to close) ", title_pos = "center",
    width = width, height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2) - 1,
  })
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf, nowait = true })
  end
end, { desc = "Show key bindings" })
