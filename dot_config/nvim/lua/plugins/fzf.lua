local options = {
    files = {
        fd_opts = "--color=never --type f --type l --exclude .git --exclude .jj --exclude .venv",
    },
}

return {
    "ibhagwan/fzf-lua",
    opts = options,
}
