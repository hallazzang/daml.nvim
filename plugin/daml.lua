vim.filetype.add({ extension = { daml = 'daml' } })

vim.api.nvim_create_user_command('DamlInstall', function()
  require('daml').install()
end, { desc = 'Build the Daml tree-sitter parser' })
