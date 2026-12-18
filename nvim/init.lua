vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
local l = require('pietietjie.loggers')
local function zz(move_fn)
  return function(...)
    move_fn(...)
    if vim.api.nvim_get_mode().mode == 'n' then
      vim.cmd('normal! zz')
    end
  end
end
-- if windows use the chocolatey sqlite package
if (string.find(vim.uv.os_uname().sysname, "indows")) then
  vim.cmd("let g:sqlite_clib_path = '/ProgramData/chocolatey/lib/SQLite/tools/sqlite3.dll'")
end
if (string.find(vim.uv.os_uname().sysname, "Linux") and vim.uv.fs_stat('/run/current-system/sw/lib/libsqlite3.so')) then
  vim.cmd("let g:sqlite_clib_path = '/run/current-system/sw/lib/libsqlite3.so'")
end

local function is_visual()
  local mode = vim.api.nvim_get_mode().mode
  return mode == "v" or mode == "V"
end

local function get_visual_selection()
  if is_visual() then
    vim.cmd.normal('y')
    return vim.fn.getreg('"');
  end
end

-- Install package manager
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system {
    'git',
    'clone',
    '--filter=blob:none',
    'https://github.com/folke/lazy.nvim.git',
    '--branch=stable', -- latest stable release
    lazypath,
  }
end
vim.opt.rtp:prepend(lazypath)

-- ----------------------------------------------------
-- Options
-- ----------------------------------------------------
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.o.exrc = true
vim.o.langmap = require('pietietjie.langmap')

vim.diagnostic.config({ underline = true, float = { border = 'rounded' } })

-- Set highlight on search
vim.o.hlsearch = false

-- Enable break indent
vim.o.breakindent = true

vim.opt.smartindent = true

vim.opt.number = true
vim.opt.relativenumber = true

-- Set completeopt to have a better completion experience
vim.o.completeopt = 'menuone,noselect'

-- For tab completion complete the longest common match then cycle through the matches
vim.opt.wildmode = 'longest:full,full'

vim.opt.title = true

vim.opt.mouse = 'a'

vim.opt.termguicolors = true

-- Search settings
vim.opt.ignorecase = true
vim.opt.smartcase = true -- case sensitive searches when there is a capital in the search

vim.opt.list = true      -- enable the below listchars
vim.opt.listchars = { tab = '▸ ', trail = '·' }

vim.opt.fillchars:append('eob: ')

vim.opt.splitright = true

vim.opt.spell = true
vim.opt.spelllang = 'en_us,el'
vim.opt.spelloptions = 'camel'

vim.opt.scrolloff = 8

vim.opt.confirm = true        -- ask for confirmation instead of erring

vim.opt.undofile = true       -- persistent undo

vim.opt.backup = true         -- automatically save a backup file

vim.opt.backupdir:remove('.') -- keep backups out of the current directory

vim.opt.signcolumn = 'yes:1'

vim.cmd('autocmd FileType netrw setl bufhidden=delete')
vim.cmd('let g:netrw_fastbrowse = 0')
vim.cmd('let g:netrw_bufsettings = \'noma nomod nu nowrap ro nobl\'')
vim.cmd('autocmd FileType netrw setlocal number')

-- ----------------------------------------------------
-- Custom Commands
-- ----------------------------------------------------
vim.api.nvim_create_user_command('E', 'e .env', {})


require('lazy').setup({


  checker = {
    check_pinned = true
  },
  -- NOTE: First, some plugins that don't require any configuration

  -- Git related plugins
  { 'tpope/vim-fugitive', event = "VeryLazy" },

  -- adds, replaces, removes surrounding pairs
  {
    "kylechui/nvim-surround",
    event = "VeryLazy",
    config = function()
      local config = require("nvim-surround.config")
      local heredocs = require('pietietjie.heredoc')

      local function heredoc_capture(capture)
        return config.get_selection({ query = { capture = capture, type = "textobjects" } })
      end

      local function line_end(row)
        return math.max(1, vim.fn.col({ row, '$' }) - 1)
      end

      local function step_back(pos)
        if pos[2] > 1 then
          return { pos[1], pos[2] - 1 }
        end
        return { pos[1] - 1, line_end(pos[1] - 1) }
      end

      local function step_forward(pos)
        if pos[2] < line_end(pos[1]) then
          return { pos[1], pos[2] + 1 }
        end
        return { pos[1] + 1, 1 }
      end

      local function trailing_terminator(pos)
        local line = vim.fn.getline(pos[1])
        if line:sub(pos[2] + 1, pos[2] + 1) == ';' then
          return { pos[1], pos[2] + 1 }
        end
        return pos
      end

      local function heredoc_delim_selections(with_terminator)
        local outer = heredoc_capture("@heredoc.outer")
        local inner = heredoc_capture("@heredoc.inner")
        if not outer or not inner then
          return nil
        end
        local close_end = outer.last_pos
        if with_terminator then
          close_end = trailing_terminator(close_end)
        end
        return {
          left = { first_pos = outer.first_pos, last_pos = step_back(inner.first_pos) },
          right = { first_pos = step_forward(inner.last_pos), last_pos = close_end },
        }
      end

      local pending_align = nil

      local function heredoc_delims()
        if not heredocs.is_supported() then
          return nil
        end
        local tag = nil
        if not heredocs.config().staticDelim then
          tag = config.get_input("Enter the heredoc title: ")
          if not tag then
            return nil
          end
        end
        local delims = heredocs.get_delims(tag)
        pending_align = {
          open = delims.open,
          close = delims.close,
          indent = heredocs.current_indent(),
        }
        vim.schedule(function()
          local spec = pending_align
          pending_align = nil
          if spec then
            heredocs.align(spec)
          end
        end)
        return { { delims.open, "" }, { "", delims.close } }
      end

      require("nvim-surround").setup({
        indent_lines = function(start, stop)
          if pending_align then
            return
          end
          config.default_opts.indent_lines(start, stop)
        end,
        surrounds = {
          ["h"] = {
            add = function()
              return heredoc_delims()
            end,
            find = function()
              return heredoc_capture("@heredoc.outer")
            end,
            delete = function()
              return heredoc_delim_selections(false)
            end,
            change = {
              target = function()
                return heredoc_delim_selections(true)
              end,
              replacement = function()
                return heredoc_delims()
              end,
            },
            label = "heredoc",
          },
        }
      })
      vim.keymap.set('n', 's', 'ys', { desc = 'Vim surround', remap = true })
      vim.keymap.set('v', 's', 'S', { desc = 'Vim surround', remap = true })
    end
  },

  -- improves netrw
  {
    'tpope/vim-vinegar',
    event = "VeryLazy",
    config = function()
      -- Fix: vim-vinegar's `-` doesn't always position the cursor on the current
      -- file when opening netrw from a subdirectory. This override opens the
      -- directory and then searches for the filename to place the cursor on it.
      -- Vinegar's buffer-local netrw mapping (for going up directories) still
      -- takes precedence inside netrw buffers, so that behaviour is unchanged.
      vim.keymap.set('n', '-', function()
        local file = vim.fn.expand('%:t')
        local dir = vim.fn.expand('%:p:h')
        vim.cmd('edit ' .. vim.fn.fnameescape(dir))
        if file ~= '' then
          vim.defer_fn(function()
            if vim.bo.filetype == 'netrw' then
              vim.fn.search(vim.fn.escape(file, '.*[]^$\\'), 'w')
            end
          end, 20)
        end
      end, { desc = 'Open netrw in current file directory' })
    end,
  },

  -- adds compatibility for "." in other packages
  { 'tpope/vim-repeat',   event = "VeryLazy" },

  -- use * to search visual mode selection
  {
    'nelstrom/vim-visual-star-search',
    event = "VeryLazy",
  },

  -- continue editing file from last location
  'farmergreg/vim-lastplace',

  -- Detect tabstop and shiftwidth automatically
  {
    'tpope/vim-sleuth',
    event = "VeryLazy",
  },

  -- detects the root dir of the project
  {
    'airblade/vim-rooter',
    init = function() vim.g.rooter_manual_only = 1 end,
    config = function() vim.cmd('Rooter') end,
  },

  -- NOTE: This is where your plugins related to LSP can be installed.
  --  The configuration is done below. Search for lspconfig to find it below.
  {
    -- LSP Configuration & Plugins
    'neovim/nvim-lspconfig',
    dependencies = {
      -- Automatically install LSPs to stdpath for neovim
      { 'williamboman/mason.nvim', config = true },
      'williamboman/mason-lspconfig.nvim',
      -- Useful status updates for LSP
      -- NOTE: `opts = {}` is the same as calling `require('fidget').setup({})`
      { 'j-hui/fidget.nvim',       opts = {} },
      -- Additional lua configuration, makes nvim stuff amazing!
      { 'folke/lazydev.nvim',      ft = 'lua',   opts = {} },
    },
  },

  -- Autocompletion
  {
    'hrsh7th/nvim-cmp',
    event = "VeryLazy",
    dependencies = {
      -- Snippet Engine & its associated nvim-cmp source
      'L3MON4D3/LuaSnip',
      'saadparwaiz1/cmp_luasnip',
      -- Adds LSP completion capabilities
      'hrsh7th/cmp-nvim-lsp',
      'hrsh7th/cmp-path',
      -- Adds a number of user-friendly snippets
      'rafamadriz/friendly-snippets',
    },
  },

  {
    'MeanderingProgrammer/render-markdown.nvim',
    event = "VeryLazy",
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' },
    opts = {
      heading = {
        icons = { '󰉫 ', '󰉬 ', '󰉭 ', '󰉮 ', '󰉯 ', '󰉰 ' },
      },
      code = {
        style = 'full',
        border = 'thick',
        left_pad = 4,
        right_pad = 4,
      },
    },
    config = function(_, opts)
      require('render-markdown').setup(opts)
      -- bold background colours for each heading level
      local hl = vim.api.nvim_set_hl
      hl(0, 'RenderMarkdownH1', { fg = '#7aa2f7', bold = true })
      hl(0, 'RenderMarkdownH2', { fg = '#e0af68', bold = true })
      hl(0, 'RenderMarkdownH3', { fg = '#9ece6a', bold = true })
      hl(0, 'RenderMarkdownH4', { fg = '#7dcfff', bold = true })
      hl(0, 'RenderMarkdownH5', { fg = '#bb9af7', bold = true })
      hl(0, 'RenderMarkdownH6', { fg = '#9d7cd8', bold = true })
      hl(0, 'RenderMarkdownH1Bg', { bg = '#24283b', fg = '#7aa2f7', bold = true })
      hl(0, 'RenderMarkdownH2Bg', { bg = '#2a2520', fg = '#e0af68', bold = true })
      hl(0, 'RenderMarkdownH3Bg', { bg = '#1f2b24', fg = '#9ece6a', bold = true })
      hl(0, 'RenderMarkdownH4Bg', { bg = '#1b2b34', fg = '#7dcfff', bold = true })
      hl(0, 'RenderMarkdownH5Bg', { bg = '#2a2438', fg = '#bb9af7', bold = true })
      hl(0, 'RenderMarkdownH6Bg', { bg = '#241f33', fg = '#9d7cd8', bold = true })
    end,
  },

  -- Useful plugin to show you pending keybinds.
  {
    'folke/which-key.nvim',
    event = "VeryLazy",
    opts = {}
  },

  {
    -- Adds git related signs to the gutter, as well as utilities for managing changes
    'lewis6991/gitsigns.nvim',
    event = "VeryLazy",
    opts = {
      sign_priority = 20,
      -- See `:help gitsigns.txt`
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
      on_attach = function(bufnr)
        vim.keymap.set('n', '[_Hunk]v', require('gitsigns').preview_hunk, { buffer = bufnr, desc = '[h]unk pre[v]iew' })
        vim.keymap.set('n', '[_Hunk]a', require('gitsigns').stage_hunk, { buffer = bufnr, desc = '[h]unk [a]dd' })
        vim.keymap.set(
          'n',
          '[_Hunk]u',
          require('gitsigns').stage_hunk,
          {
            buffer = bufnr,
            desc =
            '[h]unk [u]nstage (Gitsigns removed the unstage hunk and it is now a toggle still keeping this for muscle memory)'
          }
        )
        vim.keymap.set('n', '[_Hunk]r', require('gitsigns').reset_hunk, { buffer = bufnr, desc = '[h]unk [r]eset' })
        vim.keymap.set(
          'n',
          '[_Git]a',
          function()
            vim.cmd("sil Git add %")
          end,
          { buffer = bufnr, desc = '[g]it [a]dd current buffer' }
        )
        vim.keymap.set(
          'n',
          '[_Git]u',
          function()
            vim.cmd("sil Git restore % --staged")
          end,
          { buffer = bufnr, desc = '[g]it [u]nstage current buffer' }
        )
        vim.keymap.set(
          'n',
          '[_Git]r',
          function()
            vim.cmd("sil Git restore %")
          end,
          { buffer = bufnr, desc = '[g]it [r]estore current buffer' }
        )
        vim.keymap.set('n', '[_Git]b', require('gitsigns').blame_line, { buffer = bufnr, desc = '[g]it [b]lame' })
      end,
    },
  },

  -- theme
  {
    'folke/tokyonight.nvim',
    priority = 1000,
  },

  {
    -- Set lualine as statusline
    'nvim-lualine/lualine.nvim',
    dependencies = 'kyazdani42/nvim-web-devicons',
    opts = {
      options = {
        theme = 'tokyonight',
        component_separators = '|',
      },
      sections = {
        lualine_a = {
          {
            function()
              return require('hydra.statusline').get_name() or ''
            end,
            cond = function()
              local ok, hydra_statusline = pcall(require, 'hydra.statusline')
              return ok and hydra_statusline.is_active()
            end,
            color = { fg = '#1A1B26', bg = '#F7768E', gui = 'bold' },
            separator = { right = '' },
          },
          'mode',
        },
        lualine_b = {
          {
            function()
              local recording_register = vim.fn.reg_recording()
              if recording_register == '' then
                return ''
              else
                return 'RECORDING @' .. recording_register
              end
            end,
            cond = function()
              return vim.fn.reg_recording() ~= ''
            end,
            color = { fg = '#E0AF68', bg = '#2D445D' },
          },
          {
            function()
              local dap = require('dap')
              local session = dap.session()
              if not session then
                return ''
              end
              local label = (session.stopped_thread_id and '' or '')
                  .. ' ' .. (session.config.name or '[No Name]')
              if vim.tbl_count(dap.sessions()) > 1 then
                label = label .. ' '
              end
              return label
            end,
            cond = function()
              return package.loaded['dap'] ~= nil and require('dap').session() ~= nil
            end,
            color = { bg = '#E0AF68', fg = '#1b1d2b' },
          },
          'branch',
          'diff',
        },
        lualine_c = {
          {
            'filename',
            file_status = true,
            path = 1,
          },
        },
        lualine_x = {
          {
            'diagnostics',
            sources = { 'nvim_diagnostic' },
            sections = { 'error', 'warn', 'info', 'hint' },
            symbols = { error = ' ', warn = ' ', info = ' ', hint = ' ' },
            update_in_insert = false,
          },
          'encoding',
          'fileformat',
          'filetype',
        },
        lualine_y = { 'progress' },
        lualine_z = { 'location' },
      },
    },
  },

  -- Shows active buffers at the top to the screen kind of like vscode's file tabs
  {
    'akinsho/bufferline.nvim',
    event = "VeryLazy",
    dependencies = 'kyazdani42/nvim-web-devicons',
    config = function()
      require('bufferline').setup({
        options = {
          tab_size = 0,
          max_name_length = 25,
          offsets = {
            {
              filetype = 'NvimTree',
              text = ' Files',
              textalign = 'left',
            },
          },
          modified_icon = '😒',
          custom_areas = {
            left = function()
              return {
                { text = '    ', fg = '#bb9af7', bg = '' },
              }
            end,
          },
        },
      })
    end,
  },

  -- Makes that bracket pairs have different colors based on level {#color1 {#color2 {#color3 { #color1 } } } }
  {
    'HiPhish/rainbow-delimiters.nvim',
    event = "VeryLazy",
  },

  {
    -- -- Add indentation guides even on blank lines
    'lukas-reineke/indent-blankline.nvim',
    event = "VeryLazy",
    main = "ibl",
    opts = {
      exclude = {
        filetypes = {
          'help',
          'terminal',
          'lspinfo',
          'TelescopePrompt',
          'TelescopeResults',
        },
        buftypes = {
          'terminal'
        },
      },
      indent = {
        char = '┊',
      },
    },
  },

  -- Add comment key binding on "gc"
  {
    'numToStr/Comment.nvim',
    event = "VeryLazy",
    opts = {},
  },

  -- Fuzzy Finder (files, LSP, etc)
  {
    'nvim-telescope/telescope.nvim',
    branch = 'master',
    dependencies = {
      'nvim-lua/plenary.nvim',
      {
        "nvim-telescope/telescope-live-grep-args.nvim",
        version = "^1.0.0",
      },
      'debugloop/telescope-undo.nvim',
    }
  },

  -- Fuzzy Finder Algorithm which requires local dependencies to be built.
  -- Only load if `make` is available. Make sure you have the system
  -- requirements installed.
  {
    'nvim-telescope/telescope-fzf-native.nvim',
    -- NOTE: If you are having trouble with this installation,
    --       refer to the README for telescope-fzf-native for more instructions.
    build = 'make',
    cond = function()
      return vim.fn.executable 'make' == 1
    end,
  },

  -- adds history to telescope uses sqlite
  {
    'nvim-telescope/telescope-smart-history.nvim',
    dependencies = {
      'kkharji/sqlite.lua',
    }
  },

  -- Highlight, edit, and navigate code
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    dependencies = {
      'nvim-treesitter/nvim-treesitter-textobjects',
    },
    build = ':TSUpdate',
  },

  -- LSP features inside injected language regions (e.g. lua blocks in markdown)
  -- {
  --   'jmbuhr/otter.nvim',
  --   dependencies = { 'nvim-treesitter/nvim-treesitter' },
  --   opts = {},
  --   config = function(_, opts)
  --     require('otter').setup(opts)
  --     vim.api.nvim_create_autocmd('FileType', {
  --       pattern = { 'markdown', 'html', 'php' },
  --       callback = function() require('otter').activate() end,
  --       desc = 'Auto-activate otter for injected language LSP',
  --     })
  --     vim.api.nvim_create_autocmd('BufNew', {
  --       pattern = '*.otter.*',
  --       callback = function(ev)
  --         vim.bo[ev.buf].bufhidden = 'wipe'
  --         vim.bo[ev.buf].buflisted = false
  --       end,
  --       desc = 'Prevent otter buffers from prompting to save',
  --     })
  --   end,
  --   ft = { 'markdown', 'html', 'php' },
  --   keys = {
  --     { '<leader>la', function() require('otter').activate() end,   desc = '[L]SP [A]ctivate otter' },
  --     { '<leader>ld', function() require('otter').deactivate() end, desc = '[L]SP [D]eactivate otter' },
  --   },
  -- },

  -- show the current context of the cursor like which function, class, if statement, loop, etc. at the top of the buffer
  {
    'nvim-treesitter/nvim-treesitter-context',
    event = "VeryLazy",
    config = function()
      require('treesitter-context').setup({
        enable = true,            -- Enable this plugin (Can be enabled/disabled later via commands)
        max_lines = 5,            -- How many lines the window should span. Values <= 0 mean no limit.
        min_window_height = 0,    -- Minimum editor window height to enable context. Values <= 0 mean no limit.
        line_numbers = true,
        multiline_threshold = 20, -- Maximum number of lines to show for a single context
        trim_scope = 'outer',     -- Which context lines to discard if `max_lines` is exceeded. Choices: 'inner', 'outer'
        mode = 'cursor',          -- Line used to calculate context. Choices: 'cursor', 'topline'
        -- Separator between context and content. Should be a single character string, like '-'.
        -- When separator is set, the context will only show up when there are at least 2 lines above cursorline.
        separator = nil,
        zindex = 20,     -- The Z-index of the context window
        on_attach = nil, -- (fun(buf: integer): boolean) return false to disable attaching
      })
    end
  },

  -- allows easier custom text objects
  -- https://github.com/kana/vim-textobj-user/wiki
  {
    'kana/vim-textobj-user',
    event = "VeryLazy",
    dependencies = {
      'whatyouhide/vim-textobj-xmlattr',     -- for XML based text objects
      'kana/vim-textobj-entire',             -- for 'ae' and 'ie' everything
      'glts/vim-textobj-comment',            -- comments 'ac' and 'ic'
      'michaeljsmith/vim-indent-object',     -- 'ii' indentation
      'kana/vim-textobj-lastpat',            -- 'i/' last searched pattern
      'Julian/vim-textobj-variable-segment', -- 'iv' case segment
    }
  },

  {
    'nishigori/increment-activator',
    event = "VeryLazy",
    config = function()
      vim.cmd(
        "let g:increment_activator_filetype_candidates = { '_': [['true', 'false'],['enable', 'disable'],['enabled','disabled'],], }"
      )
    end
  },

  -- saves buffers automatically
  {
    'pocco81/auto-save.nvim',
    event = "VeryLazy",
    config = function()
      require("auto-save").setup({
        enabled = true,        -- start auto-save when the plugin is loaded (i.e. when your package manager loads it)
        execution_message = {
          message = function() -- message to print on save
            return (" 󱑆 " .. vim.fn.strftime("%H:%M:%S"))
          end,
          dim = 0,                 -- dim the color of `message`
          cleaning_interval = 250, -- (milliseconds) automatically clean MsgArea after displaying `message`. See :h MsgArea
        },
        trigger_events = {},       -- vim events that trigger auto-save. See :h events
        -- function that determines whether to save the current buffer or not
        -- return true: if buffer is ok to be saved
        -- return false: if it's not ok to be saved
        condition = function(buf)
          local fn = vim.fn
          local utils = require("auto-save.utils.data")
          if
              fn.getbufvar(buf, "&modifiable") == 1 and
              utils.not_in(fn.getbufvar(buf, "&filetype"), {}) then
            return true                -- met condition(s), can save
          end
          return false                 -- can't save
        end,
        write_all_buffers = false,     -- write all buffers when the current one meets `condition`
        debounce_delay = 5000,         -- saves the file at most every `debounce_delay` milliseconds
        callbacks = {                  -- functions to be executed at different intervals
          enabling = nil,              -- ran when enabling auto-save
          disabling = nil,             -- ran when disabling auto-save
          before_asserting_save = nil, -- ran before checking `condition`
          before_saving = nil,         -- ran before doing the actual save
          after_saving = nil           -- ran after doing the actual save
        }
      })
    end
  },

  -- improves the styling of the folded lines
  {
    "bbjornstad/pretty-fold.nvim",
    event = "VeryLazy",
    config = function()
      require('pretty-fold').setup({
        sections = {
          left = {
            '› ', 'content',
          },
          right = {
            ' ', 'number_of_folded_lines', ': ', 'percentage', ' ',
            function(config) return config.fill_char:rep(3) end
          }
        },
        fill_char = ' ',
      })
    end
  },

  -- hides env values
  { 'laytan/cloak.nvim', event = "VeryLazy" },

  {
    'echasnovski/mini.hipatterns',
    event = "VeryLazy",
    config = function()
      local hipatterns = require('mini.hipatterns')
      local colors = require('pietietjie.colors')

      local function hex_to_hl(hex)
        return MiniHipatterns.compute_hex_color_group(hex, 'bg')
      end

      local function color_group(pattern_str, parser)
        return {
          pattern = pattern_str,
          group = function(_, match)
            local hex = parser(match)
            if hex then return hex_to_hl(hex) end
          end,
        }
      end

      local function rgb_parser(match)
        local red, green, blue = match:match('(%d+)%s*,%s*(%d+)%s*,%s*(%d+)')
        if red then
          return string.format('#%02x%02x%02x',
            colors.clamp(tonumber(red), 0, 255), colors.clamp(tonumber(green), 0, 255), colors.clamp(tonumber(blue), 0, 255))
        end
      end

      local function hsl_parser(match)
        local hue, saturation, lightness = match:match('(%d+)%s*,%s*(%d+)%%%s*,%s*(%d+)%%')
        if hue then return colors.hsl_to_hex(tonumber(hue), tonumber(saturation), tonumber(lightness)) end
      end

      local function oklch_parser(match)
        local lightness, lightness_percentage, chroma, hue = match:match('([%d%.]+)(%%?)%s+([%d%.]+)%s+([%d%.]+)')
        if lightness then
          local lv = tonumber(lightness)
          if lightness_percentage == '%' then lv = lv / 100 end
          return colors.oklch_to_hex(lv, tonumber(chroma), tonumber(hue))
        end
      end

      local function vec3_parser(match)
        local red, green, blue = match:match('([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)')
        if red then
          return string.format('#%02x%02x%02x',
            colors.clamp(math.floor(tonumber(red) * 255 + 0.5), 0, 255),
            colors.clamp(math.floor(tonumber(green) * 255 + 0.5), 0, 255),
            colors.clamp(math.floor(tonumber(blue) * 255 + 0.5), 0, 255))
        end
      end

      local function word(kw, group) return { pattern = '%f[%w]()' .. kw .. '()%f[%W]', group = group } end

      for name, hl in pairs({
        HiLogError = { fg = '#f7768e', italic = true },
        HiLogWarn  = { fg = '#e0af68', italic = true },
        HiLogInfo  = { fg = '#7dcfff', italic = true },
        HiLogDebug = { fg = '#9ece6a', italic = true },
        HiLogTrace = { fg = '#737aa2', italic = true },
        HiUrl      = { fg = '#7aa2f7', underline = true },
      }) do vim.api.nvim_set_hl(0, name, hl) end

      local function fetch_tw_colors(buf)
        local clients = vim.lsp.get_clients({ bufnr = buf, name = 'tailwindcss' })
        if #clients == 0 then return end
        clients[1]:request('textDocument/documentColor', {
          textDocument = vim.lsp.util.make_text_document_params(buf),
        }, function(err, result)
          if err or not result then
            l.warn('tailwind documentColor error: ' .. vim.inspect(err))
            return
          end
          for _, item in ipairs(result) do
            local range = item.range
            local line = vim.api.nvim_buf_get_lines(buf, range.start.line, range.start.line + 1, false)[1]
            if line then
              local raw_text = line:sub(range.start.character + 1, range['end'].character)
              -- Expand from the LSP range to the full class token (word chars + hyphens)
              local startRange = range.start.character + 1
              local endRange = range['end'].character
              while startRange > 1 and line:sub(startRange - 1, startRange - 1):match('[%w-]') do startRange = startRange - 1 end
              while endRange < #line and line:sub(endRange + 1, endRange + 1):match('[%w-]') do endRange = endRange + 1 end
              local class_name = line:sub(startRange, endRange)
              if class_name and #class_name > 0 then
                local color = item.color
                local hex = string.format('#%02x%02x%02x',
                  math.floor(color.red * 255 + 0.5),
                  math.floor(color.green * 255 + 0.5),
                  math.floor(color.blue * 255 + 0.5))
                local key = class_name:lower()
                colors.tailwind[key] = hex
                -- Also store the stripped color part (e.g. bg-base-100 → base-100)
                -- so other prefixes (text-base-100, border-base-100) resolve too
                local color_part = key:match('^%a+%-(.+)$')
                if color_part then colors.tailwind[color_part] = hex end
              end
            end
          end
        end, buf)
      end

      vim.api.nvim_create_autocmd('LspAttach', {
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if not client or client.name ~= 'tailwindcss' then return end
          local buf = args.buf
          fetch_tw_colors(buf)
          vim.api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI', 'BufEnter' }, {
            buffer = buf,
            callback = function() fetch_tw_colors(buf) end,
          })
        end,
      })

      hipatterns.setup({
        highlighters = {
          fixme           = word('FIXME', 'MiniHipatternsFixme'),
          hack            = word('HACK', 'MiniHipatternsHack'),
          todo            = word('TODO', 'MiniHipatternsTodo'),
          note            = word('NOTE', 'MiniHipatternsNote'),

          hex_color       = hipatterns.gen_highlighter.hex_color(),
          hex_color_short = {
            pattern = '()#%x%x%x()%f[^%x]',
            group = function(_, match)
              if #match ~= 4 then return end
              local red, green, blue = match:sub(2, 2), match:sub(3, 3), match:sub(4, 4)
              local hex = '#' .. red .. red .. green .. green .. blue .. blue
              return hex_to_hl(hex)
            end,
          },
          rgb             = color_group('rgb%(%s*%d+%s*,%s*%d+%s*,%s*%d+%s*%)', rgb_parser),
          rgba            = color_group('rgba%(%s*%d+%s*,%s*%d+%s*,%s*%d+%s*,%s*[%d%.]+%s*%)', rgb_parser),
          hsl             = color_group('hsl%(%s*%d+%s*,%s*%d+%%%s*,%s*%d+%%%s*%)', hsl_parser),
          hsla            = color_group('hsla%(%s*%d+%s*,%s*%d+%%%s*,%s*%d+%%%s*,%s*[%d%.]+%s*%)', hsl_parser),
          oklch           = color_group('oklch%(%s*[%d%.]+%%?%s+[%d%.]+%s+[%d%.]+%s*[^%)]*%)', oklch_parser),
          vec3            = color_group('vec3%(%s*[%d%.]+%s*,%s*[%d%.]+%s*,%s*[%d%.]+%s*%)', vec3_parser),

          css_named_color = {
            pattern = '%f[%w]()%a+()%f[%W]',
            group = function(buf_id, match, data)
              if data then
                local line = vim.api.nvim_buf_get_lines(buf_id, data.line - 1, data.line, false)[1]
                if line then
                  local before = data.from_col > 1 and line:sub(data.from_col - 1, data.from_col - 1) or ''
                  local after = data.to_col < #line and line:sub(data.to_col + 1, data.to_col + 1) or ''
                  if before == '-' or after == '-' then return end
                end
              end
              local hex = colors.css[match:lower()]
              if hex then return hex_to_hl(hex) end
            end,
          },

          tailwind        = {
            pattern = '%f[%w]()[%w-]+()%f[^%w-]',
            group = function(_, match)
              local key = match:lower()
              local hex = colors.tailwind[key]
              if hex then return hex_to_hl(hex) end
              -- Strip utility prefix (bg-, text-, border-, etc.) and check stripped color part
              local color_part = key:match('^%a+%-(.+)$')
              if color_part then
                hex = colors.tailwind[color_part]
                if hex then return hex_to_hl(hex) end
              end
            end,
          },

          log_error       = word('ERROR', 'HiLogError'),
          log_warn        = word('WARN', 'HiLogWarn'),
          log_info        = word('INFO', 'HiLogInfo'),
          log_debug       = word('DEBUG', 'HiLogDebug'),
          log_trace       = word('TRACE', 'HiLogTrace'),

          url             = { pattern = 'https?://[%w_.~!*:@&=+$/?#%%-%%]+', group = 'HiUrl' },
          email           = { pattern = '[%w._%+-]+@[%w.-]+%.%a%a+', group = 'HiUrl' },
        },
      })
    end,
  },

  {
    'echasnovski/mini.splitjoin',
    event = "VeryLazy",
    opts = {},
  },

  -- useless plugin
  {
    'eandrju/cellular-automaton.nvim',
    event = "VeryLazy",
  },

  {
    "folke/noice.nvim",
    event = "VeryLazy",
    dependencies = {
      "MunifTanjim/nui.nvim",
    },
    opts = {
      lsp = {
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
          ["cmp.entry.get_documentation"] = true,
        },
      },
      views = {
        cmdline_popup = {
          position = {
            row = "45%",
            col = "50%",
          },
        },

        cmdline_popupmenu = {
          position = {
            row = "45%",
            col = "50%",
          },
        },
        fullscreen = {
          view = "popup",
          border = { style = "none" },
          position = "50%",
          size = { width = "90%", height = "90%" },
        },
      },
      routes = {
        { filter = { event = "msg_history_show" }, opts = { skip = true } },
      },
      commands = {
        history = {
          view = "fullscreen",
          filter = {
            any = {
              { event = "notify" },
              { event = "lsp",    kind = "message" },
              {
                event = "msg_show",
                ["not"] = { kind = { "confirm", "confirm_sub", "number_prompt", "search_count", "return_prompt" } },
              },
            },
          },
        },
        all = { view = "fullscreen" },
      },
    },
    init = function()
      vim.api.nvim_create_autocmd("CmdlineLeave", {
        callback = function()
          if vim.fn.getcmdtype() == ":" and vim.fn.getcmdline():match("^%s*mes%a*%s*$") then
            vim.schedule(function() vim.cmd("Noice history") end)
          end
        end,
      })
    end,
    keys = {
      { "<S-Enter>",   function() require("noice").redirect(vim.fn.getcmdline()) end,                 mode = "c",                 desc = "Redirect Cmdline" },
      { "[_Search]nl", function() require("noice").cmd("last") end,                                   desc = "Noice Last Message" },
      { "[_Search]nh", function() require("noice").cmd("history") end,                                desc = "Noice History" },
      { "[_Search]na", function() require("noice").cmd("all") end,                                    desc = "Noice All" },
      { "[_Search]nd", function() require("noice").cmd("dismiss") end,                                desc = "Dismiss All" },
      { "<c-f>",       function() if not require("noice.lsp").scroll(4) then return "<c-f>" end end,  silent = true,              expr = true,              desc = "Scroll forward",  mode = { "i", "n", "s" } },
      { "<c-b>",       function() if not require("noice.lsp").scroll(-4) then return "<c-b>" end end, silent = true,              expr = true,              desc = "Scroll backward", mode = { "i", "n", "s" } },
    },
  },

  {
    'laytan/tailwind-sorter.nvim',
    event = "VeryLazy",
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-lua/plenary.nvim' },
    build = 'cd formatter && npm ci && npm run build',
    config = true,
  },
  {
    "https://codeberg.org/andyg/leap.nvim",
    name = "leap.nvim",
    event = "VeryLazy",
    config = function()
      vim.keymap.set({ "n", "x", "o" }, "gl", function()
        local group = vim.api.nvim_create_augroup("LeapCenterOnce", { clear = false })

        vim.api.nvim_create_autocmd("CursorMoved", {
          group = group,
          once = true,
          callback = function()
            vim.schedule(function()
              if vim.api.nvim_win_is_valid(0) then
                vim.cmd.normal("zz")
              end
            end)
          end,
        })

        vim.api.nvim_feedkeys(vim.keycode("<Plug>(leap)"), "m", false)
      end, { desc = "Leap and center screen" })
      vim.keymap.set({ 'x', 'o' }, 'R', function()
        require('leap.treesitter').select {
          opts = require('leap.user').with_traversal_keys('R', 'r')
        }
      end)
      vim.keymap.set({ 'n' }, 'R', function()
        vim.cmd.normal("v");
        require('leap.treesitter').select {
          opts = require('leap.user').with_traversal_keys('R', 'r')
        }
      end)
      vim.keymap.set({ 'n', 'o' }, 'gs', function()
        require('leap.remote').action {
          -- Automatically enter Visual mode when coming from Normal.
          input = vim.fn.mode(true):match('o') and '' or 'v'
        }
      end)
    end,
  },
  {
    'mfussenegger/nvim-dap',
    event = "VeryLazy",
    dependencies = {
      'rcarriga/nvim-dap-ui',
      'nvim-neotest/nvim-nio',
      'theHamsta/nvim-dap-virtual-text',
      'jay-babu/mason-nvim-dap.nvim',
      'nvimtools/hydra.nvim',
    },
    config = function()
      local dap = require('dap')
      local dapui = require('dapui')

      require('mason-nvim-dap').setup({
        ensure_installed = { 'php' },
        automatic_installation = true,
        handlers = {},
      })

      local php_debug_adapter = vim.fn.stdpath('data') .. '/mason/bin/php-debug-adapter'
      if vim.fn.has('win32') == 1 then
        php_debug_adapter = php_debug_adapter .. '.cmd'
      end

      dap.adapters.php = {
        type = 'executable',
        command = php_debug_adapter,
      }

      local xdebug_port = 9003

      dap.configurations.php = {
        {
          name = 'Xdebug ',
          type = 'php',
          request = 'launch',
          port = xdebug_port,
          log = false,
        },
        {
          name = 'Xdebug ',
          type = 'php',
          request = 'launch',
          port = xdebug_port,
          pathMappings = function()
            local cwd = vim.fn.getcwd()
            if vim.fn.isdirectory(cwd .. '/src') == 1 then
              l.error({ ['/srv'] = cwd .. '/src' })
              return { ['/srv'] = cwd .. '/src' }
            end
            l.error({ ['/srv'] = cwd })
            return { ['/srv'] = cwd }
          end,
        },
        {
          name = 'Xdebug 󰖷',
          type = 'php',
          request = 'launch',
          port = xdebug_port,
          pathMappings = function()
            local remote = vim.fn.input('Path on the server: ', '/var/www/html', 'file')
            return { [remote] = '${workspaceFolder}' }
          end,
        },
      }

      dapui.setup({
        icons = { expanded = '', collapsed = '', current_frame = '' },
        layouts = {
          {
            position = 'left',
            size = 40,
            elements = {
              { id = 'scopes',      size = 0.4 },
              { id = 'breakpoints', size = 0.2 },
              { id = 'stacks',      size = 0.25 },
              { id = 'watches',     size = 0.15 },
            },
          },
          {
            position = 'top',
            size = 5,
            elements = {
              { id = 'repl',    size = 0.5 },
              { id = 'console', size = 0.5 },
            },
          },
        },
      })

      require('nvim-dap-virtual-text').setup({})

      local Hydra = require('hydra')

      local debug_hydra
      local resume_timer = nil

      local function cancel_scheduled_exit()
        if resume_timer then
          resume_timer:stop()
          resume_timer = nil
        end
      end

      local function exit_debug_hydra()
        cancel_scheduled_exit()
        debug_hydra.layer:exit()
      end

      local function schedule_exit_on_resume()
        cancel_scheduled_exit()
        resume_timer = vim.defer_fn(exit_debug_hydra, 300)
      end

      local function resumes(action)
        return function()
          action()
          schedule_exit_on_resume()
        end
      end

      local function endDebugSession()
        dapui.close()
        dap.terminate()
      end

      local debug_heads = {}
      local debug_hints = {}

      local function dhydramap(keys, func, desc, resume, exit)
        local key_list = type(keys) == 'table' and keys or { keys }
        local action = resume and resumes(func) or func

        for _, key in ipairs(key_list) do
          table.insert(debug_heads, { key, action, { exit = exit, desc = desc } })
          table.insert(debug_hints, { key, desc })
        end
      end
      local function dmap(keys, func, desc, opts)
        opts = opts or {}
        local mode = opts.mode or 'n'
        local key_list = type(keys) == 'table' and keys or { keys }

        for _, key in ipairs(key_list) do
          if type(key) == 'string' then
            vim.keymap.set(mode, '[_Debug]' .. key, func, { desc = desc })
          else
            l.warn('Invalid key for the dmap setup - ' .. desc)
          end
        end

        dhydramap(opts.hydraKeys or keys, func, opts.hydraHint or desc, opts.resumes, opts.exit)
      end

      local function debug_hint()
        local columns = 5
        local width = 0

        for _, hint in ipairs(debug_hints) do
          width = math.max(width, #hint[2])
        end

        local lines = {}

        for row_start = 1, #debug_hints, columns do
          local cells = {}

          for index = row_start, math.min(row_start + columns - 1, #debug_hints) do
            local hint = debug_hints[index]
            table.insert(cells, string.format('_%s_ %-' .. width .. 's', hint[1], hint[2]))
          end

          table.insert(lines, '  ' .. table.concat(cells, '  '))
        end

        return table.concat(lines, '\n') .. '\n'
      end

      dmap('c', dap.continue, '[c]ontinue or start a debug session', { hydraHint = 'continue', resumes = true })
      dmap('l', dap.run_last, 'run the [l]ast debug session again')
      dmap('b', dap.toggle_breakpoint, 'toggle a [b]reakpoint', { hydraHint = 'breakpoint' })
      dmap('B', function()
        dap.set_breakpoint(vim.fn.input('Breakpoint condition: '))
      end, 'set a conditional [B]reakpoint', { hydraHint = 'conditional' })
      dmap('L', function()
        dap.set_breakpoint(nil, nil, vim.fn.input('Log point message: '))
      end, 'set a [L]og point', { hydraHint = 'log point' })
      dmap('C', dap.clear_breakpoints, '[C]lear every breakpoint', { hydraHint = 'clear points' })
      dmap('i', dap.step_into, 'step [i]nto', { hydraHint = 'step into', resumes = true })
      dmap('n', dap.step_over, 'step over to the [n]ext line', { hydraHint = 'step over', resumes = true })
      dmap('o', dap.step_out, 'step [o]ut', { hydraHint = 'step out', resumes = true })
      dmap('r', dap.run_to_cursor, 'run to the cu[r]sor', { hydraHint = 'run to cursor', resumes = true })
      dmap('k', dap.up, 'go up the stack frames', { hydraKeys = 'K', hydraHint = 'frame up' })
      dmap('j', dap.down, 'go down the stack frames', { hydraKeys = 'J', hydraHint = 'frame down' })
      dmap('e', function()
        require('dapui').eval(nil, { enter = true })
      end, '[e]valuate the expression under the cursor', { mode = { 'n', 'v' }, hydraHint = 'evaluate' })
      dmap({ 't', 'x', 'q' }, endDebugSession, '[t]erminate the debug session', { hydraHint = 'terminate', exit = true })

      table.insert(debug_heads, { '<Esc>', nil, { exit = true, desc = 'exit' } })

      debug_hydra = Hydra({
        name = 'DEBUG',
        mode = 'n',
        body = '[_Debug]m',
        config = {
          color = 'pink',
          invoke_on_body = true,
          hint = {
            type = 'window',
            position = { 'bottom', 'left' },
            float_opts = { width = vim.o.columns },
          },
        },
        hint = debug_hint(),
        heads = debug_heads,
      })

      dap.listeners.after.event_stopped.debug_hydra = function()
        cancel_scheduled_exit()
        debug_hydra:activate()
      end
      dap.listeners.after.event_continued.debug_hydra = schedule_exit_on_resume
      dap.listeners.on_session.debug_hydra = function(_, new_session)
        if not new_session then
          exit_debug_hydra()
        end
      end

      vim.api.nvim_create_autocmd('VimResized', {
        callback = function()
          local hint = debug_hydra.hint
          if hint and hint.config and hint.config.float_opts then
            hint.config.float_opts.width = vim.o.columns
            hint.win_config = nil
          end
        end,
      })

      vim.api.nvim_create_autocmd('User', {
        pattern = 'DapProgressUpdate',
        callback = function()
          pcall(function() require('lualine').refresh() end)
        end,
      })

      dap.listeners.before.attach.dapui_config = function() dapui.open() end
      dap.listeners.before.launch.dapui_config = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
      dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

      vim.fn.sign_define('DapBreakpoint', { text = '●', texthl = 'DiagnosticError' })
      vim.fn.sign_define('DapBreakpointCondition', { text = '◆', texthl = 'DiagnosticWarn' })
      vim.fn.sign_define('DapBreakpointRejected', { text = '○', texthl = 'DiagnosticHint' })
      vim.fn.sign_define('DapLogPoint', { text = '◆', texthl = 'DiagnosticInfo' })
      vim.fn.sign_define('DapStopped', { text = '▶', texthl = 'DiagnosticOk', linehl = 'Visual' })
    end,
  },
}, {})

local e = require('pietietjie.nvim_env').setup({ logger = l })

-- ----------------------------------------------------
-- colorscheme
-- ----------------------------------------------------

vim.cmd 'colorscheme tokyonight-night'
vim.cmd 'highlight FloatShadow guibg=#24283b blend=none'
vim.cmd 'highlight FloatShadowThrough guibg=#24283b blend=none'
vim.cmd 'highlight Folded guifg=#7aa2f7 guibg=none'
vim.cmd 'highlight Todo guifg=#ffa500'
vim.cmd 'highlight SpellBad gui=underline guisp=#db4b4b'
vim.cmd 'highlight SpellCap gui=underline guisp=#e0af68'
vim.cmd 'highlight SpellLocal gui=underline guisp=#0db9d7'
vim.cmd 'highlight SpellRare gui=underline guisp=#1abc9c'
vim.cmd 'highlight DiagnosticUnderlineError gui=underline guisp=#db4b4b'
vim.cmd 'highlight DiagnosticUnderlineWarn gui=underline guisp=#e0af68'
vim.cmd 'highlight DiagnosticUnderlineInfo gui=underline guisp=#0db9d7'
vim.cmd 'highlight DiagnosticUnderlineHint gui=underline guisp=#1abc9c'
vim.cmd 'highlight BufferLineDevIconDefaultSelected ctermfg=66 guifg=#6d8086'
vim.cmd 'highlight BufferLineDevIconDefaultInactive ctermfg=66 guifg=#6d8086'
vim.cmd 'highlight BufferLineDevIconLuaSelected ctermfg=66 guifg=#6d8086'
vim.cmd 'highlight BufferLineDevIconLuaInactive ctermfg=66 guifg=#6d8086'

-- ----------------------------------------------------
-- utility functions
-- ----------------------------------------------------
local function open_qf_buffers()
  local qflist = vim.fn.getqflist()

  if #qflist == 0 then
    l.warn("Quickfix list is empty")
    return
  end

  local opened_count = 0
  local buffers_opened = {}
  local first_openened_buffer = nil

  for _, entry in ipairs(qflist) do
    if entry.bufnr and entry.bufnr > 0 then
      -- Check if buffer is already loaded
      if not vim.api.nvim_buf_is_loaded(entry.bufnr) then
        -- Load the buffer
        vim.bo[entry.bufnr].buflisted = true;
        vim.fn.bufload(entry.bufnr)
        opened_count = opened_count + 1
        table.insert(buffers_opened, vim.api.nvim_buf_get_name(entry.bufnr))
        if first_openened_buffer == nil then
          first_openened_buffer = entry.bufnr;
        end
      end
    elseif entry.filename and entry.filename ~= "" then
      -- Handle case where bufnr might not be set but filename exists
      local bufnr = vim.fn.bufnr(entry.filename)
      if bufnr == -1 then
        -- Create new buffer for the file
        bufnr = vim.fn.bufnr(entry.filename, true)
        vim.fn.bufload(bufnr)
        opened_count = opened_count + 1
        table.insert(buffers_opened, entry.filename)
      elseif not vim.api.nvim_buf_is_loaded(bufnr) then
        -- Load existing buffer
        vim.fn.bufload(bufnr)
        opened_count = opened_count + 1
        table.insert(buffers_opened, entry.filename)
      end
    end
  end

  if opened_count > 0 then
    l.info(string.format("Opened %d buffer(s) from quickfix list", opened_count))
    -- Optionally print the list of opened buffers
    if #buffers_opened > 0 then
      l.info("Opened buffers:")
      for _, buf in ipairs(buffers_opened) do
        l.info("  " .. vim.fn.fnamemodify(buf, ":~:."))
      end
    end
    if first_openened_buffer ~= nil then
      vim.api.nvim_set_current_buf(first_openened_buffer);
    end
    vim.cmd('cclose')
  else
    l.info("All quickfix buffers are already open")
  end
end

local previousTelescopeMenuAction = nil;
local previousTelescopeMenuShowHistory = true;
local function telescope_menu_bind_n_and_v_mode(bindingInputVim, bindingAction, opt, dontShowPreviousHistory)
  vim.keymap.set(
    'n',
    bindingInputVim,
    function()
      previousTelescopeMenuAction = bindingAction;
      previousTelescopeMenuShowHistory = not dontShowPreviousHistory
      bindingAction();
    end,
    opt
  );
  vim.keymap.set(
    'v',
    bindingInputVim,
    function()
      previousTelescopeMenuAction = bindingAction;
      previousTelescopeMenuShowHistory = not dontShowPreviousHistory
      bindingAction(get_visual_selection());
    end,
    opt
  );
end

-- ----------------------------------------------------
-- Key Bindings/Shortcuts/Keybinds
-- ----------------------------------------------------
-- Group prefix mappings (remap=true so the string is fed back as keystrokes)
vim.keymap.set({ 'n', 'v' }, '<leader>s', '[_Search]', { remap = true })
vim.keymap.set({ 'n', 'v' }, '<leader>g', '[_Git]', { remap = true })
vim.keymap.set('n', '<leader>h', '[_Hunk]', { remap = true })
vim.keymap.set({ 'n', 'v' }, '<leader>r', '[_Refactor]', { remap = true })
vim.keymap.set({ 'n', 'v' }, '<leader>y', '[_Yank]', { remap = true })
vim.keymap.set({ 'n', 'v' }, '<leader>b', '[_Debug]', { remap = true })

-- treesitter repeat that overrides the ;,fFtT
local treesitter_repeat = require('nvim-treesitter-textobjects.repeatable_move')
-- center cursor (zz) after the move, but only in normal mode (zz in
-- operator-pending/visual would break the pending operator/selection)
vim.keymap.set({ 'n', 'x', 'o' }, ';', zz(treesitter_repeat.repeat_last_move),
  { desc = 'Repeat last Treesitter move' })
vim.keymap.set({ 'n', 'x', 'o' }, ',', zz(treesitter_repeat.repeat_last_move_opposite),
  { desc = 'Repeat last Treesitter move opposite' })
vim.keymap.set({ 'n', 'x', 'o' }, 'f', treesitter_repeat.builtin_f_expr,
  { expr = true, desc = 'Treesitter find char forward' })
vim.keymap.set({ 'n', 'x', 'o' }, 'F', treesitter_repeat.builtin_F_expr,
  { expr = true, desc = 'Treesitter find char backward' })
vim.keymap.set({ 'n', 'x', 'o' }, 't', treesitter_repeat.builtin_t_expr,
  { expr = true, desc = 'Treesitter to char forward' })
vim.keymap.set({ 'n', 'x', 'o' }, 'T', treesitter_repeat.builtin_T_expr,
  { expr = true, desc = 'Treesitter to char backward' })
local make_repeatable_move_pair = function(forward_move_fn, backward_move_fn)
  local general_repeatable_move_fn = treesitter_repeat.make_repeatable_move(
    function(opts, ...)
      if opts.forward then
        forward_move_fn(...)
      else
        backward_move_fn(...)
      end
    end
  )

  local repeatable_forward_move_fn = function(...)
    general_repeatable_move_fn({ forward = true }, ...);
  end

  local repeatable_backward_move_fn = function(...)
    general_repeatable_move_fn({ forward = false }, ...);
  end

  return repeatable_forward_move_fn, repeatable_backward_move_fn
end

local next_fold, prev_fold = make_repeatable_move_pair(
  function() vim.cmd.normal(string.format("%dzj", vim.v.count1)) end,
  function() vim.cmd.normal(string.format("%dzk", vim.v.count1)) end
)
vim.keymap.set('n', '[z', prev_fold, { desc = 'Go to previous fold' })
vim.keymap.set('n', ']z', next_fold, { desc = 'Go to next fold' })

vim.keymap.set('n', 'n', 'nzzzv', { desc = 'Next search result, centered' })
vim.keymap.set('n', 'N', 'Nzzzv', { desc = 'Previous search result, centered' })

vim.keymap.set('c', '<CR>', function()
  local cmdtype = vim.fn.getcmdtype()
  if cmdtype == '/' or cmdtype == '?' then
    return '<CR>zzzv'
  end
  return '<CR>'
end, { expr = true, desc = 'Center after search' })

function _G.create_fold_centered()
  vim.cmd("'[,']fold")
  vim.cmd('normal! zz')
end

vim.keymap.set('n', 'zf', function()
  vim.o.operatorfunc = 'v:lua.create_fold_centered'
  return 'g@'
end, { expr = true, desc = 'Create fold, centered' })

vim.keymap.set('x', 'zf', 'zfzz', { desc = 'Create fold, centered' })

local next_diagnostic, prev_diagnostic = make_repeatable_move_pair(
  function() vim.diagnostic.jump({ count = vim.v.count1, float = true }) end,
  function() vim.diagnostic.jump({ count = vim.v.count1 * -1, float = true }) end
)
vim.keymap.set('n', '[d', prev_diagnostic, { desc = 'Go to previous diagnostic message' })
vim.keymap.set('n', ']d', next_diagnostic, { desc = 'Go to next diagnostic message' })

local next_buffer, prev_buffer = make_repeatable_move_pair(
  function() vim.cmd(string.format("%dbnext", vim.v.count1)) end,
  function() vim.cmd(string.format("%dbprevious", vim.v.count1)) end
)
local last_buffer, first_buffer = make_repeatable_move_pair(
  function() vim.cmd('blast') end,
  function() vim.cmd('bfirst') end
)
vim.keymap.set('n', ']B', last_buffer, { desc = 'Last buffer' })
vim.keymap.set('n', '[B', first_buffer, { desc = 'First buffer' })
vim.keymap.set('n', ']b', next_buffer, { desc = 'Next buffer' })
vim.keymap.set('n', '[b', prev_buffer, { desc = 'Previous buffer' })

local next_qf, prev_qf = make_repeatable_move_pair(
  function() vim.cmd(string.format('%dcnext', vim.v.count1)) end,
  function() vim.cmd(string.format('%dcprevious', vim.v.count1)) end
)
local last_qf, first_qf = make_repeatable_move_pair(
  function() vim.cmd('clast') end,
  function() vim.cmd('cfirst') end
)
vim.keymap.set('n', ']Q', last_qf, { desc = 'Last quickfix' })
vim.keymap.set('n', '[Q', first_qf, { desc = 'First quickfix' })
vim.keymap.set('n', ']q', next_qf, { desc = 'Next quickfix' })
vim.keymap.set('n', '[q', prev_qf, { desc = 'Previous quickfix' })

local next_loc, prev_loc = make_repeatable_move_pair(
  function() vim.cmd(string.format('%dlnext', vim.v.count1)) end,
  function() vim.cmd(string.format('%dlprevious', vim.v.count1)) end
)
local last_loc_list, first_loc_list = make_repeatable_move_pair(
  function() vim.cmd('llast') end,
  function() vim.cmd('lfirst') end
)
vim.keymap.set('n', ']L', last_loc_list, { desc = 'Last location list' })
vim.keymap.set('n', '[L', first_loc_list, { desc = 'First location list' })
vim.keymap.set('n', ']l', next_loc, { desc = 'Next location list' })
vim.keymap.set('n', '[l', prev_loc, { desc = 'Previous location list' })

local next_arg, prev_arg = make_repeatable_move_pair(
  function() vim.cmd(string.format('%dnext', vim.v.count1)) end,
  function() vim.cmd(string.format('%dprevious', vim.v.count1)) end
)
vim.keymap.set('n', ']a', next_arg, { desc = 'Next argument' })
vim.keymap.set('n', '[a', prev_arg, { desc = 'Previous argument' })

local next_tag, prev_tag = make_repeatable_move_pair(
  function() vim.cmd(string.format('%dtnext', vim.v.count1)) end,
  function() vim.cmd(string.format('%dtprevious', vim.v.count1)) end
)
vim.keymap.set('n', ']t', next_tag, { desc = 'Next tag' })
vim.keymap.set('n', '[t', prev_tag, { desc = 'Previous tag' })

local next_hunk, prev_hunk = make_repeatable_move_pair(
  function()
    require('gitsigns').nav_hunk('next',
      { wrap = true, foldopen = true, navigation_message = true, greedy = false, count = vim.v.count1, target = 'all' })
  end,
  function()
    require('gitsigns').nav_hunk('prev',
      { wrap = true, foldopen = true, navigation_message = true, greedy = false, count = vim.v.count1, target = 'all' })
  end
)
vim.keymap.set('n', '[h', prev_hunk, { desc = 'Previous git hunk' })
vim.keymap.set('n', ']h', next_hunk, { desc = 'Next git hunk' })

local next_spell, prev_spell = make_repeatable_move_pair(
  function() vim.cmd.normal({ string.format('%d]s', vim.v.count1), bang = true }) end,
  function() vim.cmd.normal({ string.format('%d[s', vim.v.count1), bang = true }) end
)
vim.keymap.set('n', ']s', next_spell, { desc = 'Next misspelling' })
vim.keymap.set('n', '[s', prev_spell, { desc = 'Previous misspelling' })

-- vim.keymap.'set'({'n', 'v'}, 's', '"_s')
vim.keymap.set('n', 'k', "v:count == 0 ? 'gkzz' : 'kzz'", { expr = true })
vim.keymap.set('n', 'j', "v:count == 0 ? 'gjzz' : 'jzz'", { expr = true })
-- Center cursor after vertical movements
vim.keymap.set('v', 'j', 'jzz')
vim.keymap.set('v', 'k', 'kzz')
vim.keymap.set({ 'n', 'v' }, '<C-i>', '<C-i>zz')
vim.keymap.set({ 'n', 'v' }, '<C-o>', '<C-o>zz')
vim.keymap.set({ 'n', 'v' }, '<C-d>', '<C-d>zz')
vim.keymap.set({ 'n', 'v' }, '<C-u>', '<C-u>zz')
vim.keymap.set({ 'n', 'v' }, '<C-f>', '<C-f>zz')
vim.keymap.set({ 'n', 'v' }, '<C-b>', '<C-b>zz')
vim.keymap.set({ 'n', 'v' }, 'n', 'nzzzv')
vim.keymap.set({ 'n', 'v' }, 'N', 'Nzzzv')
vim.keymap.set({ 'n', 'v' }, 'G', 'Gzz')
vim.keymap.set({ 'n', 'v' }, 'gg', 'ggzz')
vim.keymap.set({ 'n', 'v' }, '{', '{zz')
vim.keymap.set({ 'n', 'v' }, '}', '}zz')
vim.keymap.set({ 'n', 'v' }, '%', '%zz')
vim.keymap.set('v', 'o', 'ozz')
-- vim.keymap.set('i', 'jj', '<Esc>')
-- Easy insertion of a trailing ; or , from insert mode
vim.keymap.set('i', ';;', '<Esc>A;<Esc>')
vim.keymap.set('i', ',,', '<Esc>A,<Esc>')
-- Re-select visual selection after indenting
vim.keymap.set('v', '<', '<gv')
vim.keymap.set('v', '>', '>gv')
-- Maintain the cursor position when yanking a visual selection @see http://ddrscott.github.io/blog/2016/yank-without-jank/
vim.keymap.set('v', 'y', 'myy`y')
vim.keymap.set('v', 'Y', 'myY`y')
-- System paste command
vim.keymap.set('i', '<C-v>', '<Esc>"+p', { desc = 'Paste from system clipboard' })
-- make that space can be used as a leader key
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })
vim.keymap.set({ 'n', 'v' }, '<Enter>', '<Nop>', { silent = true })
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'qf',
  callback = function()
    vim.keymap.set('n', '<CR>', '<CR>', { buffer = true, silent = true })
  end,
})
-- made that capital c & d work as usual when prefaced with c or d
vim.keymap.set("n", "dD", "D")
vim.keymap.set("n", "cC", "C")
-- Diagnostic keymaps
vim.keymap.set('n', '<leader>e', vim.diagnostic.open_float, { desc = 'Open floating diagnostic message' })
vim.keymap.set('n', '<leader>qd', vim.diagnostic.setloclist, { desc = 'Open diagnostics list' })
vim.keymap.set('n', '<leader>qa', open_qf_buffers, { desc = 'Open all buffers from quickfix list', silent = true })
-- netrw keymap
vim.keymap.set('n', '<leader>-', function() vim.cmd('Explore .') end, { desc = 'Open Netrw in the project root' })
-- useless binding for useless plugin
vim.keymap.set("n", "<leader>fml", "<cmd>CellularAutomaton make_it_rain<CR>")
-- keybinding/keymaps that use the leader key
vim.keymap.set("n", "<leader>=", vim.lsp.buf.format, { desc = "Formats the entire buffer using the LSP's formatter" })
vim.keymap.set("n", "<leader>_", "1z=", { desc = "Set the spelling error to the first correct option" })

-- Yank keymaps
vim.keymap.set({ 'n' }, '[_Yank]', '"+y', { desc = '[y]anks into system clipboard' })
vim.keymap.set({ 'v' }, '[_Yank]y', '"+y', { desc = '[y]anks into system clipboard' })
vim.keymap.set({ 'n', 'v' }, '<leader>Y', '"+y$',
  { desc = '[Y]anks into system clipboard from the cursor until the end of the line' })
vim.keymap.set({ "n", "v" }, '[_Yank]m', function()
  local content = '';
  local path_suffix = '';
  if is_visual() then
    local startLine = vim.fn.line("'<")
    local endLine = vim.fn.line("'>")
    if startLine ~= 0 and endLine ~= 0 then
      path_suffix = ':' .. startLine .. ' - ' .. endLine
    end
    content = get_visual_selection()
  else
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    content = table.concat(lines, '\n')
  end
  if not content then
    l.info('nothing selected')
    return;
  end
  local wrapped = '`' ..
      vim.fn.expand('%:.') .. path_suffix .. '`:\n```' .. vim.bo.filetype .. '\n' .. content .. '\n```'
  vim.fn.setreg('+', wrapped)
  if is_visual() then
    l.info('Selection yanked to clipboard with markdown code block')
  else
    l.info('File yanked to clipboard with markdown code block')
  end
end, { desc = '[Y]ank [F]ile all with [M]arkdown code block to clipboard' })
vim.keymap.set('n', '[_Yank]n', function()
  vim.fn.setreg('+', vim.fn.expand('%:.'))
  l.info('Relative file path yanked to clipboard')
end, { desc = 'Copy/[Y]ank current buffer\'s file [N]ame' })
vim.keymap.set('n', '[_Yank]p', function()
  vim.fn.setreg('+', vim.fn.expand('%:p'))
  l.info('Absolute file path yanked to clipboard')
end, { desc = 'Copy/[Y]ank current buffer\'s file [P]ath' })
vim.keymap.set({ 'n', 'v' }, '<leader>c', '"_c', { desc = '[c]hange without copying' })
vim.keymap.set({ 'n', 'v' }, '<leader>d', '"_d', { desc = '[d]elete without copying' })
vim.keymap.set({ 'n', 'v' }, '<leader>D', '"_d$', { desc = '[D]elete without copying until the end of the line' })
vim.keymap.set({ 'n', 'v' }, '<leader>C', '"_c$', { desc = '[C]hange without copying until the end of the line' })
vim.keymap.set('v', '<leader>p', '"_c<C-r>"<ESC>', { desc = '[P]astes over without copying' })

-- misc
vim.keymap.set("n", "[_Refactor]p", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = '[r]e[p]lace' })

vim.keymap.set({ 'n', 'v' }, 'x', '"_x')

vim.keymap.set({ 'n', 'v' }, 'q:', ':',
  { desc = 'Goes into command mode when accedently mashing q before the colon when trying to :q' })
vim.keymap.set({ 'n', 'v' }, '<leader>v', '<c-v>', { desc = 'Goes into [v]isual [b]lock mode' })
vim.keymap.set('n', '<leader>o', 'moo<Esc>`o', { desc = '[⬇] empty new line' })
vim.keymap.set('n', '<leader>O', 'moO<Esc>`o', { desc = '[⬆] empty new line' })
vim.keymap.set(
  { 'n', 'v' },
  '<leader>.',
  function()
    pcall(
      function()
        local count = vim.v.count
        if count == 0 then count = 1 end
        for _ = 1, count do
          vim.cmd.normal('n')
          vim.cmd.normal('.')
        end
      end
    )
  end,
  {
    noremap = true,
    silent = true,
    desc =
    '[→] Finds next and does the repeats the previous action. (For using with counts.)'
  }
)
vim.keymap.set('v', '<leader>j', 'joko', { desc = 'Move the selection both up and down' })
vim.keymap.set('v', '<leader>k', 'kojo', { desc = 'Move the selection both up and down' })
vim.keymap.set('v', '<leader>h', 'holo', { desc = 'Move the selection both left and right' })
vim.keymap.set('v', '<leader>l', 'loho', { desc = 'Move the selection both left and right' })
-- When text is wrapped, move by terminal rows, not lines, unless a count is provided
-- Fold related mappings
vim.keymap.set('n', '<leader>z', 'zfai', { desc = 'Fold Current Indentation', remap = true })
vim.keymap.set({ 'n', 'v' }, '<leader>az', function()
  local bufnr = vim.api.nvim_get_current_buf()
  local visualMode = is_visual()

  local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
  if not ok or not parser then
    l.warn('<leader>az: No treesitter parser available for this filetype')
    return
  end

  vim.wo.foldmethod = 'manual'

  local root = parser:parse()[1]:root()
  local startLine = 0
  local endLine = 0 --[[ make that this defaults to the last line ]]

  if visualMode then
    endLine = vim.fn.line("'>")
    startLine = vim.fn.line("'<")
    -- vim.cmd.normal("'<,'>zD")
    startLine = vim.fn.line("v") - 1
    endLine = vim.fn.line(".") - 1
    if startLine > endLine then
      startLine, endLine = endLine, startLine
    end
  else
    local startRow, _, endRow, _ = root:range()
    startLine = startRow
    endLine = endRow
    vim.cmd.normal('mz')
    vim.cmd.normal('zE')
  end


  -- Node types to fold. The multiline check (end_row > start_row) filters out single-line comments that share a type with block comments.
  local fold_types = {
    -- Functions / methods
    function_definition       = true,
    function_declaration      = true,
    method_definition         = true,
    method_declaration        = true,
    local_function            = true, -- Lua
    function_item             = true, -- Rust
    -- Block / doc comments
    comment                   = true,
    block_comment             = true,
    doc_comment               = true,
    multiline_comment         = true,
    -- Multi-line strings
    string                    = true,
    heredoc                   = true, -- PHP heredoc (<<<SQL ... SQL;)
    nowdoc                    = true, -- PHP nowdoc (<<<'SQL' ... SQL;)
    encapsed_string           = true, -- PHP double-quoted
    template_literal          = true, -- JS/TS template strings
    -- Arrays / lists / tables
    array                     = true, -- PHP, JSON, JS/TS
    array_creation_expression = true, -- PHP
    table_constructor         = true, -- Lua
    list                      = true, -- Python, YAML
    tuple                     = true, -- Python
    dictionary                = true, -- Python
  }

  local folds = {}

  local function walk(node, start_line, end_line)
    local ntype = node:type()
    local startRow, _, endRow, _ = node:range()

    -- Only process nodes that are within or overlap the selection
    if startRow >= start_line and endRow <= end_line then
      if fold_types[ntype] and endRow > startRow then
        table.insert(folds, { startRow + 1, endRow + 1 })
      end

      for child in node:iter_children() do
        walk(child, start_line, end_line)
      end
    end
  end

  walk(root, startLine, endLine)

  for _, fold in ipairs(folds) do
    vim.cmd(string.format('%d,%dfold', fold[1], fold[2]))
  end

  if visualMode then
    vim.cmd.normal("zz")
    l.info("Folded the selection")
  else
    vim.cmd.normal("`z")
    vim.cmd.normal("zz")
    l.info("Folded the file")
  end
end
, { desc = 'Fold [a]ll functions and block comments' })
-- Open the current file in the default program (on Mac this should just be just `open`)
vim.keymap.set('n', '<leader>x', ':!xdg-open %<cr><cr>', { desc = 'E[x]ecute the current file' })
vim.keymap.set('n', '<leader>X', '<cmd>!chmod +x %<CR>', { silent = true, desc = 'Make the current file e[X]ecutable' })

-- text object keymaps/bindings
vim.keymap.set({ 'o', 'x' }, 'ih', require('gitsigns').select_hunk)
vim.keymap.set({ 'o', 'x' }, 'ah', require('gitsigns').select_hunk)

require('pietietjie.quotes').setup()

-- Gitsigns can get out of sync when commits/stages happen outside of nvim
-- (e.g. git CLI in another tmux pane), refresh the signs when nvim regains focus
-- or when leaving a terminal buffer
vim.api.nvim_create_autocmd({ 'FocusGained', 'TermLeave' }, {
  group = vim.api.nvim_create_augroup('GitsignsRefresh', { clear = true }),
  callback = function()
    require('gitsigns').refresh()
  end,
})

-- [[ Highlight on yank ]]
-- See `:help vim.highlight.on_yank()`
local highlight_group = vim.api.nvim_create_augroup('YankHighlight', { clear = true })
vim.api.nvim_create_autocmd('TextYankPost', {
  callback = function()
    vim.hl.on_yank()
  end,
  group = highlight_group,
  pattern = '*',
})
-- [[ disable text width on git commit ]]
vim.api.nvim_create_augroup("gitcommit", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
  pattern = "gitcommit",
  callback = function()
    vim.opt_local.textwidth = 0
  end,
  group = "gitcommit",
})

-- [[ Configure Telescope ]]
local telescopeActions = require("telescope.actions")
local previousHistoryAndChangeToNormalMode = function(prompt_bufnr)
  telescopeActions.cycle_history_prev(prompt_bufnr);
  local keys = vim.api.nvim_replace_termcodes('<ESC>', true, false, true)
  -- 'm' is the mode, you can find on the feedkeys docs, but your case is
  -- 'm', I think
  vim.api.nvim_feedkeys(keys, 'm', false)
end
local nextHistoryAndChangeToNormalMode = function(prompt_bufnr)
  telescopeActions.cycle_history_next(prompt_bufnr);
  local keys = vim.api.nvim_replace_termcodes('<ESC>', true, false, true)
  -- 'm' is the mode, you can find on the feedkeys docs, but your case is
  -- 'm', I think
  vim.api.nvim_feedkeys(keys, 'm', false)
end
local select_one_or_multi = function(prompt_bufnr)
  local picker = require('telescope.actions.state').get_current_picker(prompt_bufnr)
  local multi = picker:get_multi_selection()
  if not vim.tbl_isempty(multi) then
    telescopeActions.send_selected_to_qflist(prompt_bufnr)
    telescopeActions.open_qflist(prompt_bufnr)
  else
    require('telescope.actions').select_default(prompt_bufnr)
  end
end
local telescopeActionsLiveGrepArgs = require("telescope-live-grep-args.actions")

-- TODO remove in the future because this is a bug that should be fixed by a later release
local telescopeAsyncJob = require('telescope.async_job')
local telescopeBasePipe = telescopeAsyncJob.LinesPipe.super
local telescopeBasePipeNew = telescopeBasePipe.new
telescopeBasePipe.new = function(self, ...)
  telescopeBasePipeNew(self, ...)
  local send_eof = self.eof_tx
  local eof_sent = false
  self.eof_tx = function(...)
    if eof_sent then
      return
    end
    eof_sent = true
    send_eof(...)
  end
end

require('telescope').setup {
  defaults = {
    preview = {
      filetype_hook = function(filepath, bufnr, opts)
        local putils = require("telescope.previewers.utils")
        local function is_minified_file(path, buf)
          if path:match("%.min%.js$") or path:match("%.min%.css$") or
              path:match("%.min%.html$") or path:match("-min%.") then
            return true
          end
          local filename = vim.fn.fnamemodify(path, ":t")
          if filename:match("bundle") or filename:match("vendor") or
              filename:match("dist") or filename:match("build") then
            return true
          end
          local stat = vim.uv.fs_stat(path)
          if stat and stat.size > 1024 * 1024 then -- 1MB
            return true
          end
          local lines = vim.api.nvim_buf_get_lines(buf, 0, 5, false)
          for _, line in ipairs(lines) do
            -- If any line is extremely long (typical of minified files)
            if #line > 500 then
              return true
            end
          end
          return false
        end
        if is_minified_file(filepath, bufnr) then
          putils.set_preview_message(
            bufnr,
            opts.winid,
            "Preview disabled for minified/bundled files"
          )
          return false
        end
        return true
      end,
    },
    history = {
      path = '~/.local/share/nvim/databases/telescope_history.sqlite3',
      limit = 100,
    },
    prompt_prefix = '',
    multi_icon = '> ',
    selection_caret = '> ',
    file_ignore_patterns = {
      "node_modules/",
      ".git/",
      ".vscode/",
    },
    mappings = {
      n = {
        q = telescopeActions.close,
        ["-"] = telescopeActions.close,
        ["<C-Down>"] = telescopeActions.cycle_history_next,
        ["<C-Up>"] = telescopeActions.cycle_history_prev,
        ["<C-p>"] = telescopeActions.cycle_history_prev,
        ["<C-j>"] = telescopeActions.cycle_history_next,
        ["<C-k>"] = telescopeActions.cycle_history_prev,
        ["<C-s>"] = telescopeActions.to_fuzzy_refine,
        ["V"] = function(prompt_bufnr)
          telescopeActions.toggle_selection(prompt_bufnr);
          vim.cmd.normal('k');
        end,
        ["<C-a>"] = telescopeActions.toggle_all,
        ["<C-x>"] = telescopeActions.delete_buffer,
        ['<CR>'] = select_one_or_multi,
      },
      i = {
        ['<CR>'] = select_one_or_multi,
        ['<C-u>'] = false,
        ['<C-d>'] = false,
        ["<C-p>"] = previousHistoryAndChangeToNormalMode,
        ["<C-Down>"] = nextHistoryAndChangeToNormalMode,
        ["<C-Up>"] = previousHistoryAndChangeToNormalMode,
        ["<C-j>"] = nextHistoryAndChangeToNormalMode,
        ["<C-k>"] = previousHistoryAndChangeToNormalMode,
        ["<C-s>"] = telescopeActions.to_fuzzy_refine,
        ["<C-a>"] = telescopeActions.toggle_all,
        ["<C-x>"] = telescopeActions.delete_buffer,
      },
    },
  },
  extensions = {
    live_grep_args = {
      auto_quoting = true, -- enable/disable auto-quoting
      -- define mappings, e.g.
      mappings = {         -- extend mappings
        i = {
          ["<C-i>"] = telescopeActionsLiveGrepArgs.quote_prompt({ postfix = " --iglob " }),
        },
      },
      -- ... also accepts theme settings, for example:
      -- theme = "dropdown", -- use dropdown theme
      -- theme = { }, -- use own theme spec
      -- layout_config = { mirror=true }, -- mirror preview pane
    },
    undo = {
      side_by_side = true,
      layout_strategy = "vertical",
      layout_config = {
        preview_height = 0.5,
      },
      mappings = {
        i = {
          ["<CR>"] = require("telescope-undo.actions").restore,
          ["<C-r>"] = require("telescope-undo.actions").yank_deletions,
          ["<C-y>"] = require("telescope-undo.actions").yank_additions,
        },
        n = {
          ["<CR>"] = require("telescope-undo.actions").restore,
          ["r"] = require("telescope-undo.actions").yank_deletions,
          ["y"] = require("telescope-undo.actions").yank_additions,
        },
      },
    },
  }
}
vim.api.nvim_create_autocmd("User", {
  pattern = "TelescopePreviewerLoaded",
  callback = function()
    vim.wo.wrap = true
    vim.wo.number = true
  end,
})

-- Enable telescope fzf native, if installed
pcall(require('telescope').load_extension, 'fzf')
-- Enable telescope smart history, if installed
pcall(require('telescope').load_extension, 'smart_history')
-- Enable telescope live grep args, if installed
pcall(require('telescope').load_extension, 'live_grep_args')
-- Enable telescope undo, if installed
pcall(require('telescope').load_extension, 'undo')

-- Make :q close telescope without save prompts.
local centered_bufs = {}
vim.api.nvim_create_autocmd("BufWinEnter", {
  callback = function(args)
    if centered_bufs[args.buf] then
      return
    end
    centered_bufs[args.buf] = true
    vim.cmd.normal('zz')
  end,
})

vim.api.nvim_create_autocmd("BufDelete", {
  callback = function(args)
    centered_bufs[args.buf] = nil
  end,
})

vim.api.nvim_create_autocmd("QuitPre", {
  callback = function()
    local ft = vim.bo.filetype
    if ft == "TelescopePrompt" or ft == "TelescopeResults" or ft == "TelescopePreview" then
      vim.bo.modified = false
    end
  end,
})

vim.keymap.set(
  'n',
  '<C-p>',
  function()
    if (previousTelescopeMenuAction == nil) then
      return;
    end
    previousTelescopeMenuAction();
    if (previousTelescopeMenuShowHistory) then
      local keys = vim.api.nvim_replace_termcodes('<C-p>', true, false, true)
      -- 'm' is the mode, you can find on the feedkeys docs, but your case is
      -- 'm', I think
      vim.api.nvim_feedkeys(keys, 'm', false)
    end
  end
)
-- See `:help telescope.builtin`
telescope_menu_bind_n_and_v_mode(
  '[_Search]f',
  function(defaultText)
    require('telescope.builtin').find_files { default_text = defaultText, initial_mode = defaultText and "normal" or "insert", hidden = true }
  end,
  { desc = '[s]earch [f]iles' }
)
telescope_menu_bind_n_and_v_mode(
  '[_Search]g',
  function(defaultText)
    if defaultText then
      defaultText = defaultText:gsub("[%-%.%*%[%]%^%$%\\%+%?%(%)%{%}%|]", "\\%1");
    end
    require('telescope').extensions.live_grep_args.live_grep_args({
      default_text = defaultText,
      initial_mode = defaultText and "normal" or "insert",
    })
  end, { desc = '[s]earch by [g]rep args' }
)
telescope_menu_bind_n_and_v_mode(
  '<leader>?',
  function(defaultText)
    require('telescope.builtin').oldfiles({ default_text = defaultText, initial_mode = "normal" })
  end,
  { desc = '[?] Find recently opened files' }, true
)
telescope_menu_bind_n_and_v_mode(
  '<leader><cr>',
  function(defaultText)
    local current_buf = vim.api.nvim_get_current_buf()
    local bufnrs = vim.tbl_filter(function(b) return vim.fn.buflisted(b) == 1 end, vim.api.nvim_list_bufs())
    local bufferOffset = 0
    for index, buffer in ipairs(bufnrs) do
      if buffer == current_buf then
        bufferOffset = index - 1; break
      end
    end
    require('telescope.builtin').buffers({
      default_text = defaultText,
      show_all_buffers = true,
      initial_mode = "normal",
      attach_mappings = function()
        if bufferOffset > 0 then
          vim.schedule(function()
            vim.api.nvim_feedkeys(bufferOffset .. 'k', 't', false)
          end)
        end
        return true
      end
    })
  end,
  { desc = 'Find existing buffers' }, true
)
telescope_menu_bind_n_and_v_mode(
  '<leader>/',
  function(defaultText)
    require('telescope.builtin').current_buffer_fuzzy_find(require('telescope.themes').get_dropdown({
      default_text =
          defaultText,
      initial_mode = defaultText and "normal" or "insert",
      winblend = 10,
      previewer = false,
    }))
  end,
  { desc = '[/] Fuzzily search in current buffer' }, true
)
telescope_menu_bind_n_and_v_mode(
  '[_Git]s',
  function(defaultText)
    require('telescope.builtin').git_status({ default_text = defaultText, initial_mode = "normal" })
  end,
  { desc = 'Search current [g]it [s]tatus' }, true
)
local function git_log_opts(opts, args)
  local entry_display = require('telescope.pickers.entry_display')
  local make_entry = require('telescope.make_entry')
  local displayer = entry_display.create({
    separator = ' ',
    items = {
      { width = 8 },
      { width = 10 },
      { width = 7 },
      { remaining = true },
    },
  })
  opts.git_command =
      vim.list_extend({ 'git', 'log', '--pretty=tformat:%h%x09%ad%x09%an%x09%s', '--date=short' }, args)
  opts.entry_maker = function(line)
    if line == '' then
      return nil
    end
    local sha, date, author, msg = line:match('([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)')
    if not sha then
      return nil
    end
    if msg == '' then
      msg = '<empty commit message>'
    end
    return make_entry.set_default_entry_mt({
      value = sha,
      ordinal = table.concat({ sha, date, author, msg }, ' '),
      msg = msg,
      display = function(entry)
        return displayer({
          { entry.value, 'TelescopeResultsIdentifier' },
          { date,        'TelescopeResultsNumber' },
          { author,      'TelescopeResultsVariable' },
          msg,
        })
      end,
      current_file = opts.current_file,
    }, opts)
  end
  return opts
end
telescope_menu_bind_n_and_v_mode(
  '[_Git]c',
  function(defaultText)
    require('telescope.builtin').git_commits(git_log_opts(
      { default_text = defaultText, initial_mode = "normal" },
      { '--', '.' }
    ))
  end,
  { desc = 'Search [g]it [c]ommits' }, true
)
telescope_menu_bind_n_and_v_mode(
  '[_Git]f',
  function(defaultText)
    require('telescope.builtin').git_bcommits(git_log_opts(
      { default_text = defaultText, initial_mode = "normal", use_file_path = true },
      { '--follow' }
    ))
  end,
  { desc = 'Search [g]it commits for current [f]ile' }, true
)
telescope_menu_bind_n_and_v_mode(
  '[_Git]t',
  function(defaultText)
    require('telescope.builtin').git_stash({ default_text = defaultText, initial_mode = "normal" })
  end,
  { desc = 'Search the [g]it s[t]ash' }, true
)
telescope_menu_bind_n_and_v_mode(
  '[_Search]d',
  function(defaultText)
    require('telescope.builtin').diagnostics({
      default_text = defaultText,
      initial_mode = "normal"
    })
  end,
  { desc = '[s]earch [d]iagnostics' }, true
)
telescope_menu_bind_n_and_v_mode(
  '[_Search]k',
  function(defaultText)
    require('telescope.builtin').keymaps({
      default_text = defaultText,
      initial_mode = defaultText and "normal" or
          "insert"
    })
  end,
  { desc = '[s]earch Binding/[k]eymaps' }
)
telescope_menu_bind_n_and_v_mode(
  '[_Search]h',
  function(defaultText)
    require('telescope.builtin').help_tags({
      default_text = defaultText,
      initial_mode = defaultText and "normal" or
          "insert"
    })
  end,
  { desc = '[s]earch [h]elp' }
)
telescope_menu_bind_n_and_v_mode(
  '<leader>ut',
  function(defaultText)
    require('telescope').extensions.undo.undo({
      default_text = defaultText,
      initial_mode = "normal"
    })
  end,
  { desc = 'Opens the [u]ndo [t]ree picker' }, true
)
-- configure tailwind class sorter
require('tailwind-sorter').setup({
  on_save_pattern = { '*.html', '*.js', '*.jsx', '*.tsx', '*.twig', '*.hbs', '*.php', '*.heex', '*.astro' }, -- The file patterns to watch and sort.
  node_path = 'node',
})

-- tailwind-sorter is unmaintained: it still calls the removed
-- `nvim-treesitter.parsers.get_parser` and treats an `iter_matches` capture as a
-- single node instead of a node list.
local tailwind_tsutil = require('tailwind-sorter.tsutil')
tailwind_tsutil.get_query_matches = function(buf)
  local bufnr = buf or vim.api.nvim_get_current_buf()
  local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
  if not ok or not parser then
    return {}
  end

  parser:parse(true)

  local matches = {}
  parser:for_each_tree(function(tree, lang_tree)
    local query = tailwind_tsutil.get_query(lang_tree:lang(), 'tailwind')
    if not query then
      return
    end

    for pattern, match in query:iter_matches(tree:root(), bufnr, 0, -1) do
      for id, nodes in pairs(match) do
        if query.captures[id] == 'tailwind' then
          for _, node in ipairs(nodes) do
            local result = { node = node, buf = bufnr }
            for _, pred in pairs(query.info.patterns[pattern] or {}) do
              if pred[1] == 'offset!' and pred[2] == id then
                result.offset = {
                  start_row = tonumber(pred[3]),
                  start_col = tonumber(pred[4]),
                  end_row = tonumber(pred[5]),
                  end_col = tonumber(pred[6]),
                }
              end
            end
            matches[#matches + 1] = result
          end
        end
      end
    end
  end)

  return matches
end

-- [[ Configure Treesitter ]]
-- See `:help nvim-treesitter`
local nvim_treesitter = require('nvim-treesitter')

nvim_treesitter.setup {
  install_dir = vim.fs.joinpath(vim.fn.stdpath('data'), 'site'),
}

nvim_treesitter.install {
  'bash',
  'css',
  'diff',
  'git_config',
  'gitcommit',
  'git_rebase',
  'gitattributes',
  'gitignore',
  'json',
  'jq',
  'javascript',
  'jsdoc',
  'kdl',
  'markdown',
  'markdown_inline',
  'nginx',
  'nix',
  'html',
  'lua',
  'php',
  'phpdoc',
  'powershell',
  'regex',
  'scss',
  'sql',
  'twig',
  'toml',
  'typescript',
  'xml',
  'yaml',
  'vimdoc',
  'vim',
}

local ts_group = vim.api.nvim_create_augroup('pietietjie-treesitter', { clear = true })

vim.api.nvim_create_autocmd('FileType', {
  group = ts_group,
  callback = function(event)
    local buf = event.buf
    local lang = vim.treesitter.language.get_lang(event.match)
    if not lang then
      return
    end

    local function attach()
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end
      if not pcall(vim.treesitter.start, buf, lang) then
        return
      end
      vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end

    local ok, added = pcall(vim.treesitter.language.add, lang)
    if ok and added then
      attach()
    elseif vim.list_contains(nvim_treesitter.get_available(), lang) then
      nvim_treesitter.install(lang):await(vim.schedule_wrap(attach))
    end
  end,
  desc = 'Enable treesitter highlighting and indentation',
})

local incremental_selection = require('pietietjie.incremental_selection')
vim.keymap.set('n', '<M-o>', incremental_selection.init, { desc = 'Treesitter init selection' })
vim.keymap.set('x', '<M-o>', incremental_selection.node_incremental, { desc = 'Treesitter increment node' })
vim.keymap.set('x', '<C-s>', incremental_selection.scope_incremental, { desc = 'Treesitter increment scope' })
vim.keymap.set('x', '<M-i>', incremental_selection.node_decremental, { desc = 'Treesitter decrement node' })

-- [[ Configure Treesitter Textobjects ]]
local ts_select = require("nvim-treesitter-textobjects.select")
local ts_move = require("nvim-treesitter-textobjects.move")
local ts_swap = require("nvim-treesitter-textobjects.swap")

require("nvim-treesitter-textobjects").setup {
  select = {
    lookahead = true,
  },
  move = {
    set_jumps = true,
  },
}

-- select keymaps
local select_maps = {
  { 'aa',  '@parameter.outer' },
  { 'ia',  '@parameter.inner' },
  { 'afu', '@function.outer' },
  { 'ifu', '@function.inner' },
  { 'afi', '@conditional.outer' },
  { 'ifi', '@conditional.inner' },
  { 'al',  '@loop.outer' },
  { 'il',  '@loop.inner' },
  { 'a=',  '@assignment.outer' },
  { 'i=',  '@assignment.inner' },
  { 'ao',  '@class.outer' },
  { 'io',  '@class.inner' },
  { 'a,',  '@parameter.outer' },
  { 'i,',  '@parameter.inner' },
  { 'aH',  '@heredoc.outer' },
  { 'iH',  '@heredoc.inner' },
}
for _, map in ipairs(select_maps) do
  vim.keymap.set({ 'x', 'o' }, map[1], function()
    ts_select.select_textobject(map[2], 'textobjects')
  end)
end

-- move keymaps
vim.keymap.set({ 'n', 'x', 'o' }, ']f', function() ts_move.goto_next_start('@function.outer', 'textobjects') end)
vim.keymap.set({ 'n', 'x', 'o' }, ']F', function() ts_move.goto_next_end('@function.outer', 'textobjects') end)
vim.keymap.set({ 'n', 'x', 'o' }, '[f', function() ts_move.goto_previous_start('@function.outer', 'textobjects') end)
vim.keymap.set({ 'n', 'x', 'o' }, '[F', function() ts_move.goto_previous_end('@function.outer', 'textobjects') end)

-- swap keymaps
vim.keymap.set('n', '<leader>wa', function() ts_swap.swap_next('@parameter.inner') end)
vim.keymap.set('n', '<leader>wf', function() ts_swap.swap_next('@function.outer') end)
vim.keymap.set('n', '<leader>wA', function() ts_swap.swap_previous('@parameter.inner') end)
vim.keymap.set('n', '<leader>wF', function() ts_swap.swap_previous('@function.outer') end)

-- [[ Configure LSP ]]
-- nvim-cmp supports additional completion capabilities, so broadcast that to servers
local capabilities = require('cmp_nvim_lsp').default_capabilities(vim.lsp.protocol.make_client_capabilities())

local mason_lspconfig = require 'mason-lspconfig'

-- LSP servers to install
-- also @see https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md
local servers = {
  lua_ls = {
    Lua = {
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  },
  html = {},
  ["tailwindcss"] = {},
  ["emmet_language_server"] = {},
}

if e.enabled("PHP") then
  servers["twiggy_language_server"] = {
    twiggy = {
      framework = "ignore",
      symfony = false,
      phpBin = false
    }
  }
  servers.intelephense = {
    intelephense = {
      files = {
        exclude = {
          "**/.git/**",
          "**/.svn/**",
          "**/.hg/**",
          "**/CVS/**",
          "**/.DS_Store/**",
          "**/node_modules/**",
          "**/bower_components/**",
          "**/vendor/**/{Tests,tests}/**",
          "**/.history/**",
          "**/vendor/**/vendor/**",
          "**/.direnv/**",
        },
      },
    },
  }
end
-- if e.enabled("GO") then
--   servers.gopls = {}
-- end
-- if e.enabled("SQL") then
--   servers.sqls = {}
-- end

mason_lspconfig.setup {
  ensure_installed = vim.tbl_filter(function(server) return server ~= 'lua_ls' end, vim.tbl_keys(servers)),
}

vim.lsp.enable('lua_ls')

local function url_under_cursor()
  local col = vim.fn.col('.')
  local line = vim.fn.getline('.')
  for url in line:gmatch('https?://[%w_.~!*:@&=+$/?#%%-%%]+') do
    local startRange, endRange = line:find(url, 1, true)
    if startRange and col >= startRange and col <= endRange then
      return url
    end
  end
end

local function open_url_or(fallback)
  return function()
    local url = url_under_cursor()
    if url then
      vim.ui.open(url)
    else
      fallback()
    end
  end
end

local lspconfigOnAttach = function(_, bufnr)
  local nmap = function(keys, func, desc)
    if desc then
      desc = 'LSP: ' .. desc
    end

    vim.keymap.set('n', keys, func, { buffer = bufnr, desc = desc })
  end

  nmap('[_Refactor]n', vim.lsp.buf.rename, '[r]e[n]ame')
  nmap('[_Search]a', vim.lsp.buf.code_action, 'L[s]P code [a]ction')

  nmap('gd', zz(open_url_or(vim.lsp.buf.definition)), '[g]oto [d]efinition / open URL')
  nmap('grr', vim.lsp.buf.references, '[g]oto quicklist [r]eferences')
  nmap(
    'grs',
    function()
      require('telescope.builtin').lsp_references({ initial_mode = "normal" })
    end,
    '[g]oto tele[s]cope references'
  )
  nmap('gI', zz(open_url_or(vim.lsp.buf.implementation)), '[g]oto [I]mplementation / open URL')
  nmap('<leader>D', vim.lsp.buf.type_definition, 'Type [D]efinition')
  nmap(
    '[_Search]y',
    function()
      require('telescope.builtin').lsp_document_symbols({ initial_mode = "normal" })
    end,
    'Tele[s]cope Document S[y]mbols'
  )
  nmap(
    '[_Search]wy',
    function()
      require('telescope.builtin').lsp_dynamic_workspace_symbols({ initial_mode = "normal" })
    end,
    'Tele[s]cope [w]orkspace S[y]mbols'
  )

  -- See `:help K` for why this keymap
  nmap('K', vim.lsp.buf.hover, 'Hover Documentation')
  nmap('<C-k>', vim.lsp.buf.signature_help, 'Signature Documentation')

  -- Lesser used LSP functionality
  nmap('gD', vim.lsp.buf.declaration, '[g]oto [D]eclaration')
  nmap('<leader>wd', vim.lsp.buf.add_workspace_folder, '[w]orkspace [d]ir/folder add')
  nmap('<leader>wdr', vim.lsp.buf.remove_workspace_folder, '[w]orkspace [d]ir/folder [r]emove')
  nmap(
    '<leader>wl',
    function()
      l.info(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end,
    '[w]orkspace [d]ir/folder [l]ist'
  )

  -- Create a command `:Format` local to the LSP buffer
  vim.api.nvim_buf_create_user_command(bufnr, 'Format', function(_)
    vim.lsp.buf.format()
  end, { desc = 'Format current buffer with LSP' })
end

vim.api.nvim_create_user_command('LspLog', function()
  vim.cmd('tabnew ' .. vim.lsp.log.get_filename())
end, {})

for server_name, server_settings in pairs(servers) do
  vim.lsp.config(server_name, {
    capabilities = capabilities,
    on_attach = lspconfigOnAttach,
    settings = server_settings,
  })
end

vim.lsp.config("sqls", {
  root_markers = { ".sqls.yml" },
  cmd = { "sqls", "-config", ".sqls.yml" },
})

vim.lsp.config("twiggy_language_server", {
  filetypes = { "twig", "html.twig" },
  init_options = {
    framework = "none"
  }
})
vim.lsp.config("tailwindcss", {
  filetypes = {"aspnetcorerazor", "astro", "astro-markdown", "blade", "clojure", "django-html", "htmldjango", "edge", "eelixir", "elixir", "ejs", "erb", "eruby", "gohtml", "gohtmltmpl", "haml", "handlebars", "hbs", "html", "htmlangular", "html-eex", "heex", "jade", "leaf", "liquid", "markdown", "mdx", "mustache", "njk", "nunjucks", "php", "razor", "slim", "twig", "html.twig", "css", "less", "postcss", "sass", "scss", "stylus", "sugarss", "javascript", "javascriptreact", "reason", "rescript", "typescript", "typescriptreact", "vue", "svelte", "templ"},
})
vim.lsp.config("html", {
  filetypes = { "html", "templ", "twig", "html.twig" },
})
vim.lsp.config("emmet_language_server", {
  filetypes = { "css", "eruby", "html", "htmldjango", "javascriptreact", "less", "pug", "sass", "scss", "typescriptreact", "htmlangular", "twig", "html.twig" },
})

-- [[ Configure nvim-cmp ]]
local cmp = require 'cmp'
local ls = require 'luasnip'

require('luasnip.loaders.from_vscode').lazy_load()
ls.config.setup {}

ls.add_snippets('gitcommit', require('pietietjie.snippets.gitcommit'))
ls.add_snippets('php', require('pietietjie.snippets.php'))
ls.add_snippets('twig', require('pietietjie.snippets.twig'))
ls.add_snippets('javascript', require('pietietjie.snippets.javascript'))
ls.add_snippets('typescript', require('pietietjie.snippets.javascript'))
ls.add_snippets('all', require('pietietjie.snippets.all'))

cmp.setup {
  snippet = {
    expand = function(args)
      ls.lsp_expand(args.body)
    end,
  },
  completion = {
    completeopt = 'menu,menuone,noinsert',
  },
  mapping = cmp.mapping.preset.insert {
    ['<C-j>'] = cmp.mapping.select_next_item(),
    ['<C-k>'] = cmp.mapping.select_prev_item(),
    ['<C-d>'] = cmp.mapping.scroll_docs(-4),
    ['<C-f>'] = cmp.mapping.scroll_docs(4),
    ['<C-l>'] = cmp.mapping.complete {},
    ['<CR>'] = cmp.mapping.confirm {
      behavior = cmp.ConfirmBehavior.Replace,
      select = true,
    },
    ['<C-e>'] = cmp.mapping(function(fallback)
      if ls.expand_or_locally_jumpable() then
        ls.expand_or_jump()
      else
        fallback()
      end
    end, { 'i', 's' }),
    ['<C-a>'] = cmp.mapping(function(fallback)
      if ls.locally_jumpable(-1) then
        ls.jump(-1)
      else
        fallback()
      end
    end, { 'i', 's' }),
    ['<M-e>'] = cmp.mapping.abort(),
  },
  sources = {
    { name = 'nvim_lsp' },
    { name = 'luasnip' },
    { name = 'path' },
  },
}

-- cloak config
require('cloak').setup({
  enabled = true,
  cloak_character = '•',
  -- The applied highlight group (colors) on the cloaking, see `:h highlight`.
  highlight_group = 'Comment',
  -- Applies the length of the replacement characters for all matched
  -- patterns, defaults to the length of the matched pattern.
  cloak_length = nil, -- Provide a number if you want to hide the true length of the value.
  -- Whether it should try every pattern to find the best fit or stop after the first.
  try_all_patterns = true,
  -- Set to true to cloak Telescope preview buffers. (Required feature not in 0.1.x)
  cloak_telescope = true,
  -- Re-enable cloak when a matched buffer leaves the window.
  cloak_on_leave = false,
  patterns = {
    {
      -- Match any file starting with '.env'.
      -- This can be a table to match multiple file patterns.
      file_pattern = '.env*',
      -- Match an equals sign and any character after it.
      -- This can also be a table of patterns to cloak,
      -- example: cloak_pattern = { ':.+', '-.+' } for yaml files.
      cloak_pattern = '=.+',
      -- A function, table or string to generate the replacement.
      -- The actual replacement will contain the 'cloak_character'
      -- where it doesn't cover the original text.
      -- If left empty the legacy behavior of keeping the first character is retained.
      replace = nil,
    },
  },
})

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et
