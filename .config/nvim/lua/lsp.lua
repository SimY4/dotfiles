vim.pack.add { 'https://github.com/neovim/nvim-lspconfig' }

vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      runtime = { version = 'LuaJIT' },
      workspace = { library = { vim.env.VIMRUNTIME } },
    },
  },
})

vim.lsp.enable { 'lua_ls', 'metals', 'jdtls', 'clojure_lsp' }

vim.diagnostic.config {
  virtual_text = true,
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = '󰅚',
      [vim.diagnostic.severity.WARN] = '󰀪',
      [vim.diagnostic.severity.INFO] = '󰋽',
      [vim.diagnostic.severity.HINT] = '󰌶',
    },
  },
}

vim.o.completeopt = 'menu,menuone,noselect,popup'

vim.o.foldmethod = 'expr'
vim.o.foldexpr = 'v:lua.vim.lsp.foldexpr()'
vim.o.foldlevelstart = 99

local function refactor(...)
  local kinds = { ... }
  return function()
    vim.lsp.buf.code_action {
      context = { only = { 'refactor' } },
      filter = function(action) return #kinds == 0 or vim.tbl_contains(kinds, action.kind) end,
      apply = true,
    }
  end
end

vim.keymap.set('n', '<leader>ad', vim.lsp.buf.hover)
vim.keymap.set({ 'n', 'x' }, '<leader>am', vim.lsp.buf.code_action)
vim.keymap.set('n', '<leader>as', vim.lsp.buf.document_symbol)
vim.keymap.set('n', '<leader>gd', vim.lsp.buf.definition)
vim.keymap.set('n', '<leader>gy', vim.lsp.buf.type_definition)
vim.keymap.set('n', '<leader>gi', vim.lsp.buf.implementation)
vim.keymap.set('n', '<leader>gu', vim.lsp.buf.references)
vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename)
vim.keymap.set({ 'n', 'x' }, '<leader>rr', refactor())
vim.keymap.set({ 'n', 'x' }, '<leader>rm', refactor('refactor.extract.function', 'refactor.extract'))
vim.keymap.set({ 'n', 'x' }, '<leader>rv', refactor('refactor.extract.variable'))
vim.keymap.set({ 'n', 'x' }, '<leader>rf', refactor('refactor.extract.field'))
vim.keymap.set('n', '<leader>zc', 'zM')
vim.keymap.set('n', '<leader>zo', 'zR')
vim.keymap.set('n', '<leader>q', vim.diagnostic.setqflist)

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp', { clear = true }),
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})
