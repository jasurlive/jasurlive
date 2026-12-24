# matrix

Minimal matrix rain of 0s and 1s for the terminal. One C file, no dependencies.

## Install

You need `gcc` and `make` (on Arch: `sudo pacman -S --needed base-devel`).
From this folder, pick one:

```sh
sudo make install PREFIX=/usr/local   # for all users, works right away
make install                          # just for you, in ~/.local/bin
```

Now run it from anywhere:

```sh
matrix
```

If you used the second option and get `command not found`, add `~/.local/bin`
to your `PATH`, then open a new terminal:

```sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc   # bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc    # zsh
fish_add_path ~/.local/bin                                 # fish
```

## Use

```sh
matrix          # green
matrix purple   # or blue, red, gold, white
```

## Battery

Made to be light: it runs at 10 fps, sends only the cells that changed, and stops
completely when you can't see it. On Hyprland that means its workspace is not on any
monitor, or the screen is locked. Elsewhere, and inside tmux, it stops whenever the
terminal is not focused (tmux needs `set -g focus-events on`). For even less, raise `FRAME_MS` in `matrix.c` and rebuild.

## Quit

| Keys             | Action                                      |
| ---------------- | ------------------------------------------- |
| `:q` then `Enter`| quit, like Helix (`:q!` and `:quit` work too) |
| `Ctrl-X`         | quit immediately                            |

`Esc` closes the `:` prompt. Other keys, including `Ctrl-C` and plain `q`, do nothing.

## Uninstall

It is a single file, so delete the one you installed:

```sh
rm ~/.local/bin/matrix            # installed with: make install
sudo rm /usr/local/bin/matrix     # installed with: sudo make install PREFIX=/usr/local
```

Or, from this folder, `make uninstall` (or `sudo make uninstall PREFIX=/usr/local`)
does the same. Not sure which one you have? Run `command -v matrix`.

## Troubleshooting

- **Wrong colors:** use a truecolor terminal such as kitty, alacritty or foot.
