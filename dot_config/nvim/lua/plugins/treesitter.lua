local parsers = {
    "python",
    "lua",
    "vim",
    "zig",
    "yaml",
    "toml",
    "bash",
    "json",
    "typst",
}

local filetypes = {
    "python",
    "lua",
    "vim",
    "zig",
    "yaml",
    "toml",
    "sh",
    "json",
    "typst",
}

return {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    config = function()
        require("nvim-treesitter").install(parsers)
        vim.treesitter.language.register("bash", "shell")

        vim.api.nvim_create_autocmd("FileType", {
            pattern = filetypes,
            callback = function()
                vim.treesitter.start()
            end,
        })
    end,
}
