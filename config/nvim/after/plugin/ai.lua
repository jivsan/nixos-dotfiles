-- grey ai suggestions while i type, from my own v100s on mimir (strata with qwen4). nothing goes to a cloud.
-- strata only speaks chat, so this asks through chat. if mimir doesn't answer it stays off and quiet
local server = "http://10.0.20.18:8191"
local keyfile = vim.fn.expand("~/.config/mimir-ai.key") -- only if the server wants a key, never in this repo

vim.g.ai_on = false

-- these never leave my machine, not even to mimir
local function private()
    local name = vim.api.nvim_buf_get_name(0):lower()
    return vim.bo.buftype ~= "" or name:match("%.env") or name:match("secret") or name:match("sops")
        or name:match("%.key$") or name:match("%.pem$") or name:match("/%.ssh/")
end

require("minuet").setup({
    provider = "openai_compatible",
    n_completions = 1,
    context_window = 8000, -- characters around the cursor, more is slower
    throttle = 500,
    debounce = 250,
    request_timeout = 4,
    notify = "error",
    virtualtext = {
        auto_trigger_ft = { "*" },
        show_on_completion_menu = true, -- tab takes the grey text first, see completion.lua
    },
    enable_predicates = { function() return vim.g.ai_on and not private() end },
    provider_options = {
        openai_compatible = {
            name = "mimir",
            model = "qwen4",
            end_point = server .. "/v1/chat/completions",
            api_key = function()
                return vim.fn.filereadable(keyfile) == 1 and vim.fn.readfile(keyfile)[1] or "none"
            end,
            optional = {
                max_tokens = 128,
                chat_template_kwargs = { enable_thinking = false }, -- thinking is too slow for this
            },
        },
    },
})

local function start(tell)
    vim.system({ "curl", "-fsS", "-m", "2", server .. "/health" }, {}, vim.schedule_wrap(function(r)
        vim.g.ai_on = r.code == 0
        if tell then vim.notify(vim.g.ai_on and "ai suggestions on" or "the ai on mimir doesn't answer") end
    end))
end
start(false)

vim.keymap.set("n", "<leader>i", function()
    if not vim.g.ai_on then return start(true) end
    vim.g.ai_on = false
    vim.notify("ai suggestions off")
end, { desc = "AI suggestions on / off" })
