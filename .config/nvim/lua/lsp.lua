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

vim.diagnostic.config { virtual_text = true }

vim.o.completeopt = 'menu,menuone,noselect,popup'

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp', { clear = true }),
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})
