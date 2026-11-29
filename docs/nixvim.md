# Neovim via nixvim

Config: `modules/dev/nixvim.nix`, aspect `nixvim`, included only on `zik-pc`.

## How it works

- Neovim is installed from nixpkgs, and so are the plugins. There's no separate `lazy.nvim` or
  `~/.config/nvim` folder: everything is described in a single `.nix` file.
- Changes are applied like any other part of the system:
  `sudo nixos-rebuild switch --flake ~/standnix#zik-pc`.
- Plugins aren't downloaded on first launch — they're already in `/nix/store`.
- If something doesn't work — `:messages` shows the errors, `:checkhealth` — the status.

## Launch

```sh
nvim file.nix   # open a file
nvim .          # open a directory (file tree)
vim file        # same thing, vim is an alias for nvim
```

Exit: `:q` (close window), `:wq` (save and exit), `:q!` (exit without saving).

## Modes

| Mode | How to enter | What it does |
| --- | --- | --- |
| Normal | `Esc` | movement and commands |
| Insert | `i`, `a`, `o` | text entry |
| Visual | `v`, `V`, `Ctrl-v` | selection |
| Command | `:` | commands like `:w`, `:q` |

You spend almost all your time in Normal. In Insert you type text, then press `Esc` right away.

## Movement (Normal)

| Key | Where |
| --- | --- |
| `h` `j` `k` `l` | left, down, up, right |
| `w` / `b` | word forward / backward |
| `0` / `$` | start / end of line |
| `gg` / `G` | start / end of file |
| `Ctrl-d` / `Ctrl-u` | half page down / up |
| `{` / `}` | paragraph forward / backward |
| `%` | to the matching bracket |

## Editing

| Key | What it does |
| --- | --- |
| `i` / `a` | insert before / after the cursor |
| `o` / `O` | new line below / above |
| `dd` / `yy` / `p` | delete line / yank / paste |
| `ciw` | replace the word under the cursor |
| `x` | delete a character |
| `u` / `Ctrl-r` | undo / redo |
| `.` | repeat the last action |
| `>>` / `<<` | shift indentation |

## Search and replace

- `/text` — search forward, `n` / `N` — next / previous.
- `*` — search for the word under the cursor.
- `:%s/old/new/g` — replace throughout the whole file.
- `:noh` — clear search highlighting.

## My keybindings

Leader is the space bar. Press space and wait: which-key will show the continuations.

| Keys | Action |
| --- | --- |
| `<leader>w` | save |
| `<leader>q` | close window |
| `<leader>e` | file tree (neo-tree) |
| `<leader>ff` | find a file (telescope) |
| `<leader>fg` | search text across the project |
| `<leader>fb` | list of open buffers |
| `<leader>t` | terminal (toggleterm, exit with `exit`) |
| `<leader>d` | diagnostics under the cursor |

## LSP (hints, goto, rename)

Configured servers: `nixd` (Nix), `lua_ls` (Lua), `pyright` (Python).
They work right away for these file types.

| Keys | Action |
| --- | --- |
| `K` | show symbol documentation |
| `<leader>gd` | go to definition |
| `<leader>gr` | list references |
| `<leader>rn` | rename symbol across the project |
| `<leader>ca` | available actions (imports, fixes) |
| `Ctrl-n` / `Ctrl-p` | select a completion suggestion |
| `Ctrl-Space` | trigger completion manually |
| `Enter` | accept a suggestion |

Diagnostics: `]d` / `[d` — next / previous error (built-in mappings
in Neovim 0.11), `:lua vim.diagnostic.setloclist()` — all errors in a list.

## Git

`gitsigns`: markers for changed lines are visible on the left.
`]c` / `[c` — next / previous change, `:Gitsigns preview_hunk` — to preview.

## How to change the config

To add a plugin — append to `plugins` in `modules/dev/nixvim.nix`:

```nix
plugins.telescope.enable = true;
```

To add a mapping — to the `keymaps` list:

```nix
{
  mode = "n";
  key = "<leader>x";
  action = "<cmd>CommandName<cr>";
  options.desc = "What it does";
}
```

To check without switching the system:

```sh
nix eval --raw .#nixosConfigurations.zik-pc.config.system.build.toplevel.drvPath
```

To apply:

```sh
sudo nixos-rebuild switch --flake ~/standnix#zik-pc
```

## If something breaks

- `:messages` — startup errors and warnings.
- `:checkhealth` — check of plugins and LSP.
- `:LspInfo` — which servers are attached to the current file.
- Build error — Nix will suggest the correct option name itself
  (`Did you mean ...`); plugin renames are quite common.
