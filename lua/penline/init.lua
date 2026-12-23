-- penline: draw lines and boxes with HJKL, in Unicode or ASCII.
local M = { style = "unicode" }

local bit = require("bit")
local U, D, L, R = 1, 2, 4, 8
local HORIZONTAL, VERTICAL = L + R, U + D

-- side -> { line offset, column offset, the side facing back }
local SIDES = { [U] = { -1, 0, D }, [D] = { 1, 0, U }, [L] = { 0, -1, R }, [R] = { 0, 1, L } }

local UNICODE = {
    [U] = "│", [D] = "│", [VERTICAL] = "│",
    [L] = "─", [R] = "─", [HORIZONTAL] = "─",
    [U + L] = "┘", [U + R] = "└", [D + L] = "┐", [D + R] = "┌",
    [VERTICAL + L] = "┤", [VERTICAL + R] = "├",
    [HORIZONTAL + U] = "┴", [HORIZONTAL + D] = "┬",
    [VERTICAL + HORIZONTAL] = "┼",
}

local ARROWS = {
    unicode = { [U] = "▲", [D] = "▼", [L] = "◄", [R] = "►" },
    ascii = { [U] = "^", [D] = "v", [L] = "<", [R] = ">" },
}

-- Sides each character can connect to
local CONNECTS = {
    ["─"] = HORIZONTAL, ["│"] = VERTICAL,
    ["-"] = HORIZONTAL, ["|"] = VERTICAL, ["+"] = HORIZONTAL + VERTICAL,
}
for sides, char in pairs(UNICODE) do
    CONNECTS[char] = CONNECTS[char] or sides
end
-- An arrowhead connects back to its tail
for _, set in pairs(ARROWS) do
    for side, char in pairs(set) do
        CONNECTS[char] = SIDES[side][3]
    end
end
local IS_ARROW = {}
for _, set in pairs(ARROWS) do
    for _, char in pairs(set) do IS_ARROW[char] = true end
end
-- These don't say which of their sides are in use; the neighbours do
local AMBIGUOUS = { ["─"] = true, ["│"] = true, ["-"] = true, ["|"] = true, ["+"] = true }

--------------------------------------------------------------------------------
-- Cells, addressed by line number and screen column
--------------------------------------------------------------------------------

local function line_at(lnum)
    return vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1]
end

-- Returns the character covering `col`, its byte range and its columns
local function locate(line, col)
    local byte, width = 0, 0
    for _, char in ipairs(vim.fn.split(line, "\\zs")) do
        local w = vim.fn.strdisplaywidth(char, width)
        if col <= width + w then
            return char, byte, byte + #char, width + 1, w
        end
        byte, width = byte + #char, width + w
    end
    return nil, byte, byte, width + 1, 0
end

local function get(lnum, col)
    local line = lnum >= 1 and col >= 1 and line_at(lnum)
    return line and locate(line, col) or " "
end

local function set(lnum, col, new)
    local char, from, to, start, width = locate(line_at(lnum), col)
    if not char then
        new = string.rep(" ", col - start) .. new
    elseif width > 1 then -- a tab or wide character: split it into spaces
        new = string.rep(" ", col - start) .. new .. string.rep(" ", start + width - 1 - col)
    end
    vim.api.nvim_buf_set_text(0, lnum - 1, from, lnum - 1, to, { new })
end

-- The sides of this cell that are actually in use
local function sides_of(lnum, col)
    local char = get(lnum, col)
    local sides = CONNECTS[char] or 0
    if not AMBIGUOUS[char] then return sides end
    local used = 0
    for side, step in pairs(SIDES) do
        if bit.band(sides, side) ~= 0 then
            local neighbour = CONNECTS[get(lnum + step[1], col + step[2])] or 0
            if bit.band(neighbour, step[3]) ~= 0 then used = bit.bor(used, side) end
        end
    end
    return used
end

local function render(sides)
    if M.style == "unicode" then return UNICODE[sides] end
    if bit.band(sides, VERTICAL) == 0 then return "-" end
    if bit.band(sides, HORIZONTAL) == 0 then return "|" end
    return "+"
end

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------

-- Draws or erases one step from (lnum, col); returns where the pen ends up
local function step(lnum, col, side, erase)
    local dl, dc, back = unpack(SIDES[side])
    local to_line, to_col = lnum + dl, col + dc
    if to_line < 1 or to_col < 1 then return lnum, col end
    if to_line > vim.api.nvim_buf_line_count(0) then
        vim.api.nvim_buf_set_lines(0, -1, -1, false, { "" })
    end

    if not erase then
        -- read both cells before changing either
        local here, there = sides_of(lnum, col), sides_of(to_line, to_col)
        set(lnum, col, render(bit.bor(here, side)))
        set(to_line, to_col, render(bit.bor(there, back)))
        return to_line, to_col
    end

    for _, cell in ipairs({ { lnum, col }, { to_line, to_col } }) do
        set(cell[1], cell[2], " ")
        -- detach the neighbouring junctions from the erased cell
        for s, o in pairs(SIDES) do
            local l, c = cell[1] + o[1], cell[2] + o[2]
            local char = get(l, c)
            local sides = CONNECTS[char]
            if sides and not IS_ARROW[char] and not AMBIGUOUS[char] and bit.band(sides, o[3]) ~= 0 then
                set(l, c, render(sides - o[3]))
            end
        end
    end
    return to_line, to_col
end

local function cursor()
    return vim.fn.line("."), vim.fn.virtcol(".", true)[1]
end

local function goto_cell(lnum, col)
    vim.cmd.normal({ lnum .. "G" .. col .. "|", bang = true })
end

local state = {} -- per buffer: { saved, erase, dir }
local saved_virtualedit

local function stroke(side)
    local s = state[vim.api.nvim_get_current_buf()]
    local lnum, col = cursor()
    for _ = 1, vim.v.count1 do
        lnum, col = step(lnum, col, side, s.erase)
    end
    s.dir = side
    goto_cell(lnum, col)
end

local function arrow()
    local s = state[vim.api.nvim_get_current_buf()]
    if not s.dir then return vim.notify("penline: draw a line first") end
    local lnum, col = cursor()
    set(lnum, col, ARROWS[M.style][s.dir])
    goto_cell(lnum, col)
end

-- Box (or straight line) around the visual selection
local function box()
    local l1, c1 = vim.fn.line("v"), vim.fn.virtcol("v", true)[1]
    local l2, c2 = cursor()
    vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })
    local top, bottom = math.min(l1, l2), math.max(l1, l2)
    local left, right = math.min(c1, c2), math.max(c1, c2)

    local function walk(lnum, col, side, count)
        for _ = 1, count do
            lnum, col = step(lnum, col, side, false)
        end
    end
    walk(top, left, R, right - left)
    walk(top, left, D, bottom - top)
    if top ~= bottom and left ~= right then
        walk(bottom, left, R, right - left)
        walk(top, right, D, bottom - top)
    end
    goto_cell(l2, c2)
end

--------------------------------------------------------------------------------
-- Draw mode
--------------------------------------------------------------------------------

local HINT = "HJKL line · > arrow · <C-v>+Enter box · BS erase · s style · Esc quit"

local function status(s)
    vim.notify(("%s (%s)  %s"):format(s.erase and "ERASE" or "DRAW", M.style, HINT))
end

local KEYS = {
    { "n", "H", function() stroke(L) end },
    { "n", "J", function() stroke(D) end },
    { "n", "K", function() stroke(U) end },
    { "n", "L", function() stroke(R) end },
    { "n", ">", arrow },
    { "n", "<BS>", function()
        local s = state[vim.api.nvim_get_current_buf()]
        s.erase = not s.erase
        status(s)
    end },
    { "n", "s", function()
        M.style = M.style == "unicode" and "ascii" or "unicode"
        status(state[vim.api.nvim_get_current_buf()])
    end },
    { "n", "<Esc>", function() M.disable() end },
    { "x", "<CR>", box },
}

local function release(buf)
    state[buf] = nil
    if not next(state) then vim.o.virtualedit = saved_virtualedit end
end

function M.enable()
    local buf = vim.api.nvim_get_current_buf()
    if state[buf] then return end
    if not vim.bo[buf].modifiable then
        return vim.notify("penline: buffer is not modifiable", vim.log.levels.WARN)
    end
    if not next(state) then
        saved_virtualedit = vim.o.virtualedit
        vim.o.virtualedit = "all"
    end

    local s = { saved = {}, erase = false }
    state[buf] = s
    for _, key in ipairs(KEYS) do
        local mode, lhs, rhs = unpack(key)
        local old = vim.fn.maparg(lhs, mode, false, true)
        if old.buffer == 1 then table.insert(s.saved, old) end
        vim.keymap.set(mode, lhs, rhs, { buffer = buf, nowait = true, silent = true, desc = "penline" })
    end
    vim.api.nvim_create_autocmd("BufWipeout", {
        group = vim.api.nvim_create_augroup("penline-" .. buf, { clear = true }),
        buffer = buf,
        callback = function() release(buf) end,
    })
    status(s)
end

function M.disable()
    local buf = vim.api.nvim_get_current_buf()
    local s = state[buf]
    if not s then return end
    for _, key in ipairs(KEYS) do
        pcall(vim.keymap.del, key[1], key[2], { buffer = buf })
    end
    for _, old in ipairs(s.saved) do
        vim.fn.mapset(old)
    end
    vim.api.nvim_del_augroup_by_name("penline-" .. buf)
    release(buf)
    vim.notify("penline: off")
end

function M.toggle()
    if state[vim.api.nvim_get_current_buf()] then M.disable() else M.enable() end
end

return M
