return {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
        -- Keybinds
        vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Actions" })
        vim.keymap.set("v", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Actions" })
        vim.keymap.set("n", "<leader>gd", vim.lsp.buf.definition, { desc = "Definition" })
        vim.keymap.set("n", "<leader>gi", vim.lsp.buf.incoming_calls, { desc = "Incoming calls " })
        vim.keymap.set("n", "<leader>gr", vim.lsp.buf.references, { desc = "References" })
        vim.keymap.set("n", "<leader>rr", vim.lsp.buf.rename, { desc = "Rename" })
        vim.keymap.set("n", "<leader>ih", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
        end, { desc = "Toggle Inlay Hints" })

        local capabilities = require("blink.cmp").get_lsp_capabilities()

        vim.api.nvim_create_autocmd("LspAttach", {
            group = vim.api.nvim_create_augroup("magical-lsp-attach", { clear = true }),
            callback = function(ev)
                local client = vim.lsp.get_client_by_id(ev.data.client_id)
                if client and client:supports_method("textDocument/inlayHint") then
                    vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
                end
            end,
        })

        vim.diagnostic.config({
            virtual_lines = { current_line = true },
            virtual_text = false,
            signs = true,
            underline = true,
            update_in_insert = false,
            severity_sort = true,
            float = { source = "if_many", border = "rounded" },
        })

        vim.lsp.config("*", {
            capabilities = capabilities,
        })

        vim.lsp.config("ts_ls", {
            settings = {
                typescript = {
                    inlayHints = {
                        includeInlayParameterNameHints = "all", -- or "literals"
                        includeInlayParameterNameHintsWhenArgumentMatchesName = true,
                        includeInlayFunctionParameterTypeHints = true,
                        includeInlayVariableTypeHints = true,
                        includeInlayPropertyDeclarationTypeHints = true,
                        includeInlayFunctionLikeReturnTypeHints = true,
                        includeInlayEnumMemberValueHints = true,
                    },
                },
            }
        })

        vim.lsp.config("rust_analyzer", {
            settings = {
                ["rust-analyzer"] = {
                    diagnostics = { disabled = { "inactive-code" } },
                    check = { command = "clippy" },
                    cargo = { allFeatures = true },
                    inlayHints = {
                        bindingModeHints = { enable = true },
                        chainingHints = { enable = true },
                        closingBraceHints = { enable = true, minLines = 25 },
                        closureCaptureHints = { enable = false },
                        closureReturnTypeHints = { enable = "always" },
                        discriminantHints = { enable = "always" },
                        implicitDrops = { enable = false },
                        implicitSizedBoundHints = { enable = false },
                        lifetimeElisionHints = { enable = true }
                    },
                },
            },
        })

        vim.lsp.config('lua_ls', {
            on_init = function(client)
                if client.workspace_folders then
                    local path = client.workspace_folders[1].name
                    if
                        path ~= vim.fn.stdpath('config')
                        and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc'))
                    then
                        return
                    end
                end

                client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
                    runtime = {
                        -- Tell the language server which version of Lua you're using (most
                        -- likely LuaJIT in the case of Neovim)
                        version = 'LuaJIT',
                        -- Tell the language server how to find Lua modules same way as Neovim
                        -- (see `:h lua-module-load`)
                        path = {
                            'lua/?.lua',
                            'lua/?/init.lua',
                        },
                    },
                    -- Make the server aware of Neovim runtime files
                    workspace = {
                        checkThirdParty = false,
                        library = {
                            vim.env.VIMRUNTIME,
                            -- For LSP Settings Type Annotations: https://github.com/neovim/nvim-lspconfig#lsp-settings-type-annotations
                            vim.api.nvim_get_runtime_file("lua/lspconfig", false)[1],
                            -- Depending on the usage, you might want to add additional paths
                            -- here.
                            -- '${3rd}/luv/library',
                            -- '${3rd}/busted/library',
                        },
                        -- Or pull in all of 'runtimepath'.
                        -- NOTE: this is a lot slower and will cause issues when working on
                        -- your own configuration.
                        -- See https://github.com/neovim/nvim-lspconfig/issues/3189
                        -- library = vim.api.nvim_get_runtime_file('', true),
                    },
                })
            end,
            settings = {
                Lua = {},
            },
        })

        vim.lsp.config("clangd", {
            cmd = { "clangd", "--fallback-style=LLVM" },
        })

        vim.lsp.config("hls", {
            -- settings = { haskell = { formattingProvider = "" } },
        })

        local venv = os.getenv("VIRTUAL_ENV")
        local python_path = venv and (venv .. "/bin/python") or "python3"

        vim.lsp.config("basedpyright", {
            settings = { python = { pythonPath = python_path } },
        })

        vim.lsp.config("emmet_ls", {
            filetypes = { "html", "javascriptreact", "typescriptreact" },
        })

        vim.lsp.enable({
            "marksman",
            "kotlin_language_server",
            "lua_ls",
            "qmlls",
            "nil_ls",
            "rust_analyzer",
            "clangd",
            "hls",
            "basedpyright",
            "ts_ls",
            "html",
            "cssls",
            "jsonls",
            "tailwindcss",
            "emmet_ls",
            "zls",
            "nim_langserver",
            "gopls",
            "wgsl_analyzer",
        })
    end
}
