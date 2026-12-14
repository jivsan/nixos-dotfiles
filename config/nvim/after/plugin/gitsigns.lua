-- green, yellow and red marks on the left for what i changed since the last commit
local gs = require("gitsigns")
gs.setup({
    on_attach = function(buf)
        local map = function(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc }) end
        map("]c", function() gs.nav_hunk("next") end, "Next change")
        map("[c", function() gs.nav_hunk("prev") end, "Previous change")
        map("<leader>gp", gs.preview_hunk, "Show this change")
        map("<leader>gr", gs.reset_hunk, "Undo this change")
        map("<leader>gb", gs.blame_line, "Who wrote this line")
        map("<leader>gd", gs.diffthis, "Diff of this file")
    end,
})
