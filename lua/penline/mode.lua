--- Draw mode: per-buffer state, temporary keymaps and putting things back.
local draw = require("penline.draw")
local glyphs = require("penline.glyphs")
local ui = require("penline.ui")

local M = {}

local state = {} -- buffer -> { saved = maps we overwrote, erase = bool, dir = side }
local saved_virtualedit

local function current()
    return state[vim.api.nvim_get_current_buf()]
end

local function status()
    ui.status(current().erase)
end

local function stroke(side)
    return function()
        local s = current()
        draw.stroke(side, vim.v.count1, s.erase)
        s.dir = side
    end
end

--- The value after `value` in `list`, wrapping around.
local function cycle(list, value)
    for i, item in ipairs(list) do
        if item == value then return list[i % #list + 1] end
    end
    return list[1]
end

-- action name (see config.keys) -> { mode, function, description }
local ACTIONS = {
    left = { "n", stroke(glyphs.L), "draw left" },
    down = { "n", stroke(glyphs.D), "draw down" },
    up = { "n", stroke(glyphs.U), "draw up" },
    right = { "n", stroke(glyphs.R), "draw right" },
    arrow = { "n", function()
        local dir = current().dir
        if not dir then return ui.info("draw a line first") end
        draw.arrow(dir)
    end, "arrowhead" },
    erase = { "n", function()
        current().erase = not current().erase
        status()
    end, "pen or eraser" },
    style = { "n", function()
        glyphs.style = cycle({ "unicode", "ascii" }, glyphs.style)
        status()
    end, "Unicode or ASCII" },
    weight = { "n", function()
        glyphs.weight = cycle(glyphs.WEIGHTS, glyphs.weight)
        status()
    end, "line weight" },
    help = { "n", function() ui.help() end, "list the keys" },
    quit = { "n", function() M.disable() end, "quit" },
    box = { "x", draw.box, "box around selection" },
}

--- Remove our keymaps from `buf`, restore what they replaced and forget it.
local function release(buf)
    local s = state[buf]
    if not s then return end
    state[buf] = nil
    ui.close_help()

    vim.api.nvim_buf_call(buf, function()
        -- only what we mapped: setup() may have changed the keys since
        for _, map in ipairs(s.mapped) do
            pcall(vim.keymap.del, map[1], map[2], { buf = buf })
        end
        for _, old in ipairs(s.saved) do
            vim.fn.mapset(old)
        end
    end)
    if not next(state) then vim.o.virtualedit = saved_virtualedit end
end

-- :bdelete, :bunload, :bwipeout and :edit all drop the buffer's contents;
-- leave draw mode with them so no state or option is left behind.
vim.api.nvim_create_autocmd("BufUnload", {
    group = vim.api.nvim_create_augroup("PenLine", { clear = true }),
    callback = function(args) release(args.buf) end,
})

function M.enable()
    local buf = vim.api.nvim_get_current_buf()
    if state[buf] then return end
    if not vim.bo[buf].modifiable then return ui.warn("buffer is not modifiable") end
    if not next(state) then
        saved_virtualedit = vim.o.virtualedit
        vim.o.virtualedit = "all"
    end

    local s = { saved = {}, mapped = {}, erase = false }
    state[buf] = s
    local keys = require("penline.config").options.keys
    -- remember every existing mapping before the first one is overwritten
    for name, lhs in pairs(keys) do
        if lhs then
            local mode = ACTIONS[name][1]
            local old = vim.fn.maparg(lhs, mode, false, true)
            if old.buffer == 1 then s.saved[#s.saved + 1] = old end
            s.mapped[#s.mapped + 1] = { mode, lhs, name }
        end
    end
    for _, map in ipairs(s.mapped) do
        local mode, lhs, name = unpack(map)
        vim.keymap.set(mode, lhs, ACTIONS[name][2],
            { buf = buf, nowait = true, silent = true, desc = "PenLine: " .. ACTIONS[name][3] })
    end
    status()
end

function M.disable()
    local buf = vim.api.nvim_get_current_buf()
    if not state[buf] then return end
    release(buf)
    ui.info("off")
end

function M.toggle()
    if current() then M.disable() else M.enable() end
end

return M
