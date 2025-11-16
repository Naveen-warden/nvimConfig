local M = {}
function M.move_to_tab()
  local buf = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()

  if not vim.api.nvim_buf_is_valid(buf) then
    vim.notify('Invalid buffer', vim.log.levels.ERROR)
    return
  end

  -- Save current buffer name (optional)
  local name = vim.api.nvim_buf_get_name(buf)
  vim.cmd 'tabnew'
  vim.api.nvim_set_current_buf(buf)
  -- Close old window
  vim.api.nvim_set_current_win(win)
  vim.cmd 'close'
  vim.notify('Moved buffer to new tab: ' .. (name ~= '' and name or '[No Name]'))
end

return M
