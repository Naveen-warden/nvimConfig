return {
	"stevearc/conform.nvim",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local conform = require("conform")
		local function prettier_root(bufnr)
			local name = vim.api.nvim_buf_get_name(bufnr)
			if name == nil or name == "" then
				return vim.loop.cwd()
			end
			return vim.fs.root(name, {
				".prettierrc",
				".prettierrc.json",
				".prettierrc.yml",
				".prettierrc.yaml",
				".prettierrc.js",
				".prettierrc.cjs",
				"prettier.config.js",
				"prettier.config.cjs",
				"package.json",
				".git",
			}) or vim.fs.dirname(name)
		end

		local prettier_fts = {
			"javascript",
			"typescript",
			"javascriptreact",
			"typescriptreact",
			"css",
			"scss",
			"less",
			"html",
			"svelte",
			"json",
			"yaml",
			"markdown",
			"markdown.mdx",
			"graphql",
			"liquid",
		}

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
				javascript = { "prettierd", "prettier" },
				typescript = { "prettierd", "prettier" },
				javascriptreact = { "prettierd", "prettier" },
				typescriptreact = { "prettierd", "prettier" },
				css = { "prettierd", "prettier" },
				scss = { "prettierd", "prettier" },
				less = { "prettierd", "prettier" },
				html = { "prettierd", "prettier" },
				svelte = { "prettierd", "prettier" },
				json = { "prettierd", "prettier" },
				yaml = { "prettierd", "prettier" },
				graphql = { "prettierd", "prettier" },
				liquid = { "prettierd", "prettier" },
				lua = { "stylua" },
				markdown = { "prettierd", "prettier", "markdown-toc" },
			},
			format_on_save = function(bufnr)
				local ft = vim.bo[bufnr].filetype
				local use_prettier = vim.tbl_contains(prettier_fts, ft)
				return {
					lsp_fallback = not use_prettier,
					async = false,
					timeout_ms = 2000,
				}
			end,
		})

		-- Ensure Prettier respects project .prettierrc by running in project root.
		conform.formatters.prettier = vim.tbl_deep_extend("force", conform.formatters.prettier or {}, {
			cwd = function(_, ctx)
				return prettier_root(ctx.buf)
			end,
		})
		conform.formatters.prettierd = vim.tbl_deep_extend("force", conform.formatters.prettierd or {}, {
			cwd = function(_, ctx)
				return prettier_root(ctx.buf)
			end,
		})
		conform.formatters.shfmt = {
			prepend_args = { "-i", "4" },
		}

		-- Optional: quick manual format via leader
		vim.keymap.set({ "n", "v" }, "<leader>mp", function()
			require("conform").format({
				lsp_fallback = true,
				async = false,
				timeout_ms = 2000,
			})
		end, { desc = "Format whole file or range (in visual mode) with" })
	end,
}
