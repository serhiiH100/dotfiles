local config = {
    defaults = {
        file_ignore_patterns = { ".venv/", ".git/" },
    },
    pickers = {
        find_files = {
            hidden = true,
        },
    },
}

return {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = config,
}


