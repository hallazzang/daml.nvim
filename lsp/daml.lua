---@type vim.lsp.Config
return {
  cmd = { 'dpm', 'damlc', 'multi-ide' },
  filetypes = { 'daml' },
  root_markers = { 'multi-package.yaml', 'daml.yaml', '.git' },
  on_init = function(client)
    -- Advertised by multi-ide but unsupported.
    client.server_capabilities.semanticTokensProvider = nil
  end,
  on_attach = function(_, bufnr)
    vim.lsp.codelens.enable(true, { bufnr = bufnr })
  end,
  commands = {
    ['daml.showResource'] = function(command, ctx)
      require('daml.results').show(command.arguments[1], command.arguments[2], ctx.client_id)
    end,
  },
  handlers = {
    ['daml/virtualResource/didChange'] = function(_, result)
      require('daml.results').update(result.uri, result.contents)
    end,
    ['daml/virtualResource/note'] = function(_, result)
      require('daml.results').note(result.uri, result.note)
    end,
  },
}
