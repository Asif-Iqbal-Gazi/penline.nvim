--- The current buffer as a grid of cells addressed by line and screen column.
--- Neovim's own column functions do the measuring, so tabs, wide characters and
--- inline virtual text are accounted for without scanning the line in Lua.
local M = {}

local fn, api = vim.fn, vim.api

local function line_at(lnum)
    return api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1]
end

--- Find the character covering screen column `col`.
---@return string? char  nil past the end of the line
---@return integer from  byte offset where it starts
---@return integer to    byte offset where it ends
---@return integer first its first screen column (past the end: the first free one)
---@return integer last  its last screen column
local function locate(lnum, col)
    local line = line_at(lnum)
    local used = fn.virtcol({ lnum, "$" }) - 1
    if col > used then return nil, #line, #line, used + 1, used end

    local from = fn.virtcol2col(0, lnum, col) - 1
    local char = fn.matchstr(line, ".", from)
    local first = fn.virtcol({ lnum, from + 1 }, true)[1]
    -- not virtcol's end column: with virtualedit=all a tab reports a width of 1
    local width = fn.strdisplaywidth(char, first - 1)
    return char, from, from + #char, first, first + width - 1
end

--- The character at a cell, or a space for anything outside the text.
function M.get(lnum, col)
    if lnum < 1 or col < 1 or lnum > api.nvim_buf_line_count(0) then return " " end
    return (locate(lnum, col)) or " "
end

--- Put a single-width character into a cell, padding the line if needed.
function M.set(lnum, col, new)
    local char, from, to, first, last = locate(lnum, col)
    if not char then
        new = (" "):rep(col - first) .. new
    elseif last > first then -- a tab or wide character: split it into spaces
        new = (" "):rep(col - first) .. new .. (" "):rep(last - col)
    end
    api.nvim_buf_set_text(0, lnum - 1, from, lnum - 1, to, { new })
end

--- Line number and screen column of a position such as "." or "v".
--- virtualedit can place it part way into a tab or past the end of the line,
--- which is what the offset from getpos() records.
function M.position(expr)
    local _, lnum, col, off = unpack(fn.getpos(expr))
    return lnum, fn.virtcol({ lnum, col }, true)[1] + off
end

function M.move_to(lnum, col)
    vim.cmd.normal({ lnum .. "G" .. col .. "|", bang = true })
end

return M
