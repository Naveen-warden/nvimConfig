local M = {}

M.session_dir = vim.fn.stdpath('data') .. '/sessions/'

-- Find the project root by looking for a .git directory, else fall back to CWD
local function find_project_root()
  local dir = vim.fn.getcwd()
  local root = dir
  while root and root ~= '/' do
    if vim.fn.isdirectory(root .. '/.git') == 1 then
      return root
    end
    local parent = vim.fn.fnamemodify(root, ':h')
    if parent == root then break end
    root = parent
  end
  return dir
end

M.session_file = function()
  local root = find_project_root()
  local session_name = root:gsub('[\\/]', '%%')
  return M.session_dir .. session_name .. '.vim'
end

local function ensure_session_dir()
  if vim.fn.isdirectory(M.session_dir) == 0 then
    vim.fn.mkdir(M.session_dir, 'p')
  end
end

function M.save()
  ensure_session_dir()
  vim.cmd('mksession!' .. vim.fn.fnameescape(M.session_file()))
  vim.notify('session saved', vim.log.levels.INFO)
end

function M.load()
  local session_path = M.session_file()
  if vim.fn.filereadable(session_path) == 1 then
    vim.cmd('silent! source' .. vim.fn.fnameescape(session_path))
    vim.notify('session loaded:' .. session_path, vim.log.levels.INFO)
  else
    vim.notify('No session found for current project', vim.log.levels.ERROR)
  end
end

function M.delete()
  local session_path = M.session_file()
  if vim.fn.delete(session_path) == 0 then
    vim.notify('session deleted:' .. session_path, vim.log.levels.INFO)
  else
    vim.notify('No session found for current project', vim.log.levels.ERROR)
  end
end

function M.setup()
  local set = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
  end
  set('n', '<leader>ss', M.save, 'Save project session')
  set('n', '<leader>sl', M.load, 'Load project session')
  set('n', '<leader>sd', M.delete, 'Delete project session')
end

M.setup()

return M
