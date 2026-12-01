local M = {}

local ns = vim.api.nvim_create_namespace('daml.results')
local bufs = {} -- virtual resource URI -> results buffer
local clients = {} -- virtual resource URI -> client id
local last = {} -- virtual resource URI -> last rendered result
local pending = {} -- virtual resource URI -> output held back by `run_scripts`

local span_groups = {
  ['da-hl-keyword'] = 'Keyword',
  ['da-hl-constructor'] = 'Constant',
  ['da-hl-error'] = 'DiagnosticError',
}
local entities = { amp = '&', lt = '<', gt = '>', quot = '"', apos = "'", nbsp = ' ' }

local function decode(s)
  return (s:gsub('&#(%d+);', function(n) return vim.fn.nr2char(tonumber(n)) end):gsub('&(%a+);', entities))
end

local function add(out, line, hls)
  table.insert(out.lines, line)
  for _, hl in ipairs(hls or {}) do
    table.insert(out.hls, { #out.lines - 1, hl[1], hl[2], hl[3] })
  end
end

-- Appends an HTML fragment as lines, highlighting the server's span classes and links.
local function add_html(out, html)
  html = html:gsub('<span class="tooltiptext">.-</span>', ''):gsub('\n', '')
  local line, hls, stack, pos = '', {}, {}, 1
  local function emit(text)
    text = decode(text)
    local group
    for i = #stack, 1, -1 do
      group = group or stack[i] or nil
    end
    if group and text ~= '' then
      table.insert(hls, { #line, #line + #text, group })
    end
    line = line .. text
  end
  while true do
    local s, e, close, tag, attrs = html:find('<(/?)(%w+)([^>]*)>', pos)
    emit(html:sub(pos, (s or 0) - 1))
    if not s then
      break
    end
    if tag == 'br' then
      add(out, line, hls)
      line, hls = '', {}
    elseif tag == 'span' or tag == 'a' then
      if close == '/' then
        table.remove(stack)
      else
        table.insert(stack, tag == 'a' and 'Underlined' or span_groups[attrs:match('class="([^"]*)"') or ''] or false)
      end
    end
    pos = e + 1
  end
  add(out, line, hls)
end

local function add_table(out, name, html)
  local rows = {}
  for attrs, row in html:gmatch('<tr([^>]*)>(.-)</tr>') do
    if not attrs:find('archived', 1, true) then
      local cells = {}
      for cell in row:gmatch('<t[hd][^>]*>(.-)</t[hd]>') do
        table.insert(cells, vim.trim(decode(cell:gsub('<span class="tooltiptext">.-</span>', ''):gsub('<[^>]+>', ''))))
      end
      table.insert(rows, cells)
    end
  end
  if #rows < 2 then
    return
  end
  local widths = {}
  for _, cells in ipairs(rows) do
    for i, cell in ipairs(cells) do
      widths[i] = math.max(widths[i] or 0, vim.fn.strdisplaywidth(cell))
    end
  end
  local function border(l, m, r)
    local parts = {}
    for i, w in ipairs(widths) do
      parts[i] = string.rep('─', w + 2)
    end
    local s = l .. table.concat(parts, m) .. r
    add(out, s, { { 0, #s, 'Delimiter' } })
  end

  add(out, name, { { 0, #name, 'Title' } })
  border('┌', '┬', '┐')
  for r, cells in ipairs(rows) do
    local line, hls = '│', { { 0, #'│', 'Delimiter' } }
    for i, w in ipairs(widths) do
      local cell = cells[i] or ''
      local group = r == 1 and 'Statement'
        or (i == 1 and 'Constant')
        or (#cell == 1 and 'Special')
        or (cell:match("^'.*'$") and 'String')
        or nil
      if group then
        table.insert(hls, { #line + 1, #line + 1 + #cell, group })
      end
      line = line .. ' ' .. cell .. string.rep(' ', w - vim.fn.strdisplaywidth(cell)) .. ' '
      table.insert(hls, { #line, #line + #'│', 'Delimiter' })
      line = line .. '│'
    end
    add(out, line, hls)
    if r == 1 then
      border('├', '┼', '┤')
    end
  end
  border('└', '┴', '┘')
  add(out, '')
end

local function render(html)
  local out = { lines = {}, hls = {} }
  local note = html:match('<div class="note" id="note">(.-)</div>')
  if note and vim.trim(decode(note:gsub('<[^>]+>', ''))) ~= '' then
    add_html(out, note)
    add(out, '')
  end
  html = html:gsub('<head>.-</head>', '')
  local tables = html:match('<div class="table">(.*)<div class="da%-code transaction">')
  local tx = html:match('<div class="da%-code transaction">(.*)</div>')
  if tables then
    local err = tables:match('^<span class="da%-hl%-error">.-</span>')
    if err then
      add_html(out, err)
      add(out, '')
    end
    for name, body in tables:gmatch('<h1>(.-)</h1><table>(.-)</table>') do
      add_table(out, decode(name), body)
    end
  end
  add_html(out, tx or html:match('<body[^>]*>(.*)</body>') or html)

  for row, line in ipairs(out.lines) do
    local s, label = line:match('^()%s*(%u[%l %-]+):%f[%s%z]')
    if label then
      local start = line:find(label, s, true) - 1
      table.insert(out.hls, { row - 1, start, start + #label + 1, 'Title', 100 })
    end
    if not line:find('│', 1, true) then
      for qs, qe in line:gmatch("()'[^']*'()") do
        table.insert(out.hls, { row - 1, qs - 1, qe - 1, 'String', 100 })
      end
    end
  end
  return out
end

local function set_lines(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

function M.show(title, uri, client_id, src)
  local buf = bufs[uri]
  if buf and vim.api.nvim_buf_is_valid(buf) then
    local win = vim.fn.bufwinid(buf)
    if win ~= -1 then
      vim.api.nvim_set_current_win(win)
    else
      vim.cmd('botright vsplit')
      vim.api.nvim_win_set_buf(0, buf)
    end
    return
  end

  src = src or vim.api.nvim_get_current_buf()
  buf = vim.api.nvim_create_buf(false, true)
  bufs[uri], clients[uri] = buf, client_id
  vim.api.nvim_buf_set_name(buf, title)
  vim.bo[buf].bufhidden = 'wipe'
  set_lines(buf, { 'Running ' .. title .. '...' })
  vim.keymap.set('n', 'q', '<Cmd>close<CR>', { buffer = buf })
  vim.cmd('botright vsplit')
  vim.api.nvim_win_set_buf(0, buf)
  vim.wo.wrap = false

  local close_with_src = vim.api.nvim_create_autocmd('BufUnload', {
    buffer = src,
    once = true,
    callback = function()
      vim.schedule(function()
        if require('daml').config.close_with_source and vim.api.nvim_buf_is_valid(buf) then
          vim.api.nvim_buf_delete(buf, { force = true })
        end
      end)
    end,
  })
  local client = vim.lsp.get_client_by_id(client_id)
  vim.api.nvim_create_autocmd('BufWipeout', {
    buffer = buf,
    callback = function()
      pcall(vim.api.nvim_del_autocmd, close_with_src)
      bufs[uri], clients[uri], last[uri], pending[uri] = nil, nil, nil, nil
      if client and not client:is_stopped() then
        client:notify('textDocument/didClose', { textDocument = { uri = uri } })
      end
    end,
  })
  if client then
    client:notify('textDocument/didOpen', { textDocument = { uri = uri, languageId = '', version = 1, text = '' } })
  end
end

local function draw(uri, out)
  local buf = bufs[uri]
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then
    return
  end
  set_lines(buf, out.lines)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, hl in ipairs(out.hls) do
    vim.api.nvim_buf_set_extmark(buf, ns, hl[1], hl[2], { end_col = hl[3], hl_group = hl[4], priority = hl[5] })
  end
end

-- The server re-runs scripts on every change; `run_scripts` decides when results are shown.
local function ready()
  if require('daml').config.run_scripts == 'save' then
    return not vim.iter(vim.api.nvim_list_bufs()):any(function(b)
      return vim.bo[b].filetype == 'daml' and vim.bo[b].modified
    end)
  end
  return not vim.api.nvim_get_mode().mode:match('^[iR]')
end

local function present(uri, out)
  if ready() then
    pending[uri] = nil
    draw(uri, out)
  else
    pending[uri] = out
  end
end

local function flush()
  for uri, out in pairs(pending) do
    pending[uri] = nil
    draw(uri, out)
  end
end

function M.update(uri, html)
  last[uri] = render(html)
  present(uri, last[uri])
end

-- Shown above the last result, e.g. when the script's file no longer compiles.
function M.note(uri, html)
  local text = vim.trim(decode(html:gsub('<[^>]+>', ''):gsub('%s+', ' ')))
  local out = { lines = {}, hls = {} }
  if text ~= '' then
    add(out, text, { { 0, #text, 'DiagnosticError' } })
    add(out, '')
  end
  local prev = last[uri] or { lines = {}, hls = {} }
  for _, line in ipairs(prev.lines) do
    add(out, line)
  end
  local offset = #out.lines - #prev.lines
  for _, hl in ipairs(prev.hls) do
    table.insert(out.hls, { hl[1] + offset, hl[2], hl[3], hl[4], hl[5] })
  end
  present(uri, out)
end

-- Opens the results of the script whose top-level declaration contains the cursor.
function M.open_at_cursor()
  local bufnr = vim.api.nvim_get_current_buf()
  local name
  if pcall(function() vim.treesitter.get_parser(bufnr):parse() end) then
    local node = vim.treesitter.get_node({ bufnr = bufnr })
    while node and node:parent() and node:parent():type() ~= 'declarations' do
      node = node:parent()
    end
    local name_node = node and node:field('name')[1]
    name = name_node and vim.treesitter.get_node_text(name_node, bufnr)
  end
  local client = vim.lsp.get_clients({ bufnr = bufnr, name = 'daml' })[1]
  local function not_found()
    vim.notify('daml.nvim: no Daml script at the cursor', vim.log.levels.WARN)
  end
  if not (name and client) then
    return not_found()
  end
  -- The server lists scripts as code lenses.
  client:request('textDocument/codeLens', { textDocument = { uri = vim.uri_from_bufnr(bufnr) } }, function(_, lenses)
    for _, lens in ipairs(lenses or {}) do
      local cmd = lens.command
      if cmd and cmd.command == 'daml.showResource' and cmd.arguments[1] == 'Script: ' .. name then
        return M.show(cmd.arguments[1], cmd.arguments[2], client.id, bufnr)
      end
    end
    not_found()
  end, bufnr)
end

local group = vim.api.nvim_create_augroup('daml.results', {})
vim.api.nvim_create_autocmd('InsertLeave', {
  group = group,
  callback = function()
    if require('daml').config.run_scripts == 'change' then
      flush()
    end
  end,
})
-- With `close_with_source`, don't let results views keep Nvim open after :q.
vim.api.nvim_create_autocmd('QuitPre', {
  group = group,
  callback = function()
    if not require('daml').config.close_with_source then
      return
    end
    -- Close our views if no regular file window would remain; sidebars handle themselves.
    local cur = vim.api.nvim_get_current_win()
    local views, regular = {}, false
    for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local b = vim.api.nvim_win_get_buf(w)
      if vim.tbl_contains(vim.tbl_values(bufs), b) then
        if w ~= cur then
          table.insert(views, w)
        end
      elseif w ~= cur and vim.bo[b].buftype == '' and vim.api.nvim_win_get_config(w).relative == '' then
        regular = true
      end
    end
    if not regular then
      for _, w in ipairs(views) do
        vim.api.nvim_win_close(w, true)
      end
    end
  end,
})
vim.api.nvim_create_autocmd('BufWritePost', {
  group = group,
  pattern = '*.daml',
  callback = function()
    if ready() then
      flush()
    end
  end,
})

return M
