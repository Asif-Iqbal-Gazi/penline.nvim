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
    ui.status(current().erase, glyphs.style)
end

local function stroke(side)
    return function()
        local s = current()
        draw.stroke(side, vim.v.count1, s.erase)
        s.dir = side
    end
end

-- mode, key, action, description
local KEYS = {
    { "n", "H", stroke(glyphs.L), "draw left" },
    { "n", "J", stroke(glyphs.D), "draw down" },
    { "n", "K", stroke(glyphs.U), "draw up" },
    { "n", "L", stroke(glyphs.R), "draw right" },
    { "n", ">", function()
        local dir = current().dir
        if not dir then return ui.info("draw a line first") end
        draw.arrow(dir)
    end, "arrowhead" },
    { "n", "<BS>", function()
        current().erase = not current().erase
        status()
    end, "pen or eraser" },
    { "n", "s", function()
        glyphs.style = glyphs.style == "unicode" and "ascii" or "unicode"
        status()
    end, "Unicode or ASCII" },
    { "n", "<Esc>", function() M.disable() end, "quit" },
    { "x", "<CR>", draw.box, "box around selection" },
}

--- Remove our keymaps from `buf`, restore what they replaced and forget it.
local function release(buf)
    local s = state[buf]
    if not s then return end
    state[buf] = nil

    vim.api.nvim_buf_call(buf, function()
        for _, key in ipairs(KEYS) do
            pcall(vim.keymap.del, key[1], key[2], { buf = buf })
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

    local saved = {}
    state[buf] = { saved = saved, erase = false }
    for _, key in ipairs(KEYS) do
        local mode, lhs, action, desc = unpack(key)
        local old = vim.fn.maparg(lhs, mode, false, true)
        if old.buffer == 1 then saved[#saved + 1] = old end
        vim.keymap.set(mode, lhs, action, { buf = buf, nowait = true, silent = true, desc = "PenLine: " .. desc })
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
