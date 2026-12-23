--- Command line messages.
local M = {}

-- PenLine highlight group -> what it links to unless you or your theme set it
local HIGHLIGHTS = {
    PenLineDraw = "IncSearch",
    PenLineErase = "Substitute",
    PenLineKey = "Special",
    PenLineText = "Comment",
}

local HINTS = {
    { "HJKL", "line" }, { ">", "arrow" }, { "^V⏎", "box" },
    { "⌫", "erase" }, { "s", "style" }, { "esc", "quit" },
}

--- Show the current mode, followed by the keys when they fit on one line.
function M.status(erasing, style)
    -- defined on every call: changing colorscheme clears highlight groups
    for group, link in pairs(HIGHLIGHTS) do
        vim.api.nvim_set_hl(0, group, { link = link, default = true })
    end

    local name = erasing and "Erase" or "Draw"
    local chunks = { { " " .. name:upper() .. " ", "PenLine" .. name }, { " " .. style, "PenLineText" } }
    local keys, width = {}, #name + #style + 3
    for _, hint in ipairs(HINTS) do
        keys[#keys + 1] = { "  " .. hint[1], "PenLineKey" }
        keys[#keys + 1] = { " " .. hint[2], "PenLineText" }
        width = width + vim.fn.strdisplaywidth(hint[1] .. hint[2]) + 3
    end
    if width < vim.o.columns then vim.list_extend(chunks, keys) end
    vim.api.nvim_echo(chunks, false, {})
end

function M.info(message)
    vim.notify("PenLine: " .. message)
end

function M.warn(message)
    vim.notify("PenLine: " .. message, vim.log.levels.WARN)
end

return M
