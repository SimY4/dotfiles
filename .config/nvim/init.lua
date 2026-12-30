vim.g.mapleader = ' '

vim.o.number = true
vim.o.relativenumber = true
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.clipboard = 'unnamedplus'
vim.o.expandtab = true
vim.o.shiftwidth = 2
vim.o.tabstop = 2
vim.o.softtabstop = 2

vim.opt.path:append('**')
vim.o.wildmode = 'noselect:lastused,full'
vim.o.grepprg = 'rg --line-number --column --hidden --glob=!.git --max-columns=200 --max-columns-preview'

vim.keymap.set('n', '<leader>sr', '<cmd>source $MYVIMRC<CR>')
vim.keymap.set('n', '<leader>ff', ':find ')
vim.keymap.set('n', '<leader>fc', ':Grep ')
vim.keymap.set('n', '<leader>fr', ':Recent ')
vim.keymap.set('n', '<leader><leader>', ':Recent ')
vim.keymap.set('n', '[[', '[m')
vim.keymap.set('n', ']]', ']m')
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<Bar>call nvim_buf_clear_namespace(0, nvim_create_namespace("nvim.multicursor"), 0, -1)<CR>')
vim.keymap.set('n', '<C-n>', 'Qn')
vim.keymap.set('n', '<C-p>', 'N2Q')
vim.keymap.set('n', '<C-Up>', '<cmd>m .-2<CR>==')
vim.keymap.set('n', '<C-Down>', '<cmd>m .+1<CR>==')
vim.keymap.set('x', '<C-Up>', ":m '<-2<CR>gv=gv", { silent = true })
vim.keymap.set('x', '<C-Down>', ":m '>+1<CR>gv=gv", { silent = true })
vim.keymap.set('x', '<', '<gv')
vim.keymap.set('x', '>', '>gv')
vim.keymap.set('x', 'p', 'P')
vim.keymap.set('c', '<Up>', function() return vim.fn.wildmenumode() == 1 and '<C-e><Up>' or '<Up>' end, { expr = true })
vim.keymap.set('c', '<Down>', function() return vim.fn.wildmenumode() == 1 and '<C-e><Down>' or '<Down>' end, { expr = true })

local group = vim.api.nvim_create_augroup('init', { clear = true })

vim.api.nvim_create_autocmd('VimEnter', {
  group = group,
  callback = function()
    local arg = vim.fn.argv()[1]
    if arg and vim.fn.isdirectory(arg) == 1 then vim.cmd.cd(arg) end
  end,
})

vim.api.nvim_create_autocmd('CmdlineChanged', {
  group = group,
  pattern = ':',
  callback = function() vim.fn.wildtrigger() end,
})

local files = {}

vim.o.findfunc = function(arg)
  if #files == 0 then
    files = vim.fn.systemlist({ 'rg', '--files', '--hidden', '--glob', '!.git' })
  end
  return arg == '' and files or vim.fn.matchfuzzy(files, arg)
end

local grep_selected

local function grep(pattern)
  local prg = vim.o.grepprg
  if not prg:find('$*', 1, true) then prg = prg .. ' $*' end
  return vim.fn.systemlist((prg:gsub('%$%*', function() return vim.fn.shellescape(pattern) end)))
end

vim.api.nvim_create_user_command('Grep', function(opts)
  local selected = grep_selected or grep(opts.args)[1]
  grep_selected = nil
  local item = selected and vim.fn.getqflist({ lines = { selected }, efm = vim.o.grepformat }).items[1]
  if not item then return end
  vim.cmd.buffer(item.bufnr)
  vim.fn.setpos('.', { 0, item.lnum, item.col, 0 })
  vim.bo[item.bufnr].buflisted = true
end, {
  nargs = '+',
  complete = function(_, cmdline)
    local pattern = cmdline:match('^%s*Grep%s+(.*)$') or ''
    return #pattern < 2 and {} or grep(pattern)
  end,
})

local function recent(arg)
  local found, seen = {}, { [vim.api.nvim_buf_get_name(0)] = true }
  local bufs = vim.fn.getbufinfo({ buflisted = 1 })
  table.sort(bufs, function(a, b) return a.lastused > b.lastused end)
  for _, f in ipairs(vim.list_extend(vim.tbl_map(function(b) return b.name end, bufs), vim.v.oldfiles)) do
    if not seen[f] and vim.fn.filereadable(f) == 1 then
      seen[f] = true
      found[#found + 1] = vim.fn.fnamemodify(f, ':~:.')
    end
  end
  return arg == '' and found or vim.fn.matchfuzzy(found, arg)
end

vim.api.nvim_create_user_command('Recent', function(opts)
  local file = vim.fn.filereadable(vim.fs.normalize(opts.args)) == 1 and opts.args or recent(opts.args)[1]
  if file then vim.cmd.edit(file) end
end, { nargs = '?', complete = recent })

vim.api.nvim_create_autocmd('CmdlineEnter', {
  group = group,
  pattern = ':',
  callback = function() files = {} end,
})

vim.api.nvim_create_autocmd('CmdlineLeavePre', {
  group = group,
  pattern = ':',
  callback = function()
    local info = vim.fn.cmdcomplete_info()
    local matches = info.matches or {}
    local line = vim.fn.getcmdline()
    if line:match('^%s*find?%s') and matches[1] and info.selected == -1 then
      vim.fn.setcmdline('find ' .. matches[1])
    end
    if line:match('^%s*Grep%s') then
      grep_selected = matches[(info.selected or -1) + 1] or matches[1]
      if grep_selected then vim.fn.setcmdline(info.cmdline_orig) end
    end
  end,
})

vim.g.matchup_matchparen_deferred = 1
vim.g.matchup_matchparen_hi_surround_always = 1

vim.pack.add {
  'https://github.com/kylechui/nvim-surround',
  'https://github.com/andymass/vim-matchup',
  'https://github.com/p00f/alabaster.nvim',
  'https://github.com/stevearc/oil.nvim',
  'https://github.com/lewis6991/gitsigns.nvim',
  'https://github.com/tpope/vim-fugitive',
}
vim.cmd.packadd('cfilter')
require('oil').setup()
vim.keymap.set('n', '-', '<cmd>Oil<CR>')
local gitsigns = require('gitsigns')
gitsigns.setup()
vim.keymap.set('n', ']h', function() gitsigns.nav_hunk('next') end)
vim.keymap.set('n', '[h', function() gitsigns.nav_hunk('prev') end)
vim.keymap.set('n', '<leader>hs', gitsigns.stage_hunk)
vim.keymap.set('n', '<leader>hr', gitsigns.reset_hunk)
vim.keymap.set('x', '<leader>hs', function() gitsigns.stage_hunk({ vim.fn.line('.'), vim.fn.line('v') }) end)
vim.keymap.set('x', '<leader>hr', function() gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') }) end)
vim.keymap.set('n', '<leader>hp', gitsigns.preview_hunk)
vim.keymap.set('n', '<leader>hb', function() gitsigns.blame_line({ full = true }) end)
vim.cmd.colorscheme('alabaster')

require('lsp')
