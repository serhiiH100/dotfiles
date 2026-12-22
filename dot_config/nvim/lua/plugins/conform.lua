return {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    opts = {
        formatters_by_ft = {
            python = { "ruff_format", "ruff_organize_imports" },
            zig = { "zigfmt" },
        },
        format_on_save = {
            timeout_ms = 500,
        },
    },
}
