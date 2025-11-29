return {
	"stevearc/conform.nvim",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local conform = require("conform")

		conform.setup({
			formatters = {
				["markdown-toc"] = {
					condition = function(_, ctx)
						for _, line in ipairs(vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false)) do
							if line:find("<!%-%- toc %-%>") then
								return true
							end
						end
					end,
				},
				["markdownlint-cli2"] = {
					condition = function(_, ctx)
						local diag = vim.tbl_filter(function(d)
							return d.source == "markdownlint"
						end, vim.diagnostic.get(ctx.buf))
						return #diag > 0
					end,
				},
			},
			formatters_by_ft = {
				javascript = { "prettier" },
				typescript = { "prettier" },
				javascriptreact = { "prettier" },
				typescriptreact = { "prettier" },
				css = { "prettier" },
				html = { "prettier" },
				svelte = { "prettier" },
				json = { "prettier" },
				yaml = { "prettier" },
				graphql = { "prettier" },
				liquid = { "prettier" },
				lua = { "stylua" },
				markdown = { "prettier" , "markdown-toc" },
			},
			-- format_on_save = {
			-- 	lsp_fallback = true,
			-- 	async = false,
			-- 	timeout_ms = 1000,
			-- },
		})

		-- Ensure Prettier respects project .prettierrc by not hardcoding those options here
		conform.formatters.prettier = {
			args = {
				"--stdin-filepath",
				"$FILENAME",
			},
		}
		conform.formatters.shfmt = {
			prepend_args = { "-i", "4" },
		}

		-- Auto format on save: Prettier first, fallback to LSP if needed
		vim.api.nvim_create_augroup("FormatOnSaveSethy", { clear = false })
		vim.api.nvim_create_autocmd("BufWritePre", {
			group = vim.api.nvim_create_augroup("FormatOnSaveSethy", { clear = false }),
			pattern = "*",
			callback = function()
				local ft = vim.bo.filetype
				local prettier_supported = false
				local prettier_list = { "javascript","typescript","javascriptreact","typescriptreact","css","html","json","yaml","markdown","markdown.mdx","vue","svelte","scss","less","sass" }
				for _, t in ipairs(prettier_list) do
					if t == ft then prettier_supported = true; break end
				end
				if prettier_supported then
					local ok = pcall(function()
						require("conform").format({ lsp_fallback = false, async = false, timeout_ms = 1000 })
					end)
					if ok then
						vim.notify("Formatted via Prettier (Conform)", vim.log.levels.INFO)
						return
					end
				end

				-- Fallback to LSP if prettier is not available or failed
				local clients = vim.lsp.get_active_clients({ bufnr = vim.api.nvim_get_current_buf() })
				local can_format = false
				for _, c in ipairs(clients or {}) do
					if c.server_capabilities and c.server_capabilities.documentFormattingProvider then
						can_format = true
						break
					end
				end
				if can_format then
					vim.lsp.buf.format({ timeout_ms = 2000 })
					vim.notify("Formatted via LSP", vim.log.levels.INFO)
				else
					vim.notify("No formatter available for this buffer", vim.log.levels.INFO)
				end
			end,
		})

		-- Optional: quick manual format via leader
		vim.keymap.set({ "n", "v" }, "<leader>mp", function()
			require("conform").format({
				lsp_fallback = true,
				async = false,
				timeout_ms = 1000,
			})
		end, { desc = "Format whole file or range (in visual mode) with" })
	end,
}
