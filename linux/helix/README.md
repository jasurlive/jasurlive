# Helix config (VS Code style)

The setup works the same on Linux and Windows.

- **Insert mode is home.** You stay in it until you press **Esc**.
- **Esc toggles modes:** Insert → Normal → Insert. In Normal mode, `i` also returns to Insert.
- **Helix always opens in Normal mode** (it has no setting to change that). Press **Esc** or **i** once to start typing.
- **The cursor shows the mode:** a thin bar in Insert, a block in Normal.
- **Normal and Select mode are read-only.** You can move, select, search and copy (`y` / Ctrl+C), but every key that changes text is disabled there. Edit in Insert mode.

| File          | What it is                                              |
| ------------- | ------------------------------------------------------- |
| `config.toml` | Editor settings + all keybindings (commented)           |
| `ignore`      | Global ignore list for the file picker / explorer / search |

---

## Install (symlink)

Symlinks make edits in this repo apply right away. Inside Helix, run `:config-reload` (or use **Ctrl+Shift+P** → `config-reload`).

### Linux

```bash
mkdir -p ~/.config/helix
ln -sf ~/www/jasurlive/linux/helix/config.toml ~/.config/helix/config.toml
ln -sf ~/www/jasurlive/linux/helix/ignore      ~/.config/helix/ignore
```

**Clipboard:** Ctrl+C / Ctrl+V need `wl-clipboard` (Wayland) or `xclip` (X11):

```bash
sudo pacman -S wl-clipboard      # Arch, Wayland
```

**Shell:** `.bashrc` has `hx() { helix "${@:-.}"; }`, so plain `hx` opens the current folder. On Arch the binary is called `helix`.

### Windows (PowerShell)

Creating symlinks needs one of these:
- **Developer Mode:** Settings → System → For developers.
- **An admin PowerShell.**

```powershell
$repo = "$HOME\www\jasurlive\linux\helix"   # ← change to where you cloned the repo
New-Item -ItemType Directory -Force "$env:APPDATA\helix" | Out-Null
New-Item -ItemType SymbolicLink -Force -Path "$env:APPDATA\helix\config.toml" -Target "$repo\config.toml"
New-Item -ItemType SymbolicLink -Force -Path "$env:APPDATA\helix\ignore"      -Target "$repo\ignore"
```

If you can't create symlinks, copy the files instead. You'll have to re-copy them after every edit:

```powershell
Copy-Item "$repo\config.toml", "$repo\ignore" "$env:APPDATA\helix\"
```

On Windows the binary is `hx`, and the clipboard works without extra installs.

### Check the setup

```bash
hx --health          # (Linux: helix --health) lists installed language servers / formatters
```

---

## Keys

`C-` = Ctrl, `S-` = Shift, `A-` = Alt. These work in **both** Insert and Normal mode unless noted.

### Files & tabs

| Key            | Action                                                      |
| -------------- | ----------------------------------------------------------- |
| Ctrl+S         | Save                                                        |
| Ctrl+X / Ctrl+Q| Quit. Refuses if unsaved; `:q!` forces it (`:q!` needs Normal mode or Ctrl+Shift+P) |
| Ctrl+P         | Find file in the folder you opened `hx` in                  |
| Ctrl+Shift+O   | Find file in the whole git project                          |
| Ctrl+E         | File explorer (folder you opened `hx` in)                   |
| Ctrl+O         | List open files                                             |
| Ctrl+Shift+P   | Command palette (every command, e.g. `config-reload`)       |
| Ctrl+Shift+G   | Search text in the whole project                            |
| Ctrl+← / →     | Previous / next tab (Ctrl+PgUp/PgDn also work)              |
| Ctrl+W         | Close tab                                                   |

**The file pickers match exact text.** Ctrl+P, Ctrl+Shift+O and Space f open with `'` already typed, so `menu` only shows paths that contain `menu`. Helix's default fuzzy matching would also show paths like `m…e…n…u`. Delete the `'` in the prompt to get fuzzy matching back. The Alt+F11 / Alt+F12 bindings in the config make this work, so don't remove them.

### Editing (Insert mode only)

| Key                 | Action                                                  |
| ------------------- | ------------------------------------------------------- |
| Ctrl+C              | Copy selection                                          |
| Ctrl+V              | Paste                                                   |
| Ctrl+A              | Select all                                              |
| Ctrl+Z              | Undo                                                    |
| Ctrl+Y / Ctrl+Shift+Z | Redo                                                  |
| Backspace           | Delete char left of cursor                              |
| Del                 | Delete selection, or char right of cursor               |
| Ctrl+Backspace / Ctrl+Del | Delete word left / right (Insert)                 |
| Ctrl+Shift+K        | Delete line                                             |
| Ctrl+/              | Toggle comment                                          |
| Ctrl+] / Shift+Tab  | Indent / unindent                                       |
| Ctrl+Enter          | New line below                                          |

### Selecting & moving

| Key                   | Action                                    |
| --------------------- | ----------------------------------------- |
| Shift+arrows          | Select                                    |
| Shift+Home / End      | Select to line start / end                |
| Ctrl+Shift+← / →      | Select word by word                       |
| Ctrl+L                | Select line (repeat for more lines)       |
| Alt+← / →             | Jump word                                 |
| Ctrl+↑ / ↓            | Jump block (paragraph)                    |
| Ctrl+Home / End       | File start / end                          |
| Mouse                 | Click, drag-select, scroll                |

### Find & format

| Key           | Action                                                    |
| ------------- | --------------------------------------------------------- |
| Ctrl+F / Ctrl+G | Find in file. Enter jumps to the first match and switches to Normal mode. Then press **Enter** / **Shift+Enter** for next / previous match, and **Esc** to type again |
| F3 / Shift+F3 | Next / previous match (`n` / `N` also work in Normal mode) |
| Ctrl+Shift+L  | Select **all** matches of the last search. The status bar then shows the match count (e.g. `12 sels`). Esc goes back to one cursor |
| Ctrl+Shift+F  | **Format selected code** (needs LSP range formatting)     |
| Shift+Alt+F   | Format whole file                                         |

### Code (LSP)

| Key          | Action              |
| ------------ | ------------------- |
| Ctrl+Space   | Autocomplete        |
| F2           | Rename symbol       |
| F12          | Go to definition    |
| Shift+F12    | Find all usages     |
| Ctrl+.       | Quick fix / actions |

### Normal mode extras

Helix's movement, selection, search and picker keys work here (`v` select mode, `:` commands, Space menu, …). Changes from the defaults:
- **Read-only:** every key that changes text does nothing (`d c r R p P o O u U . ~ > < = J &`, Backspace, Del, Tab, Ctrl+V, Ctrl+Z, Ctrl+/, Space p/P/R/c/r/a, `m s/r/d`, macros `q`/`Q`, shell `| !` …). Select mode (`v`) is locked the same way.
- **Copy** with `y` (Helix register) or **Ctrl+C** / **Space y** (system clipboard).
- **Space f** uses the same exact-match picker as Ctrl+P.
- **Space e** opens the explorer on the folder you opened `hx` in.
- Typed commands (`:` or Ctrl+Shift+P) still run as usual, so e.g. `:format` would still edit if you type it on purpose.

---

## Helix limits (not fixable in config)

Helix keys can't check whether something is selected, so they can't change what they do when a selection exists. As a result:

- **Typing, Backspace and Ctrl+V don't replace a selection.** Press **Del** first.
- **Shift+arrows include the character under the cursor**, so the selection is one character longer than in VS Code.
- **Ctrl+Shift+F** only formats the selection if the language server supports range formatting. Otherwise use **Shift+Alt+F**.
- **Helix always opens in Normal mode.**
