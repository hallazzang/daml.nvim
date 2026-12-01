vim.filetype.add({ extension = { daml = 'daml' } })

vim.api.nvim_create_autocmd('User', {
  pattern = 'TSUpdate',
  callback = function()
    require('nvim-treesitter.parsers').daml = {
      install_info = {
        url = 'https://github.com/hallazzang/tree-sitter-daml',
        revision = 'v0.1.1',
        queries = 'queries',
      },
    }
  end,
})
