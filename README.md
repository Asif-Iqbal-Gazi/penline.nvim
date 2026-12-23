<p align="center"><img src="assets/icon.svg" width="112" alt="PenLine icon"></p>

<h1 align="center">PenLine</h1>

<p align="center">Draw ASCII and Unicode diagrams in Neovim with <code>HJKL</code>.</p>

Requires Neovim 0.12 or newer (tested on 0.13). No dependencies.

```
┌─────┐      ┌─────┐
│ api │─────►│ db  │
└─────┘      └─────┘
```

<p align="center"><img src="assets/demo.gif" width="560" alt="Drawing two boxes and an arrow"></p>

## Install (lazy.nvim)

```lua
{
    "Asif-Iqbal-Gazi/penline.nvim",
    keys = {
        { "<leader>tv", function() require("penline").toggle() end, desc = "Toggle Draw Mode" },
    },
}
```

## Keys in draw mode

| Key | Action |
|---|---|
| `h` `j` `k` `l` | move; `j` adds lines at the bottom |
| `Tab` | jump right to the next tab stop |
| `H` `J` `K` `L` | draw (takes a count) |
| `>` | arrowhead, pointing the way you last drew |
| `Ctrl-V`, select, `Enter` | box or straight line |
| `Backspace` | switch between pen and eraser |
| `s` | switch between Unicode and ASCII |
| `S` | cycle single, double and heavy lines (Unicode) |
| `g?` | show the key list |
| `Esc` | leave draw mode |

Leaving draw mode restores your buffer mappings and `virtualedit`.

In ASCII mode, a `-` or `|` in ordinary text can join with a line drawn next to it.

Closing or reloading a buffer also ends draw mode.

## Options

`setup()` is optional. With lazy.nvim, put only what you want to change in `opts`:

```lua
opts = {
    style = "ascii",           -- "unicode" (default) or "ascii"
    weight = "double",         -- "single" (default), "double" or "heavy"
    keys = {
        quit = "q",            -- instead of <Esc>
        arrow = false,         -- leave unmapped
    },
},
```

The key names are `left`, `down`, `up`, `right`, `move_down`, `tab`, `arrow`, `erase`, `style`,
`weight`, `help`, `quit` and `box`. See `:help penline`.

## API

```lua
local penline = require("penline")
penline.enable()            -- current buffer
penline.disable()
penline.toggle()
penline.set_style("ascii")  -- or "unicode"
```

## Highlights

| Group | Default link |
|---|---|
| `PenLineDraw` | `IncSearch` |
| `PenLineErase` | `Substitute` |
| `PenLineKey` | `Special` |
| `PenLineText` | `Comment` |

## Tests

```sh
nvim --clean --headless -i NONE -l tests/penline.lua
```

## License

[MIT](LICENSE)
