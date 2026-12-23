--- The characters PenLine draws with.
--- A cell is described by the set of sides it connects, stored as a bitmask.
local bit = require("bit")

local M = {
    ---@type "unicode"|"ascii"
    style = "unicode",
    ---@type "single"|"double"|"heavy"
    weight = "single",
}

local U, D, L, R = 1, 2, 4, 8
local HORIZONTAL, VERTICAL = L + R, U + D
M.U, M.D, M.L, M.R = U, D, L, R

--- side -> { line offset, column offset, the side facing back }
M.SIDES = { [U] = { -1, 0, D }, [D] = { 1, 0, U }, [L] = { 0, -1, R }, [R] = { 0, 1, L } }

-- one set of line characters per weight
local function set(v, h, ul, ur, dl, dr, vl, vr, hu, hd, x)
    return {
        [U] = v, [D] = v, [VERTICAL] = v,
        [L] = h, [R] = h, [HORIZONTAL] = h,
        [U + L] = ul, [U + R] = ur, [D + L] = dl, [D + R] = dr,
        [VERTICAL + L] = vl, [VERTICAL + R] = vr,
        [HORIZONTAL + U] = hu, [HORIZONTAL + D] = hd,
        [VERTICAL + HORIZONTAL] = x,
    }
end

local UNICODE = {
    single = set("│", "─", "┘", "└", "┐", "┌", "┤", "├", "┴", "┬", "┼"),
    double = set("║", "═", "╝", "╚", "╗", "╔", "╣", "╠", "╩", "╦", "╬"),
    heavy = set("┃", "━", "┛", "┗", "┓", "┏", "┫", "┣", "┻", "┳", "╋"),
}
M.WEIGHTS = { "single", "double", "heavy" }

local ARROWS = {
    unicode = { [U] = "▲", [D] = "▼", [L] = "◄", [R] = "►" },
    ascii = { [U] = "^", [D] = "v", [L] = "<", [R] = ">" },
}

-- character -> sides it can connect to
local CONNECTS = { ["-"] = HORIZONTAL, ["|"] = VERTICAL, ["+"] = HORIZONTAL + VERTICAL }
local WEIGHT_OF = {}
-- These characters do not say which of their sides are in use
local AMBIGUOUS = { ["-"] = true, ["|"] = true, ["+"] = true }
for weight, chars in pairs(UNICODE) do
    for sides, char in pairs(chars) do
        CONNECTS[char] = sides
        WEIGHT_OF[char] = weight
    end
    -- straight lines also stand for line ends, so read them as both directions
    CONNECTS[chars[VERTICAL]], CONNECTS[chars[HORIZONTAL]] = VERTICAL, HORIZONTAL
    AMBIGUOUS[chars[VERTICAL]], AMBIGUOUS[chars[HORIZONTAL]] = true, true
end

-- An arrowhead connects back to its tail only
local IS_ARROW = {}
for _, set in pairs(ARROWS) do
    for side, char in pairs(set) do
        CONNECTS[char] = M.SIDES[side][3]
        IS_ARROW[char] = true
    end
end

--- Sides `char` can connect to; 0 for anything that is not part of a drawing.
function M.connects(char) return CONNECTS[char] or 0 end

function M.is_arrow(char) return IS_ARROW[char] == true end

function M.is_ambiguous(char) return AMBIGUOUS[char] == true end

--- Weight of a Unicode line character, nil for anything else.
function M.weight_of(char) return WEIGHT_OF[char] end

--- The line character joining `sides` in the current style.
---@param weight? string  defaults to the pen's weight; ASCII has only one
function M.line(sides, weight)
    if M.style == "unicode" then return UNICODE[weight or M.weight][sides] end
    if bit.band(sides, VERTICAL) == 0 then return "-" end
    if bit.band(sides, HORIZONTAL) == 0 then return "|" end
    return "+"
end

--- The arrowhead pointing towards `side` in the current style.
function M.arrow(side) return ARROWS[M.style][side] end

return M
