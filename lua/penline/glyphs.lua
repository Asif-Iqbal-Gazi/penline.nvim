--- The characters PenLine draws with.
--- A cell is described by the set of sides it connects, stored as a bitmask.
local bit = require("bit")

local M = {
    ---@type "unicode"|"ascii"
    style = "unicode",
}

local U, D, L, R = 1, 2, 4, 8
local HORIZONTAL, VERTICAL = L + R, U + D
M.U, M.D, M.L, M.R = U, D, L, R

--- side -> { line offset, column offset, the side facing back }
M.SIDES = { [U] = { -1, 0, D }, [D] = { 1, 0, U }, [L] = { 0, -1, R }, [R] = { 0, 1, L } }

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

-- character -> sides it can connect to
local CONNECTS = {
    ["-"] = HORIZONTAL, ["|"] = VERTICAL, ["+"] = HORIZONTAL + VERTICAL,
    ["─"] = HORIZONTAL, ["│"] = VERTICAL,
}
for sides, char in pairs(UNICODE) do
    CONNECTS[char] = CONNECTS[char] or sides
end

-- An arrowhead connects back to its tail only
local IS_ARROW = {}
for _, set in pairs(ARROWS) do
    for side, char in pairs(set) do
        CONNECTS[char] = M.SIDES[side][3]
        IS_ARROW[char] = true
    end
end

-- These characters do not say which of their sides are in use
local AMBIGUOUS = { ["─"] = true, ["│"] = true, ["-"] = true, ["|"] = true, ["+"] = true }

--- Sides `char` can connect to; 0 for anything that is not part of a drawing.
function M.connects(char) return CONNECTS[char] or 0 end

function M.is_arrow(char) return IS_ARROW[char] == true end

function M.is_ambiguous(char) return AMBIGUOUS[char] == true end

--- The line character joining `sides` in the current style.
function M.line(sides)
    if M.style == "unicode" then return UNICODE[sides] end
    if bit.band(sides, VERTICAL) == 0 then return "-" end
    if bit.band(sides, HORIZONTAL) == 0 then return "|" end
    return "+"
end

--- The arrowhead pointing towards `side` in the current style.
function M.arrow(side) return ARROWS[M.style][side] end

return M
