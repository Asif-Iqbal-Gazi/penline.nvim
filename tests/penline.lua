-- Run from the repository root: nvim --clean --headless -i NONE -l tests/penline.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.notify = function() end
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
    penline.style = style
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
vim.keymap.set("n", "K", hover, { buffer = 0, desc = "hover" })
vim.o.virtualedit = "block"
penline.enable()
check("virtualedit on", vim.o.virtualedit, "all")
penline.disable()
local k = vim.fn.maparg("K", "n", false, true)
check("K restored", { k.callback == hover, k.desc }, { true, "hover" })
check("J removed", vim.fn.maparg("J", "n"), "")
check("virtualedit restored", vim.o.virtualedit, "block")

print(failed == 0 and "all penline tests passed" or (failed .. " failed"))
os.exit(failed == 0 and 0 or 1)
