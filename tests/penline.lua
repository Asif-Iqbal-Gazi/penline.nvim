-- Run from the repository root: nvim --clean --headless -i NONE -l tests/penline.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.notify = function() end
local echoed
vim.api.nvim_echo = function(chunks) echoed = chunks end
vim.deprecate = function(name) error("deprecated API used: " .. name) end
local penline = require("penline")
local failed = 0

local function keys(s) vim.api.nvim_feedkeys(vim.keycode(s), "mx", false) end

local function check(name, got, want)
    if not vim.deep_equal(got, want) then
        failed = failed + 1
        print(("FAIL %s\n  got:  %s\n  want: %s"):format(name, vim.inspect(got), vim.inspect(want)))
    end
end

local function case(name, input, style, lines, want)
    vim.cmd("enew!")
    vim.bo.expandtab = true
    vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    penline.set_style(style)
    penline.enable()
    keys(input)
    check(name, vim.api.nvim_buf_get_lines(0, 0, -1, false), want)
    penline.disable()
end

local RECT = "4L2J4H2K"
case("rectangle", RECT, "unicode", { "" }, { "┌───┐", "│   │", "└───┘" })
case("rectangle ascii", RECT, "ascii", { "" }, { "+---+", "|   |", "+---+" })
case("divider", RECT .. "2l2J", "unicode", { "" }, { "┌─┬─┐", "│ │ │", "└─┴─┘" })
case("crossing", "j4Lk2h2J", "unicode", { "", "" }, { "  │", "──┼──", "  │" })
case("crossing ascii", "j4Lk2h2J", "ascii", { "", "" }, { "  |", "--+--", "  |" })
case("arrow", "3L>", "unicode", { "" }, { "───►" }) -- the arrow replaces the end cell
case("arrow ascii", "3L>", "ascii", { "" }, { "--->" })
case("stops at the top left", "HK", "unicode", { "x" }, { "x" })
case("box", "<C-v>2j4l<CR>", "unicode", { "", "", "" }, { "┌───┐", "│   │", "└───┘" })
case("box from the far corner", "2j4l<C-v>2k4h<CR>", "ascii", { "", "", "" }, { "+---+", "|   |", "+---+" })
case("line from selection", "<C-v>4l<CR>", "unicode", { "" }, { "─────" })
case("erase detaches junctions", RECT .. "2l<BS>J", "unicode", { "" }, { "┌─ ─┐", "│   │", "└───┘" })
case("keeps multibyte text", "8|2L", "unicode", { "héllo" }, { "héllo  ───" })

-- one stroke command is one undo step
vim.cmd("enew!")
penline.enable()
keys("3L")
keys("u")
check("undo", vim.api.nvim_buf_get_lines(0, 0, -1, false), { "" })
penline.disable()

-- mappings and virtualedit come back
vim.cmd("enew!")
local hover = function() end
vim.keymap.set("n", "K", hover, { buf = 0, desc = "hover" })
vim.o.virtualedit = "block"
penline.enable()
check("virtualedit on", vim.o.virtualedit, "all")
penline.disable()
local k = vim.fn.maparg("K", "n", false, true)
check("K restored", { k.callback == hover, k.desc }, { true, "hover" })
check("J removed", vim.fn.maparg("J", "n"), "")
check("virtualedit restored", vim.o.virtualedit, "block")

-- erasing in ASCII, and drawing over tabs, wide characters and virtual text
case("erase ascii", "4L2h<BS>2L", "ascii", { "" }, { "--   " })
case("splits a tab", "2|2L", "ascii", { "\tx" }, { " ---    x" })
case("box inside a tab", "2|<C-v>2l<CR>", "ascii", { "\tx" }, { " ---    x" })
case("splits a wide character", "2|j", "ascii", { "界x" }, { "界x", "" })
case("draws over a wide character", "2L", "ascii", { "界x" }, { "---" })
vim.cmd("enew!")
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "ab" })
vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("t"), 0, 1, { virt_text = { { "HINT" } }, virt_text_pos = "inline" })
penline.set_style("ascii")
penline.enable()
keys("8|2L")
check("inline virtual text", vim.api.nvim_buf_get_lines(0, 0, -1, false), { "ab ---" })
penline.disable()

-- weights
vim.o.columns = 140
penline.setup({ weight = "double" })
case("double box", RECT, "unicode", { "" }, { "╔═══╗", "║   ║", "╚═══╝" })
penline.setup({ weight = "heavy" })
case("heavy box", RECT, "unicode", { "" }, { "┏━━━┓", "┃   ┃", "┗━━━┛" })
penline.setup()
case("weight key", "S" .. RECT, "unicode", { "" }, { "╔═══╗", "║   ║", "╚═══╝" })
penline.setup()
case("a branch keeps the edge's weight", "S" .. RECT .. "SS4lj2L", "unicode", { "" }, { "╔═══╗", "║   ╠──", "╚═══╝" })
penline.setup({ weight = "double" })
case("erasing keeps the neighbour's weight", RECT .. "4lj2L<BS>H", "unicode", { "" },
    { "╔═══╗", "║   ║  ", "╚═══╝" })

-- setup: keys can change, be removed, and are validated
penline.setup({ keys = { quit = "q", style = "<C-t>", arrow = false } })
vim.cmd("enew!")
penline.enable()
check("custom quit mapped", vim.fn.maparg("q", "n", false, true).desc, "PenLine: quit")
check("removed key unmapped", vim.fn.maparg(">", "n"), "")
check("default replaced", vim.fn.maparg("s", "n"), "")
penline.setup() -- changing keys while drawing must not strand mappings
penline.disable()
check("old custom key removed", vim.fn.maparg("q", "n"), "")
for name, opts in pairs({
    option = { colour = "red" }, value = { style = "emoji" }, action = { keys = { jump = "x" } },
    type = { keys = { quit = 1 } }, duplicate = { keys = { quit = "<bs>" } },
}) do
    check("setup rejects bad " .. name, (pcall(penline.setup, opts)), false)
end

-- key list window
penline.setup()
vim.cmd("enew!")
penline.enable()
local windows = #vim.api.nvim_list_wins()
keys("g?")
check("help opens", #vim.api.nvim_list_wins(), windows + 1)
keys("g?")
check("help closes", #vim.api.nvim_list_wins(), windows)
keys("g?")
penline.disable()
check("leaving closes help", #vim.api.nvim_list_wins(), windows)

-- the canvas grows downwards, and empty lines are trimmed on the way out
penline.setup()
vim.cmd("enew!")
vim.bo.shiftwidth = 4
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "" })
penline.enable()
keys("5j")
check("j passes the last line", { vim.fn.line("."), vim.api.nvim_buf_line_count(0) }, { 6, 6 })
keys("<Tab>")
check("tab goes to the next stop", vim.fn.virtcol("."), 5)
keys("l<Tab>")
check("tab from between stops", vim.fn.virtcol("."), 9)
check("tab inserts nothing", vim.api.nvim_get_current_line(), "")
keys("2<Tab>")
check("tab takes a count", vim.fn.virtcol("."), 17)
penline.disable()
check("trailing lines trimmed, original ones kept", vim.api.nvim_buf_get_lines(0, 0, -1, false), { "a", "" })
case("select past the last line", "<C-v>2j4l<CR>", "unicode", { "" }, { "┌───┐", "│   │", "└───┘" })
vim.cmd("enew!")
penline.enable()
keys("3j2L6j")
penline.disable()
check("drawing below survives the trim", vim.api.nvim_buf_get_lines(0, 0, -1, false), { "", "", "", "───" })

-- message
penline.set_style("unicode")
vim.o.columns = 140
penline.enable()
check("message badge", { echoed[1][1], echoed[1][2] }, { " DRAW ", "PenLineDraw" })
keys("<BS>")
check("erase badge", { echoed[1][1], echoed[1][2] }, { " ERASE ", "PenLineErase" })
vim.o.columns = 40
keys("<BS>")
check("narrow message", #echoed, 2)
penline.disable()

-- closing or reloading the buffer leaves nothing behind
vim.o.hidden = true
for _, command in ipairs({ "bdelete!", "bunload!", "bwipeout!", "edit!" }) do
    vim.o.virtualedit = "block"
    vim.cmd("edit " .. vim.fn.tempname())
    local buf = vim.api.nvim_get_current_buf()
    penline.enable()
    vim.cmd(command)
    check(command .. " restores virtualedit", vim.o.virtualedit, "block")
    if vim.api.nvim_buf_is_valid(buf) then vim.cmd("buffer " .. buf) end
    check(command .. " leaves no keymap", vim.fn.maparg("J", "n"), "")
    penline.enable()
    check(command .. " can enable again", vim.o.virtualedit, "all")
    penline.disable()
end

print(failed == 0 and "all penline tests passed" or (failed .. " failed"))
os.exit(failed == 0 and 0 or 1)
