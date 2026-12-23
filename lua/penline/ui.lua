--- Command line messages and the key list window.
local config = require("penline.config")
local glyphs = require("penline.glyphs")

local M = {}

local api = vim.api

-- PenLine highlight group -> what it links to unless you or your theme set it
local HIGHLIGHTS = {
    PenLineDraw = "IncSearch",
    PenLineErase = "Substitute",
    PenLineKey = "Special",
    PenLineText = "Comment",
}

local SYMBOLS = { ["<CR>"] = "⏎", ["<BS>"] = "⌫", ["<Esc>"] = "esc", ["<Tab>"] = "tab" }

local function show(lhs)
    return SYMBOLS[lhs] or lhs
end

-- the four drawing keys as one label: "HJKL"
local function line_keys(keys)
    local out = {}
    for _, action in ipairs({ "left", "down", "up", "right" }) do
        if keys[action] then out[#out + 1] = show(keys[action]) end
    end
    return table.concat(out)
end

-- { key label, description } for every mapped action
local function entries(all)
    local keys, list = config.options.keys, {}
    local function add(label, text)
        if label and label ~= "" then list[#list + 1] = { label, text } end
    end
    add(line_keys(keys), "line")
    add(keys.arrow and show(keys.arrow), "arrow")
    add(keys.box and "^V" .. show(keys.box), "box")
    add(keys.erase and show(keys.erase), "erase")
    if all then
        add(keys.move_down and show(keys.move_down), "move down, adding lines")
        add(keys.tab and show(keys.tab), "next tab stop")
        add(keys.style and show(keys.style), "Unicode or ASCII")
        add(keys.weight and show(keys.weight), "single, double, heavy")
    end
    add(keys.help and show(keys.help), "help")
    add(keys.quit and show(keys.quit), "quit")
    return list
end

local function define_highlights()
    -- defined on every use: changing colorscheme clears highlight groups
    for group, link in pairs(HIGHLIGHTS) do
        api.nvim_set_hl(0, group, { link = link, default = true })
    end
end

--- Show the current mode, followed by the keys when they fit on one line.
function M.status(erasing)
    define_highlights()
    local name = erasing and "Erase" or "Draw"
    local style = glyphs.style
    if style == "unicode" and glyphs.weight ~= "single" then style = style .. " " .. glyphs.weight end

    local chunks = { { " " .. name:upper() .. " ", "PenLine" .. name }, { " " .. style, "PenLineText" } }
    local hints, width = {}, #name + #style + 3
    for _, entry in ipairs(entries(false)) do
        hints[#hints + 1] = { "  " .. entry[1], "PenLineKey" }
        hints[#hints + 1] = { " " .. entry[2], "PenLineText" }
        width = width + vim.fn.strdisplaywidth(entry[1] .. entry[2]) + 3
    end
    if width < vim.o.columns then vim.list_extend(chunks, hints) end
    api.nvim_echo(chunks, false, {})
end

local help_win

function M.close_help()
    if help_win and api.nvim_win_is_valid(help_win) then api.nvim_win_close(help_win, true) end
    help_win = nil
    pcall(api.nvim_del_augroup_by_name, "PenLineHelp")
end

--- Toggle a small window listing the keys; moving the cursor closes it.
function M.help()
    if help_win then return M.close_help() end
    define_highlights()

    local list, label_width, width = entries(true), 0, 0
    for _, entry in ipairs(list) do
        label_width = math.max(label_width, vim.fn.strdisplaywidth(entry[1]))
    end
    local lines = {}
    for i, entry in ipairs(list) do
        local pad = (" "):rep(label_width - vim.fn.strdisplaywidth(entry[1]))
        lines[i] = (" %s%s  %s "):format(entry[1], pad, entry[2])
        width = math.max(width, vim.fn.strdisplaywidth(lines[i]))
    end

    local buf = api.nvim_create_buf(false, true)
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].bufhidden = "wipe"
    local ns = api.nvim_create_namespace("PenLine")
    for i, entry in ipairs(list) do
        api.nvim_buf_set_extmark(buf, ns, i - 1, 1, { end_col = 1 + #entry[1], hl_group = "PenLineKey" })
    end
    help_win = api.nvim_open_win(buf, false, {
        relative = "editor",
        anchor = "SE",
        row = vim.o.lines - 2,
        col = vim.o.columns,
        width = width,
        height = #lines,
        style = "minimal",
        border = "rounded",
        title = " PenLine ",
        focusable = false,
    })
    api.nvim_create_autocmd({ "CursorMoved", "BufLeave", "ModeChanged" }, {
        group = api.nvim_create_augroup("PenLineHelp", { clear = true }),
        callback = M.close_help,
    })
end

function M.info(message)
    vim.notify("PenLine: " .. message)
end

function M.warn(message)
    vim.notify("PenLine: " .. message, vim.log.levels.WARN)
end

return M
