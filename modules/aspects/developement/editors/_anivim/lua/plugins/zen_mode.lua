if not require('nixCatsUtils').enableForCategory('general') then
    return {}
end

return {
    "folke/zen-mode.nvim",
    cmd = "ZenMode",
    -- Declared here so the key exists before the plugin is loaded; a mapping
    -- registered from `config` only appeared after the first `:ZenMode`.
    keys = {
        {
            "<leader>ze",
            "<cmd>ZenMode<cr>",
            desc = "Toggle Zen mode",
            silent = true
        }
    },
    opts = {}
}

