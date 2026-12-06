
# zoxide on Windows (Git Bash)

`z <name>` jumps to any folder you've visited before.

---

## 1. Install

In **Git Bash**:

```bash
curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
```

Puts `zoxide.exe` in `~/.local/bin`.

---

## 2. Enable

Add to `~/.bashrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
eval "$(zoxide init bash --hook pwd)"
```

Restart Git Bash. Check:

```bash
zoxide --version
```

If `~/.bashrc` isn't loaded on startup, add to `~/.bash_profile`:

```bash
[ -f ~/.bashrc ] && . ~/.bashrc
```

---

## 3. Use

```bash
z proj       # jump to best match
z foo bar    # match several words
zi foo       # picker (needs fzf)
```

Visit folders once, then `z` finds them.

---

## 4. Make it fast

zoxide is instant. The lag is Windows launching the `.exe` (emulation + Defender).

**4.1 Index only on `cd`** — already done by `--hook pwd` above. Avoids running zoxide after every command.

**4.2 Exclude from Defender** (PowerShell as Admin):

```powershell
Add-MpPreference -ExclusionProcess "zoxide.exe"
Add-MpPreference -ExclusionPath "C:\Program Files\Git"
```

Biggest speedup for all Git Bash commands.

**4.3 Cache init** — save once instead of running zoxide each shell:

```bash
zoxide init bash --hook pwd > ~/.zoxide.bash
```

Then in `~/.bashrc`:

```bash
source ~/.zoxide.bash
```

Re-run after upgrading zoxide.

**4.4 No git in prompt** — a `$(git branch)` in `PS1` launches `git.exe` every prompt. Read the branch in pure bash:

```bash
__git_branch() {
    local d=$PWD h
    __gb=
    while [[ -n $d ]]; do
        if [[ -f $d/.git/HEAD ]]; then
            read -r h < "$d/.git/HEAD"
            [[ $h == ref:* ]] && __gb=" ${h#ref: refs/heads/}" || __gb=" ${h:0:7}"
            return
        fi
        d=${d%/*}
    done
}
PROMPT_COMMAND="__git_branch;$PROMPT_COMMAND"
PS1='\w$__gb ❯ '
```

---

## 5. Measure

```bash
time zoxide query www    # a folder you've visited
```

~100 ms before Defender exclusion, ~20–50 ms after. For Linux speed, use WSL2 (`wsl --install`).

---

## Links

- zoxide — https://github.com/ajeetdsouza/zoxide
- Add-MpPreference — https://learn.microsoft.com/en-us/powershell/module/defender/add-mppreference
- WSL — https://learn.microsoft.com/en-us/windows/wsl/install
