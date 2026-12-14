-- file tree, lazygit in a window, lines for the indents, and a start screen
local Snacks = require("snacks")
Snacks.setup({
    explorer = { enabled = true, replace_netrw = false },
    picker = { enabled = true, ui_select = false },
    indent = { enabled = true, animate = { enabled = false } },
    lazygit = { enabled = true },
    dashboard = {
        enabled = true,
        preset = {
            keys = {
                { icon = " ", key = "f", desc = "Find a file", action = ":Telescope find_files" },
                { icon = " ", key = "g", desc = "Find text", action = ":Telescope live_grep" },
                { icon = " ", key = "r", desc = "Recent files", action = ":Telescope oldfiles" },
                { icon = " ", key = "k", desc = "All my keys", action = ":Telescope keymaps" },
                { icon = " ", key = "c", desc = "Neovim config", action = ":Telescope find_files cwd=~/.config/nvim" },
                { icon = " ", key = "q", desc = "Quit", action = ":qa" },
            },
        },
        sections = {
            { section = "header" },
            { section = "keys", gap = 1, padding = 1 },
            { section = "recent_files", icon = " ", title = "Recent files", indent = 2, padding = 1 },
        },
    },
})
vim.keymap.set("n", "\\", function() Snacks.explorer() end, { desc = "File tree" })
vim.keymap.set("n", "<leader>gg", function() Snacks.lazygit() end, { desc = "Lazygit" })
