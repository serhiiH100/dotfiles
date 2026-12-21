return {
    "saghen/blink.cmp",
    version = "1.*",
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
        keymap = { preset = "default" },
        completion = {
            accept = {
                auto_brackets = { enabled = false }
            },
            documentation = {
                auto_show = true,
            },
        },
        signature = { enabled = true },
    },
}
