-- ~/.config/nvim/init.lua
-- Requer Neovim 0.9+ (ideal 0.10+), git e ripgrep (rg). fd é opcional, mas acelera.

----------------------------------------------------------------------
-- Leader
----------------------------------------------------------------------
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Desativa o netrw (explorador nativo) para o nvim-tree assumir o papel
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

----------------------------------------------------------------------
-- Opções básicas
----------------------------------------------------------------------
vim.opt.number = true
-- Histórico de desfazer salvo em disco (o undo sobrevive ao fechar o arquivo)
vim.opt.undofile = true
-- A barra de status (lualine) já mostra o modo, então some com o "-- INSERT --"
vim.opt.showmode = false
vim.opt.ignorecase = true
vim.opt.smartcase = true
-- Tempo de espera por sequências de teclas. Importante porque <leader>f
-- compartilha prefixo com <leader>fc e <leader>fh (ver notas).
vim.opt.timeoutlen = 300

----------------------------------------------------------------------
-- Bootstrap do lazy.nvim (gerenciador de plugins)
----------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- O LSP desta config usa a API nativa do Neovim 0.11+
local has_011 = vim.fn.has("nvim-0.11") == 1

require("lazy").setup({
  {
    "nvim-telescope/telescope.nvim",
    -- O branch 0.1.x usa uma função que o nvim-treesitter novo removeu
    -- (erro "ft_to_lang"). O master já foi adaptado.
    branch = "master",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {
      defaults = {
        -- Desliga o destaque por treesitter só na janela de prévia da busca.
        -- Evita o erro "ft_to_lang", seja qual for a versão do Telescope instalada.
        preview = { treesitter = false },
      },
    },
  },
  -- Git: sinais na margem (linhas adicionadas/alteradas/removidas), blame e preview
  { "lewis6991/gitsigns.nvim", opts = {} },
  -- Git: comandos do git dentro do nvim (:Git status, commit, diff...)
  { "tpope/vim-fugitive" },

  -- Explorador de arquivos (ícones exigem uma Nerd Font no terminal)
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = { view = { width = 32 } },
  },

  -- Temas (só ficam disponíveis no seletor <leader>p; nenhum precisa de setup)
  { "catppuccin/nvim", name = "catppuccin" },
  { "folke/tokyonight.nvim" },
  { "rose-pine/neovim", name = "rose-pine" },
  { "ellisonleao/gruvbox.nvim" },
  { "rebelot/kanagawa.nvim" },

  -- Treesitter: destaque de sintaxe baseado em árvore sintática (muito melhor que regex)
  -- Requisitos: Neovim 0.11+, tree-sitter-cli (0.26.1+), compilador C, tar e curl.
  -- Este plugin não suporta lazy-loading.
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local langs = { "python", "c", "java", "javascript", "css", "html", "markdown", "markdown_inline" }

      if vim.fn.has("nvim-0.11") == 0 or vim.fn.executable("tree-sitter") == 0 then
        vim.notify(
          "Treesitter desativado: precisa do Neovim 0.11+ e do tree-sitter-cli no PATH "
            .. "(ex.: npm install -g tree-sitter-cli).",
          vim.log.levels.WARN
        )
        return
      end

      -- Instala os parsers que faltarem (assíncrono; pula os já instalados)
      require("nvim-treesitter").install(langs)

      -- Liga o destaque por treesitter nesses tipos de arquivo.
      -- pcall: na primeira abertura o parser pode ainda estar sendo compilado.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = langs, -- aqui o nome do filetype coincide com o do parser
        callback = function()
          pcall(vim.treesitter.start)
        end,
      })
    end,
  },

  -- Barra de status (ícones exigem uma Nerd Font no terminal)
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      -- Ícone do GitHub (nf-fa-github). Gerado pelo código para não depender
      -- de caracteres especiais dentro do arquivo.
      local github_icon = vim.fn.nr2char(0xf09b)

      require("lualine").setup({
        options = {
          theme = "auto", -- acompanha o tema escolhido no <leader>p
          component_separators = { left = "|", right = "|" },
          section_separators = { left = "", right = "" },
        },
        sections = {
          lualine_a = { "mode" },
          -- ícone do GitHub + nome do branch (só aparece dentro de um repositório git)
          lualine_b = { { "branch", icon = github_icon }, "diff" },
          -- nome do arquivo (caminho relativo); ● indica alterações não salvas
          lualine_c = { { "filename", path = 1, symbols = { modified = " ●", readonly = " [RO]" } } },
          -- ícone + nome da linguagem
          lualine_x = { { "filetype", colored = true, icon_only = false } },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
        extensions = { "nvim-tree" },
      })
    end,
  },

  -- Fecha automaticamente (), [], {}, "" e ''
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },

  -- LSP: erros em tempo real, ir para a definição, renomear símbolos, etc.
  -- Requer Neovim 0.11+. Os servidores são baixados pelo Mason (:Mason).
  -- Precisam de: node/npm (pyright, ts_ls, html, cssls), curl, git, unzip e tar.
  -- Java ficou de fora de propósito: o jdtls exige uma configuração própria.
  {
    "mason-org/mason-lspconfig.nvim",
    enabled = has_011,
    dependencies = {
      { "mason-org/mason.nvim", opts = {} },
      "neovim/nvim-lspconfig",
    },
    opts = {
      ensure_installed = { "pyright", "clangd", "ts_ls", "html", "cssls" },
    },
  },

  -- Menu de autocompletar (alimentado pelo LSP)
  {
    "saghen/blink.cmp",
    enabled = has_011,
    version = "1.*", -- usa binários prontos, sem compilar nada
    opts = {
      keymap = { preset = "super-tab" }, -- Tab aceita a sugestão
      sources = { default = { "lsp", "path", "snippets", "buffer" } },
    },
  },

  -- Markdown renderizado dentro do nvim (tabelas, títulos, checkboxes)
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ft = { "markdown" },
    opts = {},
  },
})

----------------------------------------------------------------------
-- Keymaps
----------------------------------------------------------------------
local map = vim.keymap.set
local builtin = require("telescope.builtin")

-- Leader q: fecha a janela atual (sai do nvim se for a última).
-- Se houver alterações não salvas, o Neovim recusa e avisa.
map("n", "<leader>q", "<cmd>q<CR>", { desc = "Fechar" })

-- Leader w: salvar
map("n", "<leader>w", "<cmd>w<CR>", { desc = "Salvar" })

-- Leader f: buscar arquivos apenas na pasta onde o nvim foi aberto
map("n", "<leader>f", function()
  builtin.find_files({ cwd = vim.fn.getcwd() })
end, { desc = "Buscar arquivos (pasta atual)" })

-- Leader fc: lista só os arquivos e pastas do seu HOME cujo nome começa com "."
-- (.config, .bashrc, .gitconfig, .zshrc ...). Enter em arquivo abre o arquivo;
-- Enter em pasta abre uma busca de arquivos dentro dela (ex.: .config).
map("n", "<leader>fc", function()
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  local home = vim.fn.expand("~")
  local entries = {}
  local handle = (vim.uv or vim.loop).fs_scandir(home)
  while handle do
    local name = (vim.uv or vim.loop).fs_scandir_next(handle)
    if not name then
      break
    end
    if name:sub(1, 1) == "." then
      local path = home .. "/" .. name
      table.insert(entries, { name = name, path = path, is_dir = vim.fn.isdirectory(path) == 1 })
    end
  end

  -- pastas primeiro, depois por ordem alfabética
  table.sort(entries, function(a, b)
    if a.is_dir ~= b.is_dir then
      return a.is_dir
    end
    return a.name < b.name
  end)

  pickers
    .new({}, {
      prompt_title = "Dotfiles (~)",
      finder = finders.new_table({
        results = entries,
        entry_maker = function(e)
          return {
            value = e,
            display = e.name .. (e.is_dir and "/" or ""),
            ordinal = e.name,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local sel = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if not sel then
            return
          end
          if sel.value.is_dir then
            builtin.find_files({
              prompt_title = sel.value.name,
              cwd = sel.value.path,
              hidden = true,
              file_ignore_patterns = { "%.git/" },
            })
          else
            vim.cmd("edit " .. vim.fn.fnameescape(sel.value.path))
          end
        end)
        return true
      end,
    })
    :find()
end, { desc = "Dotfiles do HOME (nomes com .)" })

-- Leader fh: buscar arquivos no PC todo (a partir do HOME)
-- Para varrer o disco inteiro, troque cwd por "/" (bem mais lento).
map("n", "<leader>fh", function()
  builtin.find_files({
    cwd = vim.fn.expand("~"),
    hidden = true,
    file_ignore_patterns = {
      "%.git/", "node_modules/", "%.cache/", "%.cargo/",
      "%.rustup/", "%.local/share/", "%.npm/", "__pycache__/",
    },
  })
end, { desc = "Buscar arquivos no HOME" })

----------------------------------------------------------------------
-- Leader c: rodar o arquivo atual (comando escolhido pelo filetype)
-- Salva o arquivo e abre um terminal num split embaixo (12 linhas).
----------------------------------------------------------------------
local run_cmds = {
  python     = "python3 %s",
  c          = "gcc %s -o /tmp/nvim_run_c && /tmp/nvim_run_c",
  java       = "java %s", -- modo arquivo único (Java 11+)
  javascript = "node %s",
}

map("n", "<leader>c", function()
  if vim.fn.expand("%") == "" then
    vim.notify("Salve o arquivo com um nome antes de rodar.", vim.log.levels.WARN)
    return
  end
  vim.cmd("write")

  local ft = vim.bo.filetype
  local path = vim.fn.expand("%:p")

  -- HTML: abre no navegador padrão
  if ft == "html" then
    vim.ui.open(path)
    return
  end

  -- CSS: não existe "rodar"; só faz sentido dentro de uma página HTML
  if ft == "css" then
    vim.notify("CSS não roda sozinho. Abra o HTML que usa este CSS e rode ele.", vim.log.levels.INFO)
    return
  end

  local tpl = run_cmds[ft]
  if not tpl then
    vim.notify("Sem comando de execução para o filetype: " .. ft, vim.log.levels.WARN)
    return
  end

  local cmd = string.format(tpl, vim.fn.shellescape(path))
  vim.cmd("botright 12split | terminal " .. cmd)
  vim.cmd("startinsert")
end, { desc = "Rodar arquivo atual" })

-- No terminal do nvim, Esc Esc volta ao modo normal (padrão é <C-\><C-n>)
map("t", "<Esc><Esc>", [[<C-\><C-n>]], { desc = "Sair do modo terminal" })

----------------------------------------------------------------------
-- Leader nn: alterna entre número de linha normal e relativo
-- (no modo relativo a linha atual continua mostrando o número absoluto)
----------------------------------------------------------------------
map("n", "<leader>nn", function()
  vim.opt.relativenumber = not vim.opt.relativenumber:get()
end, { desc = "Alternar linha relativa" })

----------------------------------------------------------------------
-- Tabs e splits
-- <leader>t  = nova tab (vazia)
-- Ctrl+Tab / Ctrl+Shift+Tab = próxima / anterior tab
-- Ctrl+L = divide a tela: o arquivo atual fica ao lado de outro (abre a busca
--          de arquivos para você escolher o segundo)
-- A barra de tabs aparece sozinha quando existe mais de uma tab.
----------------------------------------------------------------------
map("n", "<leader>t", "<cmd>tabnew<CR>", { desc = "Nova tab" })

-- ATENÇÃO: Ctrl+Tab só chega ao nvim se o terminal enviar essa tecla de forma
-- distinta (kitty, wezterm e ghostty enviam; a maioria dos outros não).
map("n", "<C-Tab>", "<cmd>tabnext<CR>", { desc = "Próxima tab" })
map("n", "<C-S-Tab>", "<cmd>tabprevious<CR>", { desc = "Tab anterior" })

-- Ctrl+L normalmente só redesenha a tela; aqui ele divide a janela na vertical.
map("n", "<C-l>", function()
  vim.cmd("vsplit")
  builtin.find_files({ cwd = vim.fn.getcwd() })
end, { desc = "Abrir outro arquivo ao lado" })

----------------------------------------------------------------------
-- Git
----------------------------------------------------------------------
map("n", "<leader>gs", "<cmd>Git<CR>", { desc = "Git status (fugitive)" })
map("n", "<leader>gp", "<cmd>Gitsigns preview_hunk<CR>", { desc = "Prévia da alteração" })
map("n", "<leader>gb", "<cmd>Gitsigns blame_line<CR>", { desc = "Blame da linha" })
map("n", "]h", "<cmd>Gitsigns next_hunk<CR>", { desc = "Próxima alteração" })
map("n", "[h", "<cmd>Gitsigns prev_hunk<CR>", { desc = "Alteração anterior" })

----------------------------------------------------------------------
-- Leader e: abre/fecha o explorador de arquivos (nvim-tree)
----------------------------------------------------------------------
map("n", "<leader>e", "<cmd>NvimTreeToggle<CR>", { desc = "Explorador de arquivos" })

-- Se a árvore for a última janela aberta, fecha o nvim junto
-- (senão o <leader>q fecharia o arquivo e deixaria a árvore sozinha).
vim.api.nvim_create_autocmd("BufEnter", {
  nested = true,
  callback = function()
    if #vim.api.nvim_list_wins() == 1 and vim.bo.filetype == "NvimTree" then
      vim.cmd("quit")
    end
  end,
})

----------------------------------------------------------------------
-- Temas e transparência
----------------------------------------------------------------------
vim.opt.termguicolors = true

local theme_file = vim.fn.stdpath("data") .. "/colorscheme.txt"
local default_theme = "catppuccin"
local transparent = true -- fundo transparente sempre ligado (troque para false para desligar)

local transparent_groups = {
  "Normal", "NormalNC", "NormalFloat", "FloatBorder", "SignColumn",
  "EndOfBuffer", "LineNr", "FoldColumn",
  "NvimTreeNormal", "NvimTreeNormalNC", "NvimTreeEndOfBuffer",
  "TelescopeNormal", "TelescopeBorder",
}

local function apply_transparency()
  for _, g in ipairs(transparent_groups) do
    local hl = vim.api.nvim_get_hl(0, { name = g, link = false })
    hl.bg = "NONE"
    vim.api.nvim_set_hl(0, g, hl)
  end
end

local function save_theme(name)
  local f = io.open(theme_file, "w")
  if f then
    f:write(name)
    f:close()
  end
end

local function load_theme()
  local name = default_theme
  local f = io.open(theme_file, "r")
  if f then
    local saved = f:read("*l")
    f:close()
    if saved and saved ~= "" then
      name = saved
    end
  end
  -- pcall: na primeira abertura os temas ainda podem não estar instalados
  pcall(vim.cmd.colorscheme, name)
end

-- Roda sempre que um tema é aplicado: reaplica transparência e lembra a escolha
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("theme_persist", { clear = true }),
  callback = function()
    if transparent then
      apply_transparency()
    end
    if vim.g.colors_name then
      save_theme(vim.g.colors_name)
    end
  end,
})

load_theme()

-- Leader p: seletor de temas com pré-visualização ao navegar
-- (Esc cancela e volta ao tema anterior; Enter confirma e salva)
map("n", "<leader>p", function()
  builtin.colorscheme({ enable_preview = true })
end, { desc = "Seletor de temas" })

----------------------------------------------------------------------
-- Leader r: renomeia (ou move) o arquivo atual
-- Recusa se houver alterações não salvas, para não gravar nada sem você pedir.
----------------------------------------------------------------------
map("n", "<leader>r", function()
  local uv = vim.uv or vim.loop
  local buf = vim.api.nvim_get_current_buf()
  local old = vim.api.nvim_buf_get_name(buf)

  if vim.bo[buf].buftype ~= "" or old == "" then
    vim.notify("Este buffer não é um arquivo salvo em disco.", vim.log.levels.WARN)
    return
  end
  if vim.bo[buf].modified then
    vim.notify("Há alterações não salvas. Salve (<leader>w) antes de renomear.", vim.log.levels.WARN)
    return
  end

  vim.ui.input({
    prompt = "Novo nome: ",
    default = vim.fn.fnamemodify(old, ":."),
    completion = "file",
  }, function(input)
    if not input or input == "" then
      return
    end
    local new = vim.fn.fnamemodify(input, ":p")
    if new == old then
      return
    end
    if uv.fs_stat(new) then
      vim.notify("Já existe um arquivo com esse nome: " .. input, vim.log.levels.ERROR)
      return
    end

    vim.fn.mkdir(vim.fn.fnamemodify(new, ":h"), "p") -- cria a pasta, se for mover
    local ok, err = uv.fs_rename(old, new)
    if not ok then
      vim.notify("Falha ao renomear: " .. tostring(err), vim.log.levels.ERROR)
      return
    end

    vim.cmd("edit " .. vim.fn.fnameescape(new))
    if vim.api.nvim_buf_is_valid(buf) and buf ~= vim.api.nvim_get_current_buf() then
      vim.api.nvim_buf_delete(buf, { force = true }) -- remove o buffer com o nome antigo
    end
    vim.notify("Renomeado para " .. vim.fn.fnamemodify(new, ":."))
  end)
end, { desc = "Renomear arquivo" })

----------------------------------------------------------------------
-- LSP (Neovim 0.11+)
-- Atalhos que o próprio Neovim já cria quandonum servidor conecta:
--   K = documentação   grn = renimear símbolo   gra = ações de código
--   grr = referências  gri = implementação      <C-s> = assinatura (modo insert)
----------------------------------------------------------------------
if has_011 then
  -- Avisa os servidores que o menu de completar é o blink.cmp
  local ok, blink = pcall(require, "blink.cmp")
  if ok then
    vim.lsp.config("*", { capabilities = blink.get_lsp_capabilities() })
  end

  -- Mostra erros e avisos no final da própria linha
  vim.diagnostic.config({ virtual_text = true, severity_sort = true })

  vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
      map("n", "gd", vim.lsp.buf.definition, { buffer = args.buf, desc = "Ir para a definição" })
      map("n", "<leader>d", vim.diagnostic.open_float, { buffer = args.buf, desc = "Ver erro da linha" })
    end,
  })
end
