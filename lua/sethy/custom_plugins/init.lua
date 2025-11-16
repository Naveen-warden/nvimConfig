local move_to_tab = require 'sethy.custom_plugins.move-to-tab'
vim.keymap.set('n', '<leader>mt', move_to_tab.move_to_tab)

local session_manager = require 'sethy.custom_plugins.session_manager'
vim.keymap.set('n', '<leader>ss', function() session_manager.save() end, { desc = 'Save project session' })
vim.keymap.set('n', '<leader>sl', function() session_manager.load() end, { desc = 'Load project session' })
vim.keymap.set('n', '<leader>sd', function() session_manager.delete() end, { desc = 'Delete project session' })
