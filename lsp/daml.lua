---@type vim.lsp.Config
return {
  cmd = { 'dpm', 'damlc', 'multi-ide' },
  filetypes = { 'daml' },
  root_markers = { 'multi-package.yaml', 'daml.yaml', '.git' },
  on_init = function(client)
    -- Advertised by multi-ide but unsupported.
    client.server_capabilities.semanticTokensProvider = nil
  end,
}
