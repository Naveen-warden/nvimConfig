return {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
        "hrsh7th/cmp-nvim-lsp",
        { "antosha417/nvim-lsp-file-operations", config = true },
    },
    config = function()
        local homedir = (vim.uv or vim.loop).os_homedir()

        ---@param root? string
        ---@param filename string
        local function avoid_homedir_root(root, filename)
            if not root or root == "" then
                return nil
            end
            if homedir and root == homedir then
                return vim.fs.dirname(filename)
            end
            return root
        end

        local function mason_cmd(bin)
            local p = vim.fn.stdpath("data") .. "/mason/bin/" .. bin
            if vim.fn.executable(p) == 1 then
                return p
            end
            return bin
        end

        -- NOTE: LSP Keybinds
        vim.api.nvim_create_autocmd("LspAttach", {
            group = vim.api.nvim_create_augroup("UserLspConfig", {}),
            callback = function(ev)
                -- Buffer local mappings
                local opts = { buffer = ev.buf, silent = true }

                -- Keymaps
                opts.desc = "Show LSP references"
                vim.keymap.set("n", "gR", "<cmd>Telescope lsp_references<CR>", opts)

                opts.desc = "Go to declaration"
                vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)

                opts.desc = "Show LSP definitions"
                vim.keymap.set("n", "gd", "<cmd>Telescope lsp_definitions<CR>", opts)

                opts.desc = "Show LSP implementations"
                vim.keymap.set("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts)

                opts.desc = "Show LSP type definitions"
                vim.keymap.set("n", "gt", "<cmd>Telescope lsp_type_definitions<CR>", opts)

                opts.desc = "See available code actions"
                vim.keymap.set({ "n", "v" }, "<leader>vca", function()
                    vim.lsp.buf.code_action()
                end, opts)

                opts.desc = "Smart rename"
                vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

                opts.desc = "Show buffer diagnostics"
                vim.keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts)

                opts.desc = "Show line diagnostics"
                vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts)

                opts.desc = "Show documentation for what is under cursor"
                vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)

                opts.desc = "Restart LSP"
                vim.keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts)

                vim.keymap.set("i", "<C-h>", function()
                    vim.lsp.buf.signature_help()
                end, opts)

                -- Enhanced code actions: quick access to common actions
                vim.keymap.set({ "n", "v" }, "<leader>a", function()
                    vim.lsp.buf.code_action()
                end, { buffer = ev.buf, silent = true, desc = "Code Action (general)" })

                -- Organize imports (TS/JS)
                local function organize_imports(bufnr)
                    bufnr = bufnr or ev.buf
                    local params = vim.lsp.util.make_range_params()
                    local context = { diagnostics = vim.diagnostic.get(bufnr) }
                    local results = vim.lsp.buf_request_sync(bufnr, "textDocument/codeAction",
                        { range = params.range, context = context }, 1000)
                    if not results then
                        vim.notify("No code actions available", vim.log.levels.INFO)
                        return
                    end
                    local actions = {}
                    for _, res in pairs(results) do
                        if res and res.result then
                            for _, a in ipairs(res.result) do table.insert(actions, a) end
                        end
                    end
                    local target
                    for _, a in ipairs(actions) do
                        local kind = (a.kind or ""):lower()
                        local title = (a.title or ""):lower()
                        if kind:find("source.organizeimports") or title:find("organize imports") then
                            target = a
                            break
                        end
                    end
                    if target then
                        if target.edit then vim.lsp.util.apply_workspace_edit(target.edit, bufnr) end
                        if target.command then vim.lsp.buf.execute_command(target.command) end
                        vim.notify("Organized imports", vim.log.levels.INFO)
                    else
                        vim.notify("No organize imports action found", vim.log.levels.INFO)
                    end
                end

                vim.keymap.set("n", "<leader>ai", function() organize_imports(ev.buf) end,
                    { buffer = ev.buf, silent = true, desc = "Organize Imports" })
            end,
        })

        -- Define sign icons for each severity
        local signs = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.HINT] = "󰠠 ",
            [vim.diagnostic.severity.INFO] = " ",
        }

        -- Set diagnostic config
        vim.diagnostic.config({
            signs = {
                text = signs,
            },
            virtual_text = true,
            underline = true,
            -- Show diagnostics while typing (fast feedback)
            update_in_insert = true,
        })

        -- Setup servers
        local cmp_nvim_lsp = require("cmp_nvim_lsp")
        local capabilities = cmp_nvim_lsp.default_capabilities()

        local function disable_lsp_formatting(client)
            client.server_capabilities.documentFormattingProvider = false
            client.server_capabilities.documentRangeFormattingProvider = false
        end

        -- Global LSP settings (applied to all servers)
        vim.lsp.config('*', {
            capabilities = capabilities,
            flags = {
                -- Lower = more responsive diagnostics; higher = less CPU
                debounce_text_changes = 250,
            },
        })

        -- Configure and enable LSP servers
        -- lua_ls
        vim.lsp.config("lua_ls", {
            root_dir = function(bufnr, on_dir)
                local fname = vim.api.nvim_buf_get_name(bufnr)
                if fname == nil or fname == "" then
                    return
                end

                local root = vim.fs.root(fname, {
                    ".luarc.json",
                    ".luarc.jsonc",
                    ".stylua.toml",
                    "stylua.toml",
                    ".git",
                })
                on_dir(avoid_homedir_root(root, fname) or vim.fs.dirname(fname))
            end,
            settings = {
                Lua = {
                    diagnostics = {
                        globals = { "vim" },
                    },
                    completion = {
                        callSnippet = "Replace",
                    },
                    workspace = {
                        library = {
                            [vim.fn.expand("$VIMRUNTIME/lua")] = true,
                            [vim.fn.stdpath("config") .. "/lua"] = true,
                        },
                    },
                },
            },
        })
        vim.lsp.enable("lua_ls")

        -- emmet_ls
        vim.lsp.config("emmet_ls", {
            filetypes = {
                "html", "typescriptreact", "javascriptreact", "css", "sass", "scss", "less", "svelte",
            },
        })
        vim.lsp.enable("emmet_ls")

        -- vtsls (TypeScript/JavaScript)
        vim.lsp.config("vtsls", {
            cmd = { mason_cmd("vtsls"), "--stdio" },
            filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
            root_dir = function(bufnr, on_dir)
                local fname = vim.api.nvim_buf_get_name(bufnr)
                if fname == nil or fname == "" then
                    return
                end

                local root = vim.fs.root(fname, { "tsconfig.json", "jsconfig.json", "package.json", ".git" })
                on_dir(avoid_homedir_root(root, fname) or vim.fs.dirname(fname))
            end,
            on_attach = function(client)
                disable_lsp_formatting(client)

                -- Semantic tokens can be expensive on large TS projects; Treesitter covers highlighting.
                client.server_capabilities.semanticTokensProvider = nil
            end,
            settings = {
                vtsls = {
                    autoUseWorkspaceTsdk = true,

                    -- Reduce completion payload + client-side filtering work
                    experimental = {
                        completion = {
                            enableServerSideFuzzyMatch = true,
                            entriesLimit = 200,
                        },
                    },
                },
                typescript = {
                    -- Prefer speed on weaker CPUs
                    tsserver = {
                        maxTsServerMemory = 4096,

                        -- Avoid heavy whole-project diagnostics; focus on open files.
                        experimental = {
                            enableProjectDiagnostics = false,
                        },
                    },
                    suggest = {
                        autoImports = false,
                    },
                    preferences = {
                        includeCompletionsForModuleExports = true,
                        includeCompletionsForImportStatements = true,
                        includePackageJsonAutoImports = "off",
                    },

                    inlayHints = {
                        parameterNames = { enabled = "none" },
                        parameterTypes = { enabled = false },
                        variableTypes = { enabled = false },
                        propertyDeclarationTypes = { enabled = false },
                        functionLikeReturnTypes = { enabled = false },
                        enumMemberValues = { enabled = false },
                    },
                },
                javascript = {
                    tsserver = {
                        experimental = {
                            enableProjectDiagnostics = false,
                        },
                    },
                    preferences = {
                        includeCompletionsForModuleExports = true,
                        includeCompletionsForImportStatements = true,
                        includePackageJsonAutoImports = "off",
                    },
                    suggest = {
                        autoImports = false,
                    },
                    inlayHints = {
                        parameterNames = { enabled = "none" },
                        parameterTypes = { enabled = false },
                        variableTypes = { enabled = false },
                        propertyDeclarationTypes = { enabled = false },
                        functionLikeReturnTypes = { enabled = false },
                        enumMemberValues = { enabled = false },
                    },
                },
            },
        })
        vim.lsp.enable("vtsls")

        -- html
        vim.lsp.config("html", {
            capabilities = capabilities,
        })
        vim.lsp.enable("html")

        -- css
        vim.lsp.config("cssls", {
            capabilities = capabilities,
        })
        vim.lsp.enable("cssls")

        -- tailwindcss
        vim.lsp.config("tailwindcss", {
            root_dir = function(bufnr, on_dir)
                local fname = vim.api.nvim_buf_get_name(bufnr)
                if fname == nil or fname == "" then
                    return
                end

                local root = vim.fs.root(fname, {
                    "tailwind.config.js",
                    "tailwind.config.cjs",
                    "tailwind.config.ts",
                    "postcss.config.js",
                    "postcss.config.cjs",
                    "package.json",
                    ".git",
                })
                if not root then
                    return
                end
                on_dir(avoid_homedir_root(root, fname) or root)
            end,
            filetypes = {
                "html",
                "css",
                "scss",
                "javascript",
                "javascriptreact",
                "typescript",
                "typescriptreact",
                "svelte",
            },
        })
        vim.lsp.enable("tailwindcss")

        -- marksman (markdown)
        vim.lsp.enable("marksman")

        -- gopls
        vim.lsp.config("gopls", {
            settings = {
                gopls = {
                    analyses = { unusedparams = true },
                    staticcheck = true,
                    gofumpt = true,
                },
            },
        })
        vim.lsp.enable("gopls")
    end,
}
