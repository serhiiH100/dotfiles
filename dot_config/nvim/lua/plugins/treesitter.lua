local parsers = {
    "python",
    "lua",
    "vim",
    "latex",
    "zig",
    "cpp",
}

local filetypes = {
    "python",
    "lua",
    "vim",
    "tex",
    "zig",
    "cpp"
}

return {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    config = function()
        require("nvim-treesitter").install(parsers)

        vim.api.nvim_create_autocmd("FileType", {
            pattern = filetypes,
            callback = function()
                vim.treesitter.start()
            end,
        })
    end,
}
