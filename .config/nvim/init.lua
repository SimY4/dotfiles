vim.g.mapleader = ' '

vim.o.number = true
vim.o.relativenumber = true
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.clipboard = 'unnamedplus'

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

vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI', 'TextChanged', 'BufWinEnter' }, {
  group = group,
  callback = function()
    if vim.w.enclosing then pcall(vim.fn.matchdelete, vim.w.enclosing) end
    vim.w.enclosing = nil
    local line, col = vim.fn.getline('.'), vim.fn.col('.')
    local near = line:sub(col, col) .. (vim.fn.mode() == 'i' and line:sub(col - 1, col - 1) or '')
    local best
    for _, mp in ipairs(vim.opt.matchpairs:get()) do
      local o, c = mp:sub(1, 1), mp:sub(3, 3)
      if near:find(o, 1, true) or near:find(c, 1, true) then return end
      o, c = vim.fn.escape(o, '[]'), vim.fn.escape(c, '[]')
      local open = vim.fn.searchpairpos(o, '', c, 'bnW', '', vim.fn.line('w0'), 20)
      if open[1] > 0 and (not best or open[1] > best[1][1] or open[1] == best[1][1] and open[2] > best[1][2]) then
        best = { open, o, c }
      end
    end
    if not best then return end
    local close = vim.fn.searchpairpos(best[2], '', best[3], 'nW', '', vim.fn.line('w$'), 20)
    if close[1] > 0 then vim.w.enclosing = vim.fn.matchaddpos('MatchParen', { best[1], close }) end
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

vim.pack.add { 'https://github.com/kylechui/nvim-surround' }

require('lsp')
