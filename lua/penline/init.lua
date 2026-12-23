--- PenLine: draw lines and boxes with HJKL, in Unicode or ASCII.
---
--- This module is the public API. The work is split over:
---   glyphs  which characters exist and which sides they connect
---   canvas  reading and writing buffer cells by screen column
---   draw    lines, boxes, arrows and the eraser
---   mode    draw mode: state, keymaps and cleanup
---   config  options and setup()
---   ui      messages and the key list
local config = require("penline.config")
local glyphs = require("penline.glyphs")
local mode = require("penline.mode")

local M = {}

--- Optional: change the starting style, line weight or draw mode keys.
---@param opts? { style?: string, weight?: string, keys?: table<string, string|false> }
function M.setup(opts)
    config.setup(opts)
    glyphs.style, glyphs.weight = config.options.style, config.options.weight
end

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
    glyphs.style = style
end

return M
