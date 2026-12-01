local M = {}

-- The tree-sitter-daml revision this plugin is tested with.
M.url = 'https://github.com/hallazzang/tree-sitter-daml'
M.rev = '4a8755a45713e3cffea57d07d6affa448060d4c7'

-- Plugin root: <root>/lua/daml.lua
local root = vim.fs.dirname(vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2)))

local function run(cmd, cwd)
  local r = vim.system(cmd, { cwd = cwd, text = true }):wait()
  if r.code ~= 0 then
    error(('daml.nvim: `%s` failed:\n%s'):format(table.concat(cmd, ' '), r.stderr), 0)
  end
end

--- Fetch tree-sitter-daml at `M.rev`, compile it into `<root>/parser/daml.so`,
--- and copy its queries into `<root>/queries/daml/`.
function M.install()
  local src = vim.fn.tempname()
  vim.fn.mkdir(src, 'p')
  local ok, err = pcall(function()
    vim.notify('daml.nvim: fetching tree-sitter-daml...')
    run({ 'git', 'init', '--quiet' }, src)
    run({ 'git', 'fetch', '--quiet', '--depth', '1', M.url, M.rev }, src)
    run({ 'git', 'checkout', '--quiet', 'FETCH_HEAD' }, src)

    vim.notify('daml.nvim: compiling parser...')
    vim.fn.mkdir(root .. '/parser', 'p')
    run({
      vim.env.CC or 'cc', '-o', root .. '/parser/daml.so', '-shared', '-fPIC', '-Os',
      '-I', 'src', 'src/parser.c', 'src/scanner.c',
    }, src)

    vim.fn.mkdir(root .. '/queries/daml', 'p')
    for _, name in ipairs({ 'highlights', 'locals', 'injections' }) do
      local dst = ('%s/queries/daml/%s.scm'):format(root, name)
      assert(vim.uv.fs_copyfile(('%s/queries/%s.scm'):format(src, name), dst))
    end
  end)
  vim.fn.delete(src, 'rf')
  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  vim.notify('daml.nvim: parser installed, reopen Daml buffers to highlight them')
end

return M
