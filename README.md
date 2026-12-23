# penline.nvim

Draw ASCII and Unicode diagrams with `HJKL`.

```
┌─────┐      ┌─────┐
│ api │─────►│ db  │
└─────┘      └─────┘
```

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
| `h` `j` `k` `l` | move |
| `H` `J` `K` `L` | draw (takes a count) |
| `>` | arrowhead, pointing the way you last drew |
| `Ctrl-V`, select, `Enter` | box or straight line |
| `Backspace` | switch between pen and eraser |
| `s` | switch between Unicode and ASCII |
| `Esc` | leave draw mode |

Leaving draw mode restores your buffer mappings and `virtualedit`.

In ASCII mode, a `-` or `|` in ordinary text can join with a line drawn next to it.

## Tests

```sh
nvim --clean --headless -i NONE -l tests/penline.lua
```
