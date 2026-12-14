-- KEYBINDS
vim.g.mapleader = " "
vim.keymap.set("n", "<leader>cd", vim.cmd.Ex, { desc = "File list of this folder" })

vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move lines down" }) -- Alt Up/Down in vscode
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move lines up" })

vim.keymap.set("n", "J", "mzJ`z", { desc = "Join with the next line" })       -- Remap joining lines
vim.keymap.set("n", "<C-d>", "<C-d>zz") -- Keep cursor in place while moving up/down page
vim.keymap.set("n", "<C-u>", "<C-u>zz")
vim.keymap.set("n", "n", "nzzzv")       -- center screen when looping search results
vim.keymap.set("n", "N", "Nzzzv")

-- paste and don't replace clipboard over deleted text
vim.keymap.set("x", "<leader>p", [["_dP]], { desc = "Paste over, keep the clipboard" })
vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]], { desc = "Delete, keep the clipboard" })


-- sometimes in insert mode, control-c doesn't exactly work like escape
vim.keymap.set("i", "<C-c>", "<Esc>")

-- add binds for Control J/K to scroll thru quickfix list
vim.keymap.set("n", "<C-j>", "<cmd>cnext<CR>zz", { desc = "Next in the quickfix list" })
vim.keymap.set("n", "<C-k>", "<cmd>cprev<CR>zz", { desc = "Previous in the quickfix list" })

-- What the heck is Ex mode?
vim.keymap.set("n", "Q", "<nop>")

vim.keymap.set("n", "<leader>k", "<cmd>lnext<CR>zz", { desc = "Next in the location list" })
vim.keymap.set("n", "<leader>j", "<cmd>lprev<CR>zz", { desc = "Previous in the location list" })

-- getting Alex off my back :)
vim.keymap.set("n", "<leader>dg", "<cmd>DogeGenerate<cr>", { desc = "Write a doc comment" })

-- lint / format php files for LC
vim.keymap.set("n", "<leader>cc", "<cmd>!php-cs-fixer fix % --using-cache=no<cr>", { desc = "Format php" })

-- Replace all instances of whatever is under cursor (on line)
vim.keymap.set("n", "<leader>s", [[:s/\<<C-r><C-w>\>//gI<Left><Left><Left>]], { desc = "Replace this word on the line" })

-- make file executable
vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true, desc = "Make this file executable" })

-- yank into clipboard even if on ssh
vim.keymap.set('n', '<leader>y', '<Plug>OSCYankOperator', { desc = "Copy through ssh" })
vim.keymap.set('v', '<leader>y', '<Plug>OSCYankVisual', { desc = "Copy through ssh" })

-- reload without exiting vim
vim.keymap.set("n", "<leader>rl", "<cmd>source ~/.config/nvim/init.lua<cr>", { desc = "Reload the config" })

vim.keymap.set("n", "<leader>u", vim.cmd.UndotreeToggle, { desc = "Undo history" })

-- Quickfix list stuff
vim.keymap.set("n", "<leader>cl", ":cclose<CR>", { silent = true, desc = "Quickfix: close" })
vim.keymap.set("n", "<leader>co", ":copen<CR>", { silent = true, desc = "Quickfix: open" })
vim.keymap.set("n", "<leader>cn", ":cnext<CR>zz", { desc = "Quickfix: next" })
vim.keymap.set("n", "<leader>cp", ":cprev<CR>zz", { desc = "Quickfix: previous" })
vim.keymap.set("n", "<leader>li", ":checkhealth vim.lsp<CR>", { desc = "LSP Info" })

-- run make in current working directory
vim.keymap.set("n", "<leader>mm", "<cmd>make<CR>", { desc = "Run make" })

-- source file
vim.keymap.set("n", "<leader><leader>", function()
    vim.cmd("so")
end, { desc = "Run this file as config" })

-- between windows (ctrl-j and ctrl-k are the quickfix list)
vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Window to the left" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Window to the right" })

vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Search marks off" })
vim.keymap.set("n", "<leader>w", "<cmd>w<CR>", { desc = "Save" })
