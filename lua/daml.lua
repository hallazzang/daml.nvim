local M = {}

M.config = { indent = true, run_scripts = 'change', close_with_source = false }

function M.setup(opts)
  M.config = vim.tbl_deep_extend('force', M.config, opts or {})
end

local openers = { 'do', 'where', 'with', 'of', 'let', 'catch' }

local function code(lnum)
  return (vim.fn.getline(lnum):gsub('%s*%-%-%s.*$', ''):gsub('%s*%-%-$', ''):gsub('%s+$', ''))
end

local function is_block_head(line)
  return line:match('^%s*template%s') or line:match('^%s*exception%s')
    or line:match('^%s*choice%s') or line:match('^%s*%l+consuming%s+choice%s')
end

-- Indent of `where`/`controller` closing the `with` of the enclosing template, exception or choice.
local function closer_indent(lnum)
  for l = lnum - 1, 1, -1 do
    local line = vim.fn.getline(l)
    if is_block_head(line) then
      return vim.fn.indent(l) + vim.fn.shiftwidth()
    elseif line:match('^%S') then
      return nil
    end
  end
end

local function new_line_indent(lnum)
  local prev = vim.fn.prevnonblank(lnum - 1)
  if prev == 0 then
    return 0
  end
  local indent = vim.fn.indent(prev)
  local line = code(prev)
  if line:match('^module%s') then
    return indent
  end
  for _, kw in ipairs(openers) do
    if line:match('%f[%w_\']' .. kw .. '$') then
      return indent + vim.fn.shiftwidth()
    end
  end
  if line:match('[^=]=$') or line:match('%->$') or is_block_head(line) then
    return indent + vim.fn.shiftwidth()
  end
  return indent
end

function M.indentexpr()
  local lnum = vim.v.lnum
  local word = vim.fn.getline(lnum):match("^%s*([%w_']+)")
  if not word then
    return new_line_indent(lnum)
  end
  if word == 'where' or word == 'controller' then
    local prev = vim.fn.prevnonblank(lnum - 1)
    if not (word == 'controller' and prev > 0 and code(prev):match('%f[%w_\']where$')) then
      return closer_indent(lnum) or vim.fn.indent(lnum)
    end
  elseif word:match('^where') or word:match('^controller') then
    return new_line_indent(lnum)
  end
  return vim.fn.indent(lnum)
end

return M
