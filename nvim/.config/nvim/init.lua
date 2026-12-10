-- ═══════════════════════════════════════════════════════════════════
--  Kayden's Neovim Config
-- ═══════════════════════════════════════════════════════════════════

-- ── 0. Inline Music Player ────────────────────────────────────────

local music = {}
local mpv_job = nil
local current_job_id = 0
music._current_name = nil
music._playlist = nil
music._playlist_idx = 0
music._quitting = false
music._loop = false

-- Kill mpv on exit to prevent orphans
vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    music._quitting = true
    if mpv_job then
      vim.fn.jobstop(mpv_job)
    end
    os.execute("rm -f " .. music._socket .. "; pkill -x mpv 2>/dev/null")
  end,
})

music._socket = "/tmp/nvim-mpv-socket"

local function mpv_cmd(cmd)
  os.execute("echo '" .. cmd .. "' | nc -U " .. music._socket .. " 2>/dev/null")
end

function music._spawn(args)
  if music._quitting then return end
  local saved_name = music._current_name
  local saved_playlist = music._playlist
  local saved_idx = music._playlist_idx
  music.stop()
  music._current_name = saved_name
  music._playlist = saved_playlist
  music._playlist_idx = saved_idx
  os.execute("rm -f " .. music._socket)
  table.insert(args, "--input-ipc-server=" .. music._socket)
  current_job_id = current_job_id + 1
  local this_id = current_job_id
  mpv_job = vim.fn.jobstart(args, {
    on_exit = function()
      if current_job_id ~= this_id then return end
      mpv_job = nil
      music._current_name = nil
      music._play_next()
    end,
  })
end

function music._play_next()
  if music._quitting then return end
  if music._playlist and #music._playlist > 0 then
    music._playlist_idx = music._playlist_idx + 1
    if music._playlist_idx <= #music._playlist then
      music.play(music._playlist[music._playlist_idx])
    elseif music._loop then
      music._playlist_idx = 1
      music.play(music._playlist[1])
    else
      music._playlist = nil
      music._playlist_idx = 0
      vim.notify("♪ playlist finished")
    end
  end
end

function music._build_playlist(dir, selected_file)
  local files = vim.fn.readdir(dir)
  local playlist = {}
  local exts = { mp3 = true, flac = true, wav = true, ogg = true, m4a = true, aac = true, opus = true, wma = true }
  for _, f in ipairs(files) do
    local ext = vim.fn.fnamemodify(f, ":e"):lower()
    if exts[ext] then
      table.insert(playlist, dir .. "/" .. f)
    end
  end
  table.sort(playlist)
  music._playlist = playlist
  music._playlist_idx = 0
  -- Find selected file in playlist
  if selected_file then
    for i, p in ipairs(playlist) do
      if p == selected_file then
        music._playlist_idx = i
        break
      end
    end
  end
end

function music.play(path)
  if not path or path == "" then return end
  local name = vim.fn.fnamemodify(path, ":t")
  music._current_name = name
  -- Build playlist from same directory if not already set
  local dir = vim.fn.fnamemodify(path, ":h")
  if not music._playlist or #music._playlist == 0 then
    music._build_playlist(dir, path)
  end
  music._spawn({ "mpv", "--no-terminal", "--no-video", path })
  vim.notify("♪ " .. name)
end

function music.play_picker()
  -- Use `fd` if available, otherwise `find` for audio extensions
  local find_cmd = vim.fn.executable("fd") == 1
    and { "fd", "--type", "f", "--extension", "mp3", "--extension", "flac",
          "--extension", "wav", "--extension", "ogg", "--extension", "m4a", "--extension", "aac",
          "--extension", "opus", "--extension", "wma" }
    or { "find", ".", "-type", "f", "(",
          "-name", "*.mp3", "-o", "-name", "*.flac", "-o", "-name", "*.wav",
          "-o", "-name", "*.ogg", "-o", "-name", "*.m4a", "-o", "-name", "*.aac",
          "-o", "-name", "*.opus", "-o", "-name", "*.wma", ")" }

  require("telescope.builtin").find_files({
    prompt_title = "♪ Music",
    cwd = vim.fn.expand("~/Music"),
    find_command = find_cmd,
    attach_mappings = function(_, map)
      map("i", "<CR>", function(prompt_bufnr)
        local actions = require("telescope.actions")
        local state = require("telescope.actions.state")
        local selection = state.get_selected_entry()
        actions.close(prompt_bufnr)
        if selection then
          music.play(selection.path or selection.value)
        end
      end)
      return true
    end,
  })
end

function music.play_url()
  local url = vim.fn.input("♪ URL: ")
  if url and #url > 0 then
    music._playlist = nil
    music._current_name = url
    music._spawn({ "mpv", "--no-terminal", "--no-video", url })
    vim.notify("♪ playing URL")
  end
end

function music.toggle()
  mpv_cmd("cycle pause")
  vim.notify("♪ toggled")
end

function music.stop()
  mpv_cmd("quit")
  if mpv_job then vim.fn.jobstop(mpv_job) end
  mpv_job = nil
  music._current_name = nil
  music._playlist = nil
  music._playlist_idx = 0
end

function music.next()
  if music._playlist and #music._playlist > 0 then
    music._play_next()
  else
    mpv_cmd("playlist-next")
  end
end

function music.prev()
  if music._playlist and music._playlist_idx > 1 then
    music._playlist_idx = music._playlist_idx - 1
    music.play(music._playlist[music._playlist_idx])
  else
    mpv_cmd("playlist-prev")
  end
end

local is_mac = vim.fn.has("macunix") == 1 or vim.fn.has("mac") == 1

function music.volume_up()
  if is_mac then
    os.execute("osascript -e 'set volume output volume (output volume of (get volume settings) + 5)'")
  else
    os.execute("amixer -q set Master 5%+ 2>/dev/null || pactl set-sink-volume @DEFAULT_SINK@ +5% 2>/dev/null")
  end
  vim.notify("♪ +5")
end

function music.volume_down()
  if is_mac then
    os.execute("osascript -e 'set volume output volume (output volume of (get volume settings) - 5)'")
  else
    os.execute("amixer -q set Master 5%- 2>/dev/null || pactl set-sink-volume @DEFAULT_SINK@ -5% 2>/dev/null")
  end
  vim.notify("♪ -5")
end

function music.now_playing()
  if music._current_name then
    local total = music._playlist and #music._playlist or 0
    local idx = music._playlist_idx
    local info = "♪ " .. music._current_name
    if total > 0 then info = info .. " [" .. idx .. "/" .. total .. "]" end
    if music._loop then info = info .. " 🔁" end
    vim.notify(info)
  else
    vim.notify("♪ nothing playing")
  end
end

function music.toggle_loop()
  music._loop = not music._loop
  vim.notify("♪ loop " .. (music._loop and "on 🔁" or "off"))
end

function music.quit()
  music._quitting = true
  music.stop()
  vim.notify("♪ mpv quit")
end

-- For lualine
function music.current()
  return music._current_name and " ♪ " .. music._current_name or ""
end


-- ═══════════════════════════════════════════════════════════════════
--  1. Lazy.nvim Setup
-- ═══════════════════════════════════════════════════════════════════

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end
vim.opt.rtp:prepend(lazypath)


-- ═══════════════════════════════════════════════════════════════════
--  2. Basic Settings
-- ═══════════════════════════════════════════════════════════════════

vim.g.mapleader = " "
vim.opt.termguicolors = true
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"

-- :q closes buffer, not neovim (like ked)
vim.cmd([[cnoreabbrev q bdelete]])
vim.cmd([[cnoreabbrev q! bdelete!]])
vim.cmd([[cnoreabbrev wq w \| bdelete]])
vim.keymap.set("n", "<leader>qq", "<cmd>qa<CR>", { silent = true, desc = "Quit all" })

vim.cmd.colorscheme("chameleon")
require("rainbow")


-- ═══════════════════════════════════════════════════════════════════
--  3. Plugins
-- ═══════════════════════════════════════════════════════════════════

require("lazy").setup({

  -- ── THEME ─────────────────────────────────────────────────────
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    lazy = true,
    config = function() require("catppuccin").setup({}) end,
  },

  -- ── TELESCOPE ─────────────────────────────────────────────────
  {
    "nvim-telescope/telescope.nvim",
    tag = "0.1.8",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local ok, _ = pcall(vim.fn.system, { "fd", "--version" })
      local find_cmd = ok and vim.v.shell_error == 0 and {
        "fd", "--type", "f", "--hidden",
        "--exclude", ".git", "--exclude", "Library",
        "--exclude", "node_modules", "--exclude", ".Trash",
        "--exclude", ".cache", "--exclude", ".local/share",
        "--exclude", ".cargo",
      } or nil

      require("telescope").setup({
        defaults = {
          file_ignore_patterns = {
            "Library/", ".Trash/", ".local/", ".cache/", ".cargo/",
            "%.pyc", "__pycache__", "node_modules", ".git/",
            "%.o", "%.class", "%.dSYM",
          },
        },
        pickers = {
          find_files = {
            hidden = true,
            find_command = find_cmd,
          },
        },
      })
    end,
  },

  -- ── STATUSLINE ────────────────────────────────────────────────
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      local c = {
        bg     = "none",
        fg     = "#DFE4F4",
        dim    = "#848BA5",
        accent = "#FF7D7C",
        mid    = "#F08ED0",
      }
      -- kshell rewrites `c` above when a theme is put on; the watcher at the
      -- end of this file calls this again with the new colours.
      _G.kshell_lualine = function(c)
      require("lualine").setup({
        options = {
          theme = {
            normal   = { a = { fg = "#1a1a1a", bg = c.accent, gui = "bold" }, b = { fg = c.fg, bg = c.bg }, c = { fg = c.dim, bg = c.bg } },
            insert   = { a = { fg = "#1a1a1a", bg = c.mid,   gui = "bold" }, b = { fg = c.fg, bg = c.bg }, c = { fg = c.dim, bg = c.bg } },
            visual   = { a = { fg = "#1a1a1a", bg = c.accent, gui = "bold" }, b = { fg = c.fg, bg = c.bg }, c = { fg = c.dim, bg = c.bg } },
            replace  = { a = { fg = "#1a1a1a", bg = c.dim,   gui = "bold" }, b = { fg = c.fg, bg = c.bg }, c = { fg = c.dim, bg = c.bg } },
            command  = { a = { fg = "#1a1a1a", bg = c.mid,   gui = "bold" }, b = { fg = c.fg, bg = c.bg }, c = { fg = c.dim, bg = c.bg } },
            inactive = { a = { fg = c.dim,     bg = c.bg }, b = { fg = c.dim, bg = c.bg }, c = { fg = c.dim, bg = c.bg } },
          },
        },
        sections = {
          lualine_c = { { music.current } },
        },
      })
      end
      _G.kshell_lualine(c)
    end,
  },

  -- ── BUFFERLINE ───────────────────────────────────────────────
  {
    "akinsho/bufferline.nvim",
    version = "*",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("bufferline").setup({
        options = {
          mode = "buffers",
          numbers = "none",
          indicator = { style = "underline" },
          separator_style = "thin",
          diagnostics = "nvim_lsp",
          themable = false,
          offsets = {
            { filetype = "neo-tree", text = "File Tree", text_align = "center" },
          },
        },
        highlights = {
          fill = { bg = "none" },
          background = { bg = "none" },
          tab = { bg = "none" },
          tab_selected = { bg = "none" },
          separator = { bg = "none" },
          separator_selected = { bg = "none" },
          separator_visible = { bg = "none" },
          close_button = { bg = "none" },
          close_button_selected = { bg = "none" },
          close_button_visible = { bg = "none" },
        },
      })
    end,
  },

  -- ── NOICE ────────────────────────────────────────────────────
  {
    "folke/noice.nvim",
    dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
    config = function()
      require("noice").setup({
        presets = { bottom_search = true, command_palette = true, long_message_to_split = true },
        messages = { view = "mini" },
      })
    end,
  },

  -- ── WHICH‑KEY ────────────────────────────────────────────────
  {
    "folke/which-key.nvim",
    config = function()
      require("which-key").setup({})
    end,
  },

  -- ── GITSIGNS ─────────────────────────────────────────────────
  {
    "lewis6991/gitsigns.nvim",
    config = function()
      require("gitsigns").setup({
        signs = {
          add = { text = "│" }, change = { text = "│" }, delete = { text = "_" },
          topdelete = { text = "‾" }, changedelete = { text = "~" },
        },
      })
    end,
  },

  -- ── FILE TREE ─────────────────────────────────────────────────
  -- neo-tree as a sidebar you drive with hjkl: l opens a file or steps into a
  -- folder, h steps back out, L opens a file but stays in the tree. Tabs on
  -- top switch between the files, git's changes and the file's outline (LSP).
  -- ? lists every key.
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    config = function()
      local renderer = require("neo-tree.ui.renderer")
      local function expandable(node)
        return node.type == "directory" or node:has_children()
      end

      -- git's colours from the theme's own: added like a diff's plus, changed
      -- like a warning, deleted like an error, ignored like a comment
      local function colours()
        local function fg(...)
          for _, name in ipairs({ ... }) do
            local h = vim.api.nvim_get_hl(0, { name = name, link = false })
            if h.fg then return h.fg end
          end
        end
        local set = vim.api.nvim_set_hl
        local added = fg("@diff.plus", "String")
        local changed = fg("DiagnosticWarn")
        local deleted = fg("DiagnosticError")
        local comment = fg("Comment")
        local accent = fg("Directory", "Title")
        set(0, "NeoTreeGitAdded", { fg = added })
        set(0, "NeoTreeGitStaged", { fg = added })
        set(0, "NeoTreeGitUntracked", { fg = added, italic = true })
        set(0, "NeoTreeGitModified", { fg = changed })
        set(0, "NeoTreeGitUnstaged", { fg = changed })
        set(0, "NeoTreeGitDeleted", { fg = deleted })
        set(0, "NeoTreeGitConflict", { fg = deleted, bold = true })
        set(0, "NeoTreeGitIgnored", { fg = comment, italic = true })
        set(0, "NeoTreeModified", { fg = changed })
        set(0, "NeoTreeExpander", { fg = comment })
        set(0, "NeoTreeDotfile", { fg = comment })
        set(0, "NeoTreeHiddenByName", { fg = comment, italic = true })
        set(0, "NeoTreeFileNameOpened", { fg = fg("Normal"), bold = true })
        set(0, "NeoTreeTabActive", { fg = accent, bold = true, underline = true })
        set(0, "NeoTreeTabInactive", { fg = comment })
        set(0, "NeoTreeTabSeparatorActive", { fg = comment })
        set(0, "NeoTreeTabSeparatorInactive", { fg = comment })
        -- the line you're on: the theme's selection behind the names, so they
        -- keep their colours and stay readable
        local sel = vim.api.nvim_get_hl(0, { name = "Visual", link = false }).bg
          or vim.api.nvim_get_hl(0, { name = "CursorLine", link = false }).bg
        set(0, "NeoTreeCursorLine", { bg = sel, bold = true })
        set(0, "NeoTreeFloatBorder", { link = "FloatBorder" })
        set(0, "NeoTreeFloatTitle", { link = "Title" })
      end
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("neo-tree-colours", { clear = true }),
        callback = colours,
      })
      colours()

      require("neo-tree").setup({
        close_if_last_window = true,
        popup_border_style = "rounded",
        enable_git_status = true,
        enable_diagnostics = true,
        sources = { "filesystem", "git_status", "document_symbols" },
        source_selector = {
          winbar = true,
          content_layout = "center",
          tabs_layout = "equal",
          separator = "",
          sources = {
            { source = "filesystem", display_name = "󰉓 Files" },
            { source = "git_status", display_name = "󰊢 Git" },
            { source = "document_symbols", display_name = "󰙅 Outline" },
          },
        },

        -- the keys, for every tab
        commands = {
          -- l: open a file; on a folder, open it, then step into it
          open_or_in = function(state)
            local node = state.tree:get_node()
            if not node then return end
            if not expandable(node) then
              state.commands.open(state)
            elseif not node:is_expanded() then
              state.commands.toggle_node(state)
            elseif node:has_children() then
              renderer.focus_node(state, node:get_child_ids()[1])
            end
          end,
          -- h: close the folder you're on, or step out to the one you're in
          close_or_out = function(state)
            local node = state.tree:get_node()
            if not node then return end
            local parent = node:get_parent_id()
            if expandable(node) and node:is_expanded() and parent then
              state.commands.toggle_node(state)
            elseif parent then
              renderer.focus_node(state, parent)
            end
          end,
          -- L: open a file but stay in the tree; on a folder, open everything in it
          open_and_stay = function(state)
            local node = state.tree:get_node()
            if not node then return end
            if expandable(node) then
              state.commands.expand_all_subnodes(state)
            else
              local tree = state.winid
              state.commands.open(state)
              if vim.api.nvim_win_is_valid(tree) then vim.api.nvim_set_current_win(tree) end
            end
          end,
          -- Y: copy the path, the way you pick
          copy_path = function(state)
            local node = state.tree:get_node()
            local path = node and (node.path or node:get_id())
            if type(path) ~= "string" or path == "" then return end
            local ways = {
              { "relative", vim.fn.fnamemodify(path, ":.") },
              { "from home", vim.fn.fnamemodify(path, ":~") },
              { "absolute", path },
              { "name", vim.fn.fnamemodify(path, ":t") },
            }
            vim.ui.select(ways, {
              prompt = "Copy path",
              format_item = function(w) return w[1] .. "  " .. w[2] end,
            }, function(w)
              if not w then return end
              vim.fn.setreg("+", w[2])
              vim.notify("Copied " .. w[2])
            end)
          end,
          -- O: open with the Mac's own app for it
          system_open = function(state)
            local node = state.tree:get_node()
            if node and node.path then vim.ui.open(node.path) end
          end,
        },

        window = {
          position = "left",
          width = 34,
          mapping_options = { noremap = true, nowait = true },
          mappings = {
            ["<space>"] = "none", -- leave space to <leader>
            ["l"] = "open_or_in",
            ["h"] = "close_or_out",
            ["L"] = "open_and_stay",
            ["<right>"] = "open_or_in",
            ["<left>"] = "close_or_out",
            ["<cr>"] = "open",
            ["<C-v>"] = "open_vsplit",
            ["<C-x>"] = "open_split",
            ["<C-t>"] = "open_tabnew",
            ["P"] = { "toggle_preview", config = { use_float = true, use_image_nvim = true } },
            ["Y"] = "copy_path",
            ["O"] = "system_open",
            ["<Tab>"] = "next_source",
            ["<S-Tab>"] = "prev_source",
          },
        },

        default_component_configs = {
          indent = {
            indent_size = 2,
            padding = 1,
            with_markers = true,
            indent_marker = "│",
            last_indent_marker = "╰",
            with_expanders = true,
            expander_collapsed = "\u{f460}", -- nerd font chevrons
            expander_expanded = "\u{f47c}",
            expander_highlight = "NeoTreeExpander",
          },
          icon = {
            folder_closed = "\u{e5ff}",
            folder_open = "\u{e5fe}",
            folder_empty = "󰜌",
            default = "󰈚",
          },
          modified = { symbol = "●" },
          name = { trailing_slash = false, use_git_status_colors = true, highlight_opened_files = true },
          git_status = {
            symbols = {
              added = "\u{f457}", modified = "\u{f459}", deleted = "\u{f458}", renamed = "\u{f45a}",
              untracked = "\u{f128}", ignored = "\u{f474}", unstaged = "", staged = "\u{f046}", conflict = "\u{e727}",
            },
          },
          diagnostics = {
            symbols = { error = "\u{f057} ", warn = "\u{f071} ", info = "\u{f05a} ", hint = "󰌵 " },
          },
          file_size = { enabled = false },
          type = { enabled = false },
          last_modified = { enabled = false },
          created = { enabled = false },
        },

        filesystem = {
          components = {
            -- the top line: the project's name, not its whole path
            name = function(config, node, state)
              local out = require("neo-tree.sources.filesystem.components").name(config, node, state)
              if node:get_depth() == 1 and node.type == "directory" and node.path then
                out.text = vim.fn.fnamemodify(node.path, ":t")
              end
              return out
            end,
          },
          follow_current_file = { enabled = true, leave_dirs_open = false },
          use_libuv_file_watcher = true,
          hijack_netrw_behavior = "open_default",
          filtered_items = {
            hide_dotfiles = false,
            hide_gitignored = true,
            hide_by_name = { ".git" },
            never_show = { ".DS_Store" },
          },
        },
        document_symbols = { follow_cursor = true },
      })
    end,
  },

  -- ── TERMINAL ──────────────────────────────────────────────────
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    config = function()
      require("toggleterm").setup({
        size = 20,
        open_mapping = [[<c-\>]],
        shade_terminals = false,
        direction = "float",
        float_opts = { border = "curved" },
      })
    end,
  },

  -- ── AUTOPAIRS ─────────────────────────────────────────────────
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = true,
  },

  -- ── MASON ─────────────────────────────────────────────────────
  {
    "williamboman/mason.nvim",
    build = ":MasonUpdate",
    config = true,
  },

  -- ── LSP ───────────────────────────────────────────────────────
  -- Neovim 0.11+'s own LSP setup (vim.lsp.config / vim.lsp.enable) with
  -- nvim-lspconfig's server definitions. mason-lspconfig installs the servers
  -- below and switches on every server mason has installed; rust-analyzer
  -- comes from rustup instead, so it's switched on here.
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "hrsh7th/cmp-nvim-lsp",
    },
    config = function()
      -- every server: what nvim-cmp can complete (snippets, docs, …)
      vim.lsp.config("*", { capabilities = require("cmp_nvim_lsp").default_capabilities() })

      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            diagnostics = { globals = { "vim" } },
            workspace = {
              library = vim.api.nvim_get_runtime_file("", true),
              checkThirdParty = false,
            },
            telemetry = { enable = false },
          },
        },
      })

      -- rustup's rust-analyzer (`rustup component add rust-analyzer`), with
      -- clippy's lints on save
      local ra = vim.fn.exepath("rust-analyzer")
      if ra == "" then ra = vim.fn.expand("~/.cargo/bin/rust-analyzer") end
      vim.lsp.config("rust_analyzer", {
        cmd = { ra },
        settings = {
          ["rust-analyzer"] = {
            check = { command = "clippy" },
            cargo = { allFeatures = true },
          },
        },
      })

      require("mason-lspconfig").setup({
        ensure_installed = { "lua_ls", "bashls", "pyright", "gopls" },
        automatic_enable = true,
      })
      if vim.fn.executable(ra) == 1 then
        vim.lsp.enable("rust_analyzer")
      end

      -- how problems show: a dot and the message at the end of the line,
      -- the worst first, icons in the gutter, a rounded popup for the rest
      vim.diagnostic.config({
        virtual_text = { prefix = "●", spacing = 2 },
        severity_sort = true,
        underline = true,
        update_in_insert = false,
        float = { border = "rounded", source = true },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "\u{f057} ",
            [vim.diagnostic.severity.WARN] = "\u{f071} ",
            [vim.diagnostic.severity.INFO] = "\u{f05a} ",
            [vim.diagnostic.severity.HINT] = "󰌵 ",
          },
        },
      })

      -- keys, once a server is on the buffer. Neovim already gives K (hover),
      -- grn (rename), gra (code action), grr (references), gri
      -- (implementation), gO (symbols), [d / ]d (problems), <C-s> (signature
      -- help while typing); these add the rest.
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("lsp-keys", { clear = true }),
        callback = function(ev)
          local map = function(keys, fn, desc, mode)
            vim.keymap.set(mode or "n", keys, fn, { buffer = ev.buf, desc = desc, silent = true })
          end
          map("gd", vim.lsp.buf.definition, "Go to definition")
          map("gD", vim.lsp.buf.declaration, "Go to declaration")
          map("gy", vim.lsp.buf.type_definition, "Go to type definition")
          map("K", function() vim.lsp.buf.hover({ border = "rounded" }) end, "Hover docs")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "v" })
          map("<leader>cr", vim.lsp.buf.rename, "Rename")
          map("<leader>cf", function() vim.lsp.buf.format({ async = true }) end, "Format")
          map("<leader>cd", vim.diagnostic.open_float, "Problem here")
          map("<leader>cR", "<cmd>Telescope lsp_references<CR>", "References")
          map("<leader>cs", "<cmd>Telescope lsp_document_symbols<CR>", "Symbols in file")
          map("<leader>cS", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", "Symbols in project")
          map("<leader>cD", "<cmd>Telescope diagnostics<CR>", "All problems")
          map("<leader>ch", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
          end, "Toggle inlay hints")
        end,
      })
    end,
  },

  -- ── TREESITTER ────────────────────────────────────────────────
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup({
        ensure_installed = { "lua", "python", "go", "bash", "markdown", "markdown_inline" },
        auto_install = true,
        highlight = { enable = true },
        indent = { enable = true },
      })
    end,
  },

  -- ── DASHBOARD ─────────────────────────────────────────────────
  {
    "goolord/alpha-nvim",
    config = function()
      local alpha = require("alpha")
      local theme = require("alpha.themes.dashboard")

      theme.section.header.val = {
        "   __             _     ",
        [=[  / /__ ___ _  __(_)_ _ ]=],
        [=[ /  '_// _ \ |/ / /  ' \]=],
        [=[/_/\_\/_//_/___/_/_/_/_/]=],
        "                         ",
        "       k a y d e n       ",
        "                         ",
      }

      theme.section.buttons.val = {
        theme.button("f", "    Find file",     "<cmd>Telescope find_files<CR>"),
        theme.button("r", "    Recent files",  "<cmd>Telescope oldfiles<CR>"),
        theme.button("g", "    LazyGit",       "<cmd>LazyGit<CR>"),
        theme.button("e", "    File tree",     "<cmd>Neotree toggle<CR>"),
        theme.button("q", "    Quit",          "<cmd>qa<CR>"),
      }

      theme.section.footer.val = {
        "                                                     ",
        "  neovim loaded in " .. os.date("%H:%M:%S"),
      }

      theme.section.header.opts.hl = "Constant"
      theme.section.buttons.opts.hl = "String"

      alpha.setup(theme.config)
    end,
  },

  -- ── LAZYGIT ───────────────────────────────────────────────────
  {
    "kdheepak/lazygit.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>lg", "<cmd>LazyGit<CR>", desc = "LazyGit" },
    },
  },

  -- ── IMAGE VIEWER ──────────────────────────────────────────────
  {
    "3rd/image.nvim",
    build = "make",
    opts = {
      kitty = { enabled = true, clear_empty_lines = true },
      integrations = {
        markdown = { enabled = true, clear_in_empty_lines = true },
        neorg = { enabled = false },
        nvim_tree = { enabled = true },
      },
    },
  },

  -- ── MARKDOWN RENDER (notes) ───────────────────────────────────
  -- Big headings via kitty's text sizing protocol (OSC 66, kitty >= 0.40).
  -- <leader>m is the music player, so notes live under <leader>n.
  {
    "denny0223/md-render.nvim",
    version = false,
    cmd = "MdRender",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<leader>nv", "<cmd>botright vert MdRender split<CR>", desc = "Notes: preview split" },
      { "<leader>np", "<Plug>(md-render-preview)",     desc = "Notes: float preview" },
      { "<leader>nt", "<Plug>(md-render-preview-tab)", desc = "Notes: tab preview" },
      { "<leader>nr", "<Plug>(md-render-toggle)",      desc = "Notes: toggle render in place" },
      { "<leader>na", "<cmd>MdRender auto toggle<CR>", desc = "Notes: auto-render outside insert" },
      { "<leader>ns", "<cmd>MdRender textsize toggle<CR>", desc = "Notes: toggle big headings" },
    },
    config = function()
      require("md-render.text_size").setup({ enabled = true, backend = "auto" })
      require("md-render.icons").setup({ style = "nerd" }) -- kitty uses JetBrainsMono Nerd Font
    end,
  },

  -- ── OPENCODE ──────────────────────────────────────────────────
  {
    "nickjvandyke/opencode.nvim",
    version = "*",
    config = function()
      vim.g.opencode_opts = {}
      vim.keymap.set({ "n", "x" }, "<leader>oa",
        function() require("opencode").ask("@this: ", { submit = true }) end,
        { desc = "Ask opencode" })
      vim.keymap.set({ "n", "x" }, "<leader>os",
        function() require("opencode").select() end,
        { desc = "Select opencode" })
      vim.keymap.set("n", "<leader>ot",
        function() require("opencode").toggle() end,
        { desc = "Toggle opencode" })
    end,
  },

  -- ── AUTOCOMPLETE ──────────────────────────────────────────────
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")

      cmp.setup({
        snippet = {
          expand = function(args) luasnip.lsp_expand(args.body) end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-b>"] = cmp.mapping.scroll_docs(-4),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp" },
          { name = "luasnip" },
        }, {
          { name = "buffer" },
        }),
      })
    end,
  },

})


-- ═══════════════════════════════════════════════════════════════════
--  4. Transparency
-- ═══════════════════════════════════════════════════════════════════

local function clear_bg()
  local groups = {
    "Normal", "NormalNC", "SignColumn", "MsgArea",
    "TelescopeNormal", "TelescopeBorder", "TelescopePromptNormal", "TelescopePromptBorder",
    "TelescopeResultsNormal", "TelescopeResultsBorder", "TelescopePreviewNormal", "TelescopePreviewBorder",
    "TelescopeTitle", "TelescopeMultiSelection", "TelescopeMatching", "TelescopeSelectionCaret",
    "TelescopePromptPrefix", "TelescopePromptTitle",
    "NeoTreeNormal", "NeoTreeNormalNC",
    "NoiceCmdlinePopup", "NoiceCmdlinePopupBorder", "NoiceMini",
    "NoiceCmdline", "NoiceInput",
    "ToggleTerm1FloatNormal", "ToggleTerm1FloatBorder",
    "StatusLine", "StatusLineNC", "TabLine", "TabLineFill", "TabLineSel",
    "WinBar", "WinBarNC",
    "LineNr", "LineNrAbove", "LineNrBelow", "CursorLineNr",
  }
  for _, group in ipairs(groups) do
    vim.api.nvim_set_hl(0, group, { bg = "none", ctermbg = "none" })
  end
end

vim.api.nvim_create_autocmd("ColorScheme", { callback = clear_bg })
clear_bg()
-- plugins load after startup; clear again once everything is ready
vim.api.nvim_create_autocmd("VimEnter", {
  callback = function() vim.schedule(clear_bg) end,
  once = true,
})


-- ═══════════════════════════════════════════════════════════════════
--  5. Keymaps
-- ═══════════════════════════════════════════════════════════════════

-- ── General ─────────────────────────────────────────────────────
local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Find files (cwd)" })
vim.keymap.set("n", "<leader>fp", function() builtin.find_files({ cwd = vim.fn.expand("~/programs/projects") }) end, { desc = "Find projects" })
vim.keymap.set("n", "<leader>fd", function() builtin.find_files({ cwd = vim.fn.expand("~/dotfiles") }) end, { desc = "Find dotfiles" })
vim.keymap.set("n", "<leader>fw", function() builtin.find_files({ cwd = vim.fn.expand("~/Downloads") }) end, { desc = "Find downloads" })
vim.keymap.set("n", "<leader>fD", function() builtin.find_files({ cwd = vim.fn.expand("~/Documents") }) end, { desc = "Find documents" })
-- <leader>e: open the tree, or jump into it; in it, close it
vim.keymap.set("n", "<leader>e", function()
  vim.cmd(vim.bo.filetype == "neo-tree" and "Neotree close" or "Neotree focus last")
end, { silent = true, desc = "File tree" })
vim.keymap.set("n", "<leader>E", "<cmd>Neotree float reveal<CR>", { silent = true, desc = "File tree (float, this file)" })
vim.keymap.set("n", "<leader>tt", ":ToggleTerm direction=float<CR>", { silent = true, desc = "Terminal" })

-- ── Buffer switching (like ked's Tab/S-Tab) ────────────────────
vim.keymap.set("n", "<Tab>",   "<cmd>BufferLineCycleNext<CR>", { silent = true, desc = "Next buffer" })
vim.keymap.set("n", "<S-Tab>", "<cmd>BufferLineCyclePrev<CR>", { silent = true, desc = "Prev buffer" })
vim.keymap.set("n", "<leader>bc", "<cmd>bdelete<CR>", { silent = true, desc = "Close buffer" })
vim.keymap.set("n", "<leader>bp", "<cmd>BufferLinePick<CR>", { silent = true, desc = "Pick buffer" })

-- ── Runner ──────────────────────────────────────────────────────
vim.keymap.set("n", "<leader>r", function()
  vim.cmd("write")
  local ft = vim.bo.filetype
  local runners = {
    python = "python3 %",
    sh = "bash %",
    lua = "lua %",
    go = "go run %",
  }
  if ft == "rust" then
    -- a Cargo project runs with cargo from its root (a file in src/bin/
    -- as its own binary); a lone .rs file is compiled with rustc and run
    local file = vim.fn.expand("%:p")
    local manifest = vim.fs.find("Cargo.toml", { upward = true, path = vim.fn.expand("%:p:h") })[1]
    if manifest then
      local root = vim.fs.dirname(manifest)
      local bin = file:match("/src/bin/([^/]+)%.rs$") or file:match("/src/bin/([^/]+)/main%.rs$")
      if not bin and vim.fn.isdirectory(root .. "/src/bin") == 1 then
        -- more than one binary: cargo needs telling which; the package's own
        for line in io.lines(manifest) do
          local name = line:match('^%s*name%s*=%s*"(.-)"')
          if name then bin = name break end
        end
      end
      runners.rust = 'cd "' .. root .. '" && cargo run -q' .. (bin and (" --bin " .. bin) or "")
    else
      local out = vim.fn.tempname()
      runners.rust = 'rustc --edition 2021 "' .. file .. '" -o "' .. out .. '" && "' .. out .. '"'
    end
  end
  if runners[ft] then
    vim.cmd("TermExec cmd='" .. runners[ft] .. "'")
  else
    vim.notify("No runner for " .. ft, vim.log.levels.WARN)
  end
end, { desc = "Run file" })

-- ── Paste image ─────────────────────────────────────────────────
vim.keymap.set("n", "<leader>pi", function()
  local file_dir = vim.fn.expand("%:p:h")
  local assets_dir = file_dir .. "/assets"
  vim.fn.mkdir(assets_dir, "p")

  local timestamp = os.date("%Y%m%d_%H%M%S")
  local filename = timestamp .. ".png"
  local filepath = assets_dir .. "/" .. filename

  local ok = os.execute("pngpaste " .. vim.fn.shellescape(filepath) .. " 2>/dev/null")
  if ok ~= 0 then
    vim.notify("No image in clipboard", vim.log.levels.WARN)
    return
  end

  local relpath = "assets/" .. filename
  vim.api.nvim_put({ "![](" .. relpath .. ")" }, "c", true, true)
  vim.notify("Pasted " .. relpath)
end, { desc = "Paste image" })

-- ── Music ───────────────────────────────────────────────────────
vim.keymap.set("n", "<leader>mp", music.play_picker,  { desc = "Pick music" })
vim.keymap.set("n", "<leader>mu", music.play_url,     { desc = "Play URL" })
vim.keymap.set("n", "<leader>mn", music.next,          { desc = "Next track" })
vim.keymap.set("n", "<leader>mb", music.prev,          { desc = "Prev track" })
vim.keymap.set("n", "<leader>ms", music.stop,          { desc = "Stop" })
vim.keymap.set("n", "<leader>mx", music.toggle,        { desc = "Pause/resume" })
vim.keymap.set("n", "<leader>m=", music.volume_up,     { desc = "Volume up" })
vim.keymap.set("n", "<leader>m-", music.volume_down,   { desc = "Volume down" })
vim.keymap.set("n", "<leader>m<space>", music.now_playing, { desc = "Now playing" })
vim.keymap.set("n", "<leader>mq", music.quit,          { desc = "Quit mpv" })
vim.keymap.set("n", "<leader>ml", music.toggle_loop,   { desc = "Toggle loop" })

-- ── Rainbow ──────────────────────────────────────────────────────
vim.keymap.set("n", "<leader>ur", "<cmd>Rainbow<CR>", { desc = "Toggle rainbow hues" })


-- ═══════════════════════════════════════════════════════════════════
--  Following kshell's theme
-- ═══════════════════════════════════════════════════════════════════
-- Putting a theme on in kshell rewrites this file: the colorscheme line and
-- the status line's colours. Watch it, and wear the new ones at once in every
-- open neovim, rather than on the next start. (Chameleon's own colours, which
-- change with the wallpaper, are followed by colors/chameleon.lua.)
do
  local file = vim.fn.resolve(vim.fn.stdpath("config") .. "/init.lua")
  local dir = vim.fn.fnamemodify(file, ":h")

  -- the colorscheme named here, and the status line's colours
  local function read()
    local ok, lines = pcall(vim.fn.readfile, file)
    if not ok then return end
    local scheme, palette, inside = nil, {}, false
    for _, line in ipairs(lines) do
      scheme = scheme or line:match('^vim%.cmd%.colorscheme%("([^"]+)"%)')
      if not next(palette) and line:match("^%s*local c = {") then
        inside = true
      elseif inside then
        if line:match("^%s*}") then
          inside = false
        else
          local key, value = line:match('^%s*([%w_]+)%s*=%s*"([^"]*)"')
          if key then palette[key] = value end
        end
      end
    end
    return scheme, palette
  end

  local worn = {}
  local function follow()
    local scheme, palette = read()
    if scheme and scheme ~= vim.g.colors_name then
      pcall(vim.cmd.colorscheme, scheme)
    end
    local key = palette and table.concat({ palette.fg or "", palette.dim or "", palette.accent or "", palette.mid or "" }, ",")
    if key and key ~= worn.key and palette.accent and _G.kshell_lualine then
      worn.key = key
      pcall(_G.kshell_lualine, palette)
    end
  end

  -- kshell replaces the file rather than writing into it, so the folder is
  -- watched; a burst of events settles for a moment first
  local settle = vim.uv.new_timer()
  local watcher = vim.uv.new_fs_event()
  if settle and watcher then
    watcher:start(dir, {}, function(err, name)
      if err or (name and name ~= "init.lua") then return end
      settle:stop()
      settle:start(150, 0, vim.schedule_wrap(follow))
    end)
  end
end
