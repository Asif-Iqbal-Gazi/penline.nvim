--- PenLine: draw lines and boxes with HJKL, in Unicode or ASCII.
---
--- This module is the public API. The work is split over:
---   glyphs  which characters exist and which sides they connect
---   canvas  reading and writing buffer cells by screen column
---   draw    lines, boxes, arrows and the eraser
---   mode    draw mode: state, keymaps and cleanup
---   ui      command line messages
local mode = require("penline.mode")

local M = {}

--- Enter draw mode in the current buffer.
function M.enable() mode.enable() end

--- Leave draw mode in the current buffer.
function M.disable() mode.disable() end

--- Toggle draw mode in the current buffer.
function M.toggle() mode.toggle() end

--- Choose the character set: "unicode" or "ascii".
---@param style "unicode"|"ascii"
function M.set_style(style)
    assert(style == "unicode" or style == "ascii", "PenLine: unknown style " .. tostring(style))
    require("penline.glyphs").style = style
end

return M
