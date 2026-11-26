return {
    "nvim-treesitter/nvim-treesitter",
    lazy = false, -- the `main` branch does not support lazy-loading
    build = ":TSUpdate",
    config = function()
        -- `:TSUpdate`-style install list; no-op for parsers that already exist.
        require("nvim-treesitter").install({
            "vimdoc", "javascript", "typescript", "c", "lua", "rust",
            "jsdoc", "bash", "go", "python", "markdown", "markdown_inline",
        })

        -- Highlighting and indentation are opt-in on the `main` branch.
        vim.api.nvim_create_autocmd("FileType", {
            callback = function()
                local ok = pcall(vim.treesitter.start)
                if ok then
                    vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end,
        })

        -- Custom templ parser (install with `:TSInstall templ`).
        vim.api.nvim_create_autocmd("User", {
            pattern = "TSUpdate",
            callback = function()
                require("nvim-treesitter.parsers").templ = {
                    install_info = {
                        url = "https://github.com/vrischmann/tree-sitter-templ.git",
                        branch = "master",
                    },
                }
            end,
        })

        vim.treesitter.language.register("templ", "templ")
    end
}
