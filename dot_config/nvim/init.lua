vim.g.loaded_python3_provider = 0

vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true

vim.opt.smartindent = true

vim.g.python_indent = {
    open_paren = "shiftwidth()",
    continue = "shiftwidth()",
    closed_paren_align_last_line = false,
}

vim.opt.wrap = false

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undodir = (os.getenv("SCRATCH") or os.getenv("HOME")) .. "/.vim/undodir"
vim.opt.undofile = true

vim.opt.hlsearch = false
vim.opt.incsearch = true
vim.opt.ignorecase = true
vim.opt.smartcase = true

vim.opt.termguicolors = true

vim.opt.scrolloff = 8
vim.opt.signcolumn = "yes"

vim.opt.updatetime = 50

vim.opt.colorcolumn = "80"

local map = vim.keymap.set

map("n", "<leader>ff", "<cmd>FzfLua files<cr>")
map("n", "<leader>fg", "<cmd>FzfLua live_grep<cr>")
map("n", "<leader>fb", "<cmd>FzfLua buffers<cr>")

map("n", "<leader>gp", "<cmd>Gitsigns preview_hunk<cr>")
map("n", "<leader>gd", "<cmd>Gitsigns diffthis HEAD<cr>")

vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
    callback = function()
        vim.hl.hl_op()
    end,
})

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local repo = "https://github.com/folke/lazy.nvim.git"
    local cmd = { "git", "clone", "--filter=blob:none", "-b", "stable", repo, lazypath }
    local out = vim.fn.system(cmd)

    if vim.v.shell_error ~= 0 then
        local msg_error = { "Failed to clone lazy.nvim:\n", "ErrorMsg" }
        local msg_out = { out, "WarningMsg" }
        local msg_exit = { "\nPress any key to exit..." }
        
        vim.api.nvim_echo({ msg_error, msg_out, msg_exit }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end

vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins")
