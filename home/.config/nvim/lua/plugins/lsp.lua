-- Les serveurs déclarés ici sont installés par Mason et activés par LazyVim. D'autres viennent
-- des extras: vtsls, gopls, clangd, rust-analyzer (par rustaceanvim, installé avec rustup) et
-- eslint (qui corrige aussi à la sauvegarde). hls est lancé par haskell-tools (plugins/haskell.lua).

local eslint_flat_config_files = {
    "eslint.config.js",
    "eslint.config.mjs",
    "eslint.config.cjs",
    "eslint.config.ts",
    "eslint.config.mts",
    "eslint.config.cts",
}

-- TypeScript 7 n'a plus tsserverlibrary.js, dont ces serveurs ont besoin: prendre alors celui de Mason
local function with_tsdk(default)
    return function(params, config)
        if default.before_init then
            default.before_init(params, config)
        end
        local ts = config.init_options.typescript
        if not ts.tsdk or not vim.uv.fs_stat(ts.tsdk .. "/tsserverlibrary.js") then
            ts.tsdk = vim.fn.stdpath "data" .. "/mason/packages/astro-language-server/node_modules/typescript/lib"
        end
    end
end

return {
    {
        "neovim/nvim-lspconfig",
        opts = function(_, opts)
            local eslint_default = vim.lsp.config.eslint or {}
            local mdx_default = vim.lsp.config.mdx_analyzer or {}
            local astro_default = vim.lsp.config.astro or {}

            opts.inlay_hints.enabled = false

            opts.servers = vim.tbl_deep_extend("force", opts.servers or {}, {
                html = {},
                cssls = {},
                marksman = {},
                biome = { enabled = false },
                clangd = { cmd_env = { LC_ALL = "C" } },
                nil_ls = {
                    mason = false,
                    settings = { ["nil"] = { nix = { flake = { autoArchive = true } } } },
                },
                eslint = {
                    before_init = function(params, config)
                        if eslint_default.before_init then
                            eslint_default.before_init(params, config)
                        end
                        local flat_config = vim.fs.find(eslint_flat_config_files, {
                            path = config.root_dir,
                            type = "file",
                            limit = 1,
                            upward = true,
                        })[1]
                        local settings = config.settings or {}
                        local experimental = settings.experimental or {}
                        ---@cast experimental table<string, any>
                        experimental.useFlatConfig = flat_config ~= nil
                        settings.experimental = experimental
                        config.settings = settings
                    end,
                },
                gopls = { settings = { gopls = { gofumpt = false } } },
                mdx_analyzer = {
                    init_options = { typescript = { enabled = true } },
                    before_init = with_tsdk(mdx_default),
                },
                astro = {
                    filetypes = { "mdx" },
                    root_dir = function(bufnr, on_dir)
                        local root = vim.fs.root(bufnr, { "astro.config.mjs", "astro.config.ts", "astro.config.js" })
                        if root then
                            on_dir(root)
                        end
                    end,
                    init_options = { typescript = {}, contentIntellisense = true },
                    before_init = with_tsdk(astro_default),
                },
            })
            table.insert(opts.servers.clangd.cmd, "--query-driver=/nix/store/*/bin/*,/etc/profiles/per-user/*/bin/*")
        end,
    },
    {
        "mason-org/mason.nvim",
        cmd = { "MasonInstall", "MasonUninstall", "MasonUninstallAll", "MasonUpdate", "MasonLog" },
        opts = function(_, opts)
            vim.list_extend(opts.ensure_installed, { "biome", "prettier" })
            if not vim.uv.fs_stat "/etc/NIXOS" then
                table.insert(opts.ensure_installed, "clang-format")
            end
            opts.ensure_installed = LazyVim.dedup(opts.ensure_installed)
        end,
    },
}
