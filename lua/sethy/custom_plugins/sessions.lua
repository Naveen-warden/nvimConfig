local M = {}
M.session_dir = vim.fn.stdpath 'data' .. '/sessions/'

M.session_file = function()
  local cwd = vim.fn.getcwd()
  local session_name = cwd:gsub('/', '%%') --replace slashes with %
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
  if vim.fn.filereadable(session_path) then
    vim.cmd('silent! source' .. vim.fn.fnameescape(session_path))
    vim.notify('session loaded:' .. session_path, vim.log.levels.INFO)
  end
end

function M.delete()
  local session_path = M.session_file()
  if vim.fn.delete(session_path) == 0 then
    vim.notify('session deleted:' .. session_path, vim.log.levels.INFO)
  else
    vim.notify('No session found for current directory', vim.log.levels.ERROR)
  end
end
M.save()

return M
