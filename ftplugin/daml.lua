vim.bo.commentstring = '-- %s'

if not pcall(vim.treesitter.start) then
  vim.notify_once('daml.nvim: Daml parser not found, run :DamlInstall', vim.log.levels.WARN)
end
