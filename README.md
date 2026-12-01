# daml.nvim

Minimal [Daml](https://github.com/digital-asset/daml) support for Neovim 0.12+:

- `*.daml` filetype detection
- Syntax highlighting with [tree-sitter-daml](https://github.com/hallazzang/tree-sitter-daml)

## Install

Requires `git` and a C compiler (`cc`, or set `$CC`).

With `vim.pack`:

```lua
vim.pack.add({ 'https://github.com/hallazzang/daml.nvim' })
```

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ 'hallazzang/daml.nvim', build = ':DamlInstall' }
```

Then run `:DamlInstall` once, and again after updating the plugin. It fetches the pinned
tree-sitter-daml revision, compiles it into `parser/daml.so` inside the plugin directory, and copies
its queries into `queries/daml/`.
