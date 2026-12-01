vim.filetype.add({ extension = { daml = 'daml' } })

-- Register the Daml parser with nvim-treesitter, so `:TSInstall daml` installs it.
vim.api.nvim_create_autocmd('User', {
  pattern = 'TSUpdate',
  callback = function()
    require('nvim-treesitter.parsers').daml = {
      install_info = {
        url = 'https://github.com/hallazzang/tree-sitter-daml',
        revision = 'v0.1.0',
        queries = 'queries',
      },
    }
  end,
})
