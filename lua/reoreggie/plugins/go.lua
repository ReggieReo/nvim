return {
    "crispgm/nvim-go",
    dependencies = { "nvim-lua/plenary.nvim", "neovim/nvim-lspconfig" },
    config = function()
        -- gopls itself is installed and enabled by mason-lspconfig (see lsp.lua).
        require('go').setup({})
    end
}
