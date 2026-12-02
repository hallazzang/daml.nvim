# daml.nvim

Minimal [Daml](https://github.com/digital-asset/daml) support for Neovim 0.12+: filetype detection,
[tree-sitter-daml](https://github.com/hallazzang/tree-sitter-daml) highlighting, auto-indentation and a language
server config.

## Install

Requires [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) (`main` branch).

With `vim.pack`:

```lua
vim.pack.add({ 'https://github.com/hallazzang/daml.nvim' })
```

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  'hallazzang/daml.nvim',
  dependencies = { { 'nvim-treesitter/nvim-treesitter', branch = 'main' } },
  opts = {}, -- see Options
}
```

Don't lazy-load it with `ft = 'daml'`: the plugin itself detects the `daml` filetype.

Run `:TSInstall daml` once, and `:TSUpdate` after updating. Don't add `daml` to nvim-treesitter's
`install()` in `init.lua`: it runs before this plugin registers the parser.

## Language server

Requires `dpm` (Daml SDK 3.4+).

```lua
vim.lsp.enable('daml')
```

If the server exits with `Attempted to create a SubIde before initialization!`, run `dpm build --all` once.

`:DamlOpenScriptResults` opens the results (active contracts and transactions) of the script under the
cursor in a split that updates as you edit (see `run_scripts`). `q` closes it. For example:

```lua
vim.keymap.set('n', '<leader>dr', '<Cmd>DamlOpenScriptResults<CR>')
```

## Options

```lua
require('daml').setup({
  indent = true, -- auto-indentation
  run_scripts = 'change', -- update script results on changes (outside insert mode), or on 'save'
  close_with_source = false, -- close script results with their source buffer, and on :q from it
})
```
