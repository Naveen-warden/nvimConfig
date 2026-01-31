-- this allows the file to wrap by default on opening
vim.api.nvim_create_autocmd("BufReadPost", {
	pattern = "*",
	callback = function()
		vim.opt_local.wrap = true
		vim.opt_local.linebreak = true
		vim.opt_local.breakindent = true
		vim.opt_local.breakindentopt = "shift:2"
		-- vim.opt.showbreak = '↪ '
	end,
})
