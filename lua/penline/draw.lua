--- Drawing operations on the canvas.
local bit = require("bit")
local canvas = require("penline.canvas")
local glyphs = require("penline.glyphs")

local M = {}

--- Add empty lines until line `lnum` exists: the canvas has no bottom edge.
local function extend_to(lnum)
    local count = vim.api.nvim_buf_line_count(0)
    if lnum > count then
        local blank = {}
        for i = 1, lnum - count do blank[i] = "" end
        vim.api.nvim_buf_set_lines(0, -1, -1, false, blank)
    end
end

--- Move down without drawing, past the last line if need be.
function M.move_down(count)
    local lnum, col = canvas.position(".")
    extend_to(lnum + count)
    canvas.move_to(lnum + count, col)
end

--- Jump right to the next tab stop, `count` times, without inserting anything.
function M.tab(count)
    local lnum, col = canvas.position(".")
    local width = vim.fn.shiftwidth()
    canvas.move_to(lnum, col - (col - 1) % width + count * width)
end

--- The sides of a cell that are actually in use. For characters that do not
--- tell (a "─" may be the end of a line) the neighbours decide.
local function sides_of(lnum, col)
    local char = canvas.get(lnum, col)
    local sides = glyphs.connects(char)
    if not glyphs.is_ambiguous(char) then return sides end

    local used = 0
    for side, step in pairs(glyphs.SIDES) do
        if bit.band(sides, side) ~= 0 then
            local neighbour = glyphs.connects(canvas.get(lnum + step[1], col + step[2]))
            if bit.band(neighbour, step[3]) ~= 0 then used = bit.bor(used, side) end
        end
    end
    return used
end

--- Blank a cell and detach the junctions that pointed at it.
local function erase(lnum, col)
    canvas.set(lnum, col, " ")
    for _, step in pairs(glyphs.SIDES) do
        local l, c, back = lnum + step[1], col + step[2], step[3]
        local char = canvas.get(l, c)
        local sides = glyphs.connects(char)
        if not (glyphs.is_arrow(char) or glyphs.is_ambiguous(char)) and bit.band(sides, back) ~= 0 then
            canvas.set(l, c, glyphs.line(sides - back, glyphs.weight_of(char)))
        end
    end
end

--- Connect a cell towards `side`. A line that gains a new branch keeps its own
--- weight, so a connector leaving a double box does not thin its edge.
local function connect(lnum, col, sides, side)
    local branching = sides ~= 0 and bit.band(sides, side) == 0
    local weight = branching and glyphs.weight_of(canvas.get(lnum, col)) or nil
    canvas.set(lnum, col, glyphs.line(bit.bor(sides, side), weight))
end

--- Move the pen one cell towards `side`, drawing or erasing.
---@return integer lnum, integer col  where the pen ends up
local function step(lnum, col, side, erasing)
    local dl, dc, back = unpack(glyphs.SIDES[side])
    local to_line, to_col = lnum + dl, col + dc
    if to_line < 1 or to_col < 1 then return lnum, col end
    extend_to(to_line)

    if erasing then
        erase(lnum, col)
        erase(to_line, to_col)
    else
        -- read both cells before changing either
        local here, there = sides_of(lnum, col), sides_of(to_line, to_col)
        connect(lnum, col, here, side)
        connect(to_line, to_col, there, back)
    end
    return to_line, to_col
end

--- Move the pen `count` cells towards `side` from the cursor, which follows.
function M.stroke(side, count, erasing)
    local lnum, col = canvas.position(".")
    for _ = 1, count do
        lnum, col = step(lnum, col, side, erasing)
    end
    canvas.move_to(lnum, col)
end

--- Put an arrowhead under the cursor.
function M.arrow(side)
    local lnum, col = canvas.position(".")
    canvas.set(lnum, col, glyphs.arrow(side))
    canvas.move_to(lnum, col)
end

--- Draw a box, or a straight line, around the visual selection.
function M.box()
    local l1, c1 = canvas.position("v")
    local l2, c2 = canvas.position(".")
    vim.cmd.normal({ vim.keycode("<Esc>"), bang = true })

    local top, bottom = math.min(l1, l2), math.max(l1, l2)
    local left, right = math.min(c1, c2), math.max(c1, c2)
    local function walk(lnum, col, side, count)
        for _ = 1, count do
            lnum, col = step(lnum, col, side, false)
        end
    end

    walk(top, left, glyphs.R, right - left)
    walk(top, left, glyphs.D, bottom - top)
    if top ~= bottom and left ~= right then
        walk(bottom, left, glyphs.R, right - left)
        walk(top, right, glyphs.D, bottom - top)
    end
    canvas.move_to(l2, c2)
end

return M
