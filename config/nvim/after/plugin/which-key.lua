-- press space (or g, z, ], [) and wait: a list of what comes next
local wk = require("which-key")
wk.setup({ preset = "modern", delay = 300 })
wk.add({
    { "<leader>f", group = "find" },
    { "<leader>c", group = "code / quickfix" },
    { "<leader>g", group = "git" },
    { "<leader>d", group = "delete / docs" },
    { "<leader>m", group = "make" },
    { "<leader>r", group = "reload" },
    { "<leader>q", group = "quick format" },
    { "<leader>l", group = "language server" },
    { "<leader>o", group = "orgmode" },
})
vim.keymap.set("n", "<leader>?", function() wk.show({ global = false }) end, { desc = "Keys in this file" })
