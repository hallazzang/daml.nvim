if vim.b.did_indent or not require('daml').config.indent then
  return
end
vim.b.did_indent = true

vim.bo.indentexpr = "v:lua.require'daml'.indentexpr()"
vim.bo.indentkeys = '!^F,o,O,*<CR>,=where,=controller'
vim.b.undo_indent = 'setlocal indentexpr< indentkeys<'
