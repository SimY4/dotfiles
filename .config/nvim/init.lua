vim.g.mapleader = ' '

vim.o.number = true
vim.o.relativenumber = true
vim.o.ignorecase = true
vim.o.smartcase = true

vim.opt.path:append('**')
vim.o.wildmode = 'noselect:lastused,full'
vim.o.grepprg = 'rg --line-number --column --hidden --glob=!.git --max-columns=200 --max-columns-preview'

vim.keymap.set('n', '<leader>sr', '<cmd>source $MYVIMRC<CR>')
vim.keymap.set('n', '<leader>sf', ':find ')
vim.keymap.set('n', '<leader>sg', ':Grep ')
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')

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

vim.api.nvim_create_user_command('Grep', function()
  local item = grep_selected and vim.fn.getqflist({ lines = { grep_selected }, efm = vim.o.grepformat }).items[1]
  if not item then return end
  vim.cmd.buffer(item.bufnr)
  vim.fn.setpos('.', { 0, item.lnum, item.col, 0 })
  vim.bo[item.bufnr].buflisted = true
end, {
  nargs = '+',
  complete = function(_, cmdline)
    local pattern = cmdline:match('^%s*Grep%s+(.*)$') or ''
    if #pattern < 2 then return {} end
    local prg = vim.o.grepprg
    if not prg:find('$*', 1, true) then prg = prg .. ' $*' end
    return vim.fn.systemlist((prg:gsub('%$%*', function() return vim.fn.shellescape(pattern) end)))
  end,
})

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
    if vim.tbl_isempty(info.matches or {}) then return end
    local line = vim.fn.getcmdline()
    if line:match('^%s*find?%s') and info.selected == -1 then
      vim.fn.setcmdline('find ' .. info.matches[1])
    end
    if line:match('^%s*Grep%s') then
      grep_selected = info.matches[info.selected + 1] or info.matches[1]
      vim.fn.setcmdline(info.cmdline_orig)
    end
  end,
})

require('lsp')
