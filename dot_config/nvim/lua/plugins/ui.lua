local options = {
    transparent = true,
    line_nr_column_background = false,
    sign_column_background = false,
    styles = {
        comments = { italic = false },
        keywords = { italic = false },
    },
}

return {
    "miikanissi/modus-themes.nvim",
    priority = 1000,
    opts = options,
    config = function(_, opts)
        require("modus-themes").setup(opts)
        vim.cmd.colorscheme("modus")
    end,
}
