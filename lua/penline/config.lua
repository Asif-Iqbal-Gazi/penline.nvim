--- Options. setup() is optional; these defaults apply without it.
local M = {}

local defaults = {
    style = "unicode", -- "unicode" or "ascii"
    weight = "single", -- "single", "double" or "heavy" (Unicode only)
    -- keys inside draw mode; set one to false to leave it unmapped
    keys = {
        left = "H", down = "J", up = "K", right = "L",
        move_down = "j", tab = "<Tab>", -- normal and visual mode
        arrow = ">", erase = "<BS>", style = "s", weight = "S",
        help = "g?", quit = "<Esc>",
        box = "<CR>", -- visual mode
    },
}

-- modes each action is mapped in, where it is not just normal mode
M.MODES = { box = "x", move_down = "nx", tab = "nx" }

local CHOICES = {
    style = { unicode = true, ascii = true },
    weight = { single = true, double = true, heavy = true },
}

M.options = vim.deepcopy(defaults)

local function check(condition, message)
    if not condition then error("PenLine: " .. message, 0) end
end

--- Merge `opts` over the defaults, rejecting anything that would be ignored.
function M.setup(opts)
    opts = opts or {}
    check(type(opts) == "table", "setup() takes a table")
    for name, value in pairs(opts) do
        check(defaults[name] ~= nil, "unknown option '" .. tostring(name) .. "'")
        if CHOICES[name] then check(CHOICES[name][value], ("invalid %s '%s'"):format(name, tostring(value))) end
    end

    local options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts)
    local used = {}
    for action, lhs in pairs(options.keys) do
        check(defaults.keys[action] ~= nil, "unknown key action '" .. tostring(action) .. "'")
        check(lhs == false or type(lhs) == "string" and lhs ~= "", "key '" .. action .. "' must be a string or false")
        if lhs then
            for mode in (M.MODES[action] or "n"):gmatch(".") do
                local id = mode .. vim.keycode(lhs)
                check(not used[id], ("'%s' is assigned to both %s and %s"):format(lhs, used[id], action))
                used[id] = action
            end
        end
    end
    M.options = options
end

return M
