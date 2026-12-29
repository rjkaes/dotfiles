-- override defaults set by lazy.vim
vim.opt.pumblend = 0
vim.opt.winblend = 0

vim.opt.splitkeep = "screen"

vim.opt.colorcolumn = "+1"
vim.opt.cursorline = true
vim.opt.expandtab = true
vim.opt.list = true

-- make searches case-sensitive only if they contain upper-case characters
vim.opt.ignorecase = true
vim.opt.smartcase = true

vim.opt.inccommand = 'nosplit'

vim.opt.grepprg = "rg --vimgrep $*"
vim.opt.listchars = { tab = '▸ ', nbsp = '¬', extends = '»', precedes = '«', trail = '•' }
vim.opt.scrolloff = 20
vim.opt.shiftwidth = 4
vim.opt.showbreak = '↪ '
vim.opt.softtabstop = 4
vim.opt.spelllang = 'en_ca'
vim.opt.tabstop = 4

vim.opt.winwidth = 83 -- Give enough space for the gutter

-- Enable Cursor highlighting
vim.opt.guicursor:append('a:Cursor/lCursor')

vim.opt.rtp:append { '~/.fzf' }
vim.opt.tags:append { './.git/tags;' }

-- Turn click-me warnings about swapfiles into discreet little messages
vim.opt.shortmess:append 'A'

-- Ignore a bunch of VCS, swap, and backup files.
vim.opt.wildignore:append({
    "*.swp", "*.bak", "*.sw?", "*.swo", "*.orig", -- Swaps / Backups
    ".hg", ".git", ".svn",                         -- VCS
    "*.spl",                                       -- Spell
    "*.pyc", "*.pyo", "*.pyd", "*.class",          -- Language specific
    ".javac", "node_modules",
    ".aux", ".out", ".toc",                        -- LaTeX
    "*.o", "*.obj", "*.dll", "*.exe", "*.so",      -- Binaries
    "*.a", "*.lib",
    ".DS_Store",                                   -- OS specific
})

vim.wo.signcolumn = 'yes'

-- Persist the undo tree for each file
vim.opt.undofile = true

vim.opt.breakindent = true
