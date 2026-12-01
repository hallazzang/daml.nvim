# daml.nvim

Minimal [Daml](https://github.com/digital-asset/daml) support for Neovim 0.12+:

- `*.daml` filetype detection
- Syntax highlighting with [tree-sitter-daml](https://github.com/hallazzang/tree-sitter-daml)

## Install

Requires [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) (`main` branch) and its
requirements.

With `vim.pack`:

```lua
vim.pack.add({ 'https://github.com/hallazzang/daml.nvim' })
```

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ 'hallazzang/daml.nvim' }
```

Then install the parser with `:TSInstall daml`. After updating this plugin, run `:TSUpdate` to get the
tree-sitter-daml version it pins.
