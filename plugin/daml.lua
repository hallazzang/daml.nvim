vim.filetype.add({ extension = { daml = 'daml' } })

vim.api.nvim_create_user_command('DamlOpenScriptResults', function()
  require('daml.results').open_at_cursor()
end, { desc = 'Open the results of the Daml script at the cursor' })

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
