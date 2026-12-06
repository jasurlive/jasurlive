
#
# jasur's ~/.bashrc — Windows / Git Bash v1.0
#
# Setup: copy to ~/.bashrc (i.e. C:\Users\jasur\.bashrc)

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# ─── Environment ──────────────────────────────────────────────────────

export PATH="$HOME/.local/bin:$PATH"   # zoxide and other local binaries

# clean history: no dupes, no leading-space cmds, drop typo'd commands
HISTSIZE=10000
HISTFILESIZE=10000
HISTCONTROL=ignoreboth:erasedups
HISTIGNORE='ls:l:la:cd:hs:clear:exit:pwd'
shopt -s histappend cmdhist
_histclean() {
    local e=$?
    case $e in 2|126|127) history -d -1 2>/dev/null ;; esac  # syntax / not found
    history -a
}

# ex=00: executables keep their extension color (an executable .sh stays Shell green)
LS_COLORS='di=38;5;187:ln=36:ex=00:fi=0'
# code files: GitHub's language colors (github/linguist) as 24-bit color;
# colors too dark for a dark terminal are lightened (GitHub's original in the comment)
_lsc() { # $1 = hex color, rest = extensions
    local h=$1 e; shift
    for e; do LS_COLORS+=":*.$e=38;2;$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))"; done
}
_lsc 89e051 sh bash zsh                 # Shell
_lsc f1e05a js jsx mjs cjs              # JavaScript
_lsc 528ecf ts tsx mts cts              # TypeScript        (3178c6)
_lsc 6191b9 py pyw                      # Python            (3572A5)
_lsc dd681f ipynb                       # Jupyter Notebook  (DA5B0B)
_lsc 8b8b8b c h                         # C                 (555555)
_lsc f34b7d cpp cc cxx hpp hh           # C++
_lsc 459e33 cs                          # C#                (178600)
_lsc dea584 rs                          # Rust
_lsc 00ADD8 go                          # Go
_lsc b88030 java                        # Java              (b07219)
_lsc A97BFF kt kts                      # Kotlin
_lsc F05138 swift                       # Swift
_lsc 00B4AB dart                        # Dart
_lsc 808ab3 php                         # PHP               (4F5D95)
_lsc b28181 rb                          # Ruby              (701516)
_lsc 8585c2 lua                         # Lua               (000080)
_lsc 198CE7 r                           # R
_lsc e66140 html htm                    # HTML              (e34c26)
_lsc 9d7cbe css                         # CSS               (663399)
_lsc cd689a scss                        # SCSS              (c6538c)
_lsc 41b883 vue                         # Vue
_lsc ff3e00 svelte                      # Svelte
_lsc ff5a03 astro                       # Astro
_lsc b67c60 sol                         # Solidity          (AA6746)
_lsc 8b8b8b json                        # JSON              (292929)
_lsc dd666a yaml yml                    # YAML              (cb171e)
_lsc ba7b64 toml                        # TOML              (9c4221)
_lsc 4c90c5 xml                         # XML               (0060ac)
_lsc d1dbe0 ini conf                    # INI
_lsc e5d559 env                         # Dotenv
_lsc 6b8cc7 md                          # Markdown          (083fa1)
_lsc fcb32c mdx                         # MDX
_lsc e38c00 sql                         # SQL
_lsc 5c9776 csv                         # CSV               (237346)
_lsc 88dddd patch diff                  # Diff
_lsc ff9900 svg                         # SVG
unset -f _lsc
# everything else (documents, media, archives): unchanged
LS_COLORS+=':*.txt=38;5;250:*.log=38;5;244:*.pdf=38;5;203:*.docx=38;5;203:*.xlsx=38;5;82:*.pptx=38;5;208:*.png=38;5;213:*.jpg=38;5;213:*.jpeg=38;5;213:*.gif=38;5;213:*.webp=38;5;213:*.mp3=38;5;141:*.wav=38;5;141:*.flac=38;5;141:*.mp4=38;5;205:*.mkv=38;5;205:*.avi=38;5;205:*.webm=38;5;205:*.zip=38;5;208:*.tar=38;5;208:*.gz=38;5;208:*.xz=38;5;208:*.zst=38;5;208:*.7z=38;5;208:*.rar=38;5;208:*.iso=38;5;208:*.db=38;5;39:*.sqlite=38;5;39:*.lock=38;5;244:*.bak=38;5;244:*.tmp=38;5;244'
export LS_COLORS

# ─── Prompt ───────────────────────────────────────────────────────────

# read the branch straight from .git/HEAD — no git.exe launch (fast on Windows)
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

PROMPT_COMMAND="__git_branch;_histclean;$PROMPT_COMMAND"
PS1='\[\e[38;2;150;210;240m\]\u@\h \[\e[38;5;110m\]\w\[\e[38;5;108m\]$__gb\[\e[38;5;117m\]❯ \[\e[0m\]'

# only re-index on directory change, not after every command (one less .exe launch)
eval "$(zoxide init bash --hook pwd)"

# ─── Functions ────────────────────────────────────────────────────────

# cd normally; fall through to zoxide when the target isn't a real dir
cd() {
    if [ -d "$1" ] || [ -z "$1" ]; then
        builtin cd "$@"
    else
        z "$@"
    fi
}

# Find files by name
ff() { find . -iname "*$1*"; }

# Find text inside files
ft() { grep -Rni -- "$1" .; }

# open VS Code in the current folder
c() { code .; }

# ls with folders as name/ (slash in the same color as the name)
_ls() {
    if [[ -t 1 ]]; then
        command ls -Cp --color=always -w "${COLUMNS:-80}" "$@" | sed 's/\x1b\[0m\//\/\x1b[0m/g'
    else
        command ls -p "$@"
    fi
}

# copy/paste files via a tracked list (cp, keep both)
copy() {
    : > ~/.copyfiles
    for f in "$@"; do realpath -e -- "$f" >> ~/.copyfiles || return 1; done
}

cpaste() {
    [[ -s ~/.copyfiles ]] || { echo "Nothing to copy"; return 1; }
    while IFS= read -r f; do
        [[ -e "$f" ]] && cp -anv -- "$f" .
    done < ~/.copyfiles
    rm -f ~/.copyfiles
}

# grab/paste files via a tracked list (mv)
grab() {
    : > ~/.grabfiles
    for f in "$@"; do realpath -e -- "$f" >> ~/.grabfiles || return 1; done
}

gpaste() {
    [[ -s ~/.grabfiles ]] || { echo "Nothing to move"; return 1; }
    while IFS= read -r f; do [[ -e "$f" ]] && mv -vn -- "$f" .; done < ~/.grabfiles
    rm -f ~/.grabfiles
}

# copy files to the Windows clipboard (paste into Explorer)
cc() {
    (($#)) || { echo "Usage: cc <file|folder> [...]"; return 1; }
    local p args=()
    for p in "$@"; do
        [[ -e "$p" ]] && args+=("'$(cygpath -w "$p")'") || echo "✗ Not found: $p"
    done
    ((${#args[@]})) || return 1
    local IFS=,
    powershell.exe -NoProfile -Command "Set-Clipboard -Path ${args[*]}"
    echo "✓ Copied ${#args[@]} item(s) to clipboard"
}

# zp <items...>  → zip files/folders (uses PowerShell, always present on Windows)
#   one item:   zp my_folder      → my_folder.zip
#   many items: zp *              → firstname+3dirs+2files.zip
zp() {
    (($#)) || { echo "Usage: zp <file|folder> [...]   (e.g. zp *)"; return 1; }
    local f name out n=1 dirs=0 files=0 win=()
    for f in "$@"; do [[ -e "$f" ]] || { echo "✗ Not found: $f"; return 1; }; done
    for f in "${@:2}"; do
        if [[ -d "$f" ]]; then dirs=$((dirs + 1)); else files=$((files + 1)); fi
    done
    name=$(basename -- "$(realpath -- "$1")")
    [[ -f "$1" && "$name" == ?*.* ]] && name="${name%.*}"   # report.pdf → report
    ((dirs))  && name+="+${dirs}dir$( ((dirs > 1)) && echo s)"
    ((files)) && name+="+${files}file$( ((files > 1)) && echo s)"
    out="$name.zip"
    while [[ -e "$out" ]]; do out="$name-$((n++)).zip"; done
    for f in "$@"; do win+=("'$(cygpath -w "$f")'"); done
    local IFS=,
    powershell.exe -NoProfile -Command "Compress-Archive -Path ${win[*]} -DestinationPath '$(cygpath -w "$out")' -Force" \
        && echo "✓ $out ($(du -h -- "$out" | cut -f1))"
}

# uz <archive> [...]  → extract into a folder named after the archive
uz() {
    (($#)) || { echo "Usage: uz <archive.zip> [...]"; return 1; }
    local a base dest n
    for a in "$@"; do
        [[ -f "$a" ]] || { echo "✗ Not found: $a"; continue; }
        base="${a##*/}"; base="${base%.*}"; base="${base%.tar}"
        dest="$base"; n=1
        while [[ -e "$dest" ]]; do dest="$base-$((n++))"; done
        mkdir -- "$dest" || return 1
        if [[ "$a" == *.zip ]]; then
            powershell.exe -NoProfile -Command "Expand-Archive -Path '$(cygpath -w "$a")' -DestinationPath '$(cygpath -w "$dest")' -Force" \
                || { rmdir -- "$dest"; echo "✗ Failed: $a"; continue; }
        else
            tar -xf "$a" -C "$dest" || { rmdir -- "$dest"; echo "✗ Failed: $a"; continue; }
        fi
        echo "✓ $a → $dest/"
    done
}

# free a TCP port: kill whatever is LISTENING on it
#   killport 3000          killport 3000 5173 8080
killport() {
    (($#)) || { echo "Usage: killport <port> [...]"; return 1; }
    local port pid
    for port in "$@"; do
        for pid in $(netstat -ano | grep -E "[:.]$port[[:space:]].*LISTENING" | awk '{print $NF}' | sort -u); do
            echo "Killing PID $pid on port $port"
            taskkill //PID "$pid" //F >/dev/null 2>&1
        done
    done
}

# scan the local network: list every device's IP, MAC and vendor
scannetw() {
    local me subnet ip mac vendor
    me=$(route print -4 0.0.0.0 | awk '$1=="0.0.0.0" && $2=="0.0.0.0" {print $4; exit}')
    if [[ -z "$me" ]]; then
        echo "Could not detect subnet."
        return 1
    fi
    subnet=${me%.*}
    echo "Scanning $subnet.0/24..."
    for i in {1..254}; do
        ping -n 1 -w 1000 "$subnet.$i" >/dev/null 2>&1 &
    done
    wait
    printf '\033[2J\033[H'
    printf "%-16s %-18s %s\n" "IP" "MAC" "VENDOR"
    printf '%s\n' "------------------------------------------------------------"
    arp -a -N "$me" |
    awk -v s="$subnet." '
        index($1, s) == 1 &&
        $2 ~ /^([0-9a-f]{2}-){5}[0-9a-f]{2}$/ &&
        $2 !~ /^(ff-|01-00-5e)/ {
            gsub("-", ":", $2)
            print $1, $2
        }
    ' |
    while read -r ip mac; do
        vendor=$(curl -fsS --max-time 3 "https://api.macvendors.com/$mac" 2>/dev/null)
        printf "%-16s %-18s %s\n" "$ip" "$mac" "${vendor:-Unknown}"
    done
}

# clone a repo from github.com/jasurlive and cd into it
gitclone() {
    local repo="$1"
    [ -z "$repo" ] && read -rp "Repo name: " repo
    [ -z "$repo" ] && { echo "No repo name given."; return 1; }
    git clone --depth 1 "https://github.com/jasurlive/${repo}.git" && cd "$repo"
}

gpr() { gh pr create && gh pr merge --merge --delete-branch; }

# git pull every repo in the current dir
gpull() {
    local d
    for d in . */; do
        [[ -d "$d/.git" ]] || continue
        echo "${d%/}: $(git -C "$d" pull --ff-only -q &>/dev/null && echo ok || echo failed)"
    done
}

# check every repo in the current dir for things to deal with before working
#   uncommitted/untracked files, commits to pull (↓) or push (↑), stashes
gstatus() {
    local d s ahead behind changed untracked stash out
    (for d in . */; do [[ -d "$d/.git" ]] && git -C "$d" fetch -q &>/dev/null & done; wait)   # parallel fetch
    for d in . */; do
        [[ -d "$d/.git" ]] || continue
        s=$(git -C "$d" status --porcelain=v2 --branch 2>/dev/null)
        read -r ahead behind < <(sed -n 's/^# branch.ab +\([0-9]*\) -\([0-9]*\)/\1 \2/p' <<<"$s")
        changed=$(grep -c '^[12u] ' <<<"$s")
        untracked=$(grep -c '^? ' <<<"$s")
        stash=$(git -C "$d" stash list 2>/dev/null | wc -l)
        out=()
        ((changed))   && out+=("$changed changed")
        ((untracked)) && out+=("$untracked untracked")
        ((behind))    && out+=("↓$behind to pull")
        ((ahead))     && out+=("↑$ahead to push")
        ((stash))     && out+=("$stash stashed")
        grep -q '^# branch.upstream' <<<"$s" || out+=("no upstream")
        if ((${#out[@]})); then
            s=$(printf '%s, ' "${out[@]}"); echo "${d%/}: ${s%, }"
        else
            echo "${d%/}: clean"
        fi
    done
}

# push files to a remote host over scp
copyfrom() {
    local h p d IFS=$'\n'
    read -rp "user@ip: " h
    read -erp "local path (file/folder/*.ext): " p
    read -rp "remote folder: " d
    p=${p/#\~/$HOME}
    d=${d//\\//}
    echo "→ Sending $p to $h:$d"
    scp -r $p "$h":"$d" && echo "✓ Done" || echo "✗ Failed"
}

# pull files from a remote host over scp
copyhere() {
    local h p
    read -rp "user@ip: " h
    read -rp "remote path (file/folder/*.ext): " p
    p=${p//\\//}
    echo "→ Pulling $h:$p to $PWD"
    scp -r "$h":"$p" . && echo "✓ Done" || echo "✗ Failed"
}

# ─── Aliases ──────────────────────────────────────────────────────────

alias grep='grep --color=auto'
alias ls='_ls'
alias l='_ls -lh'
alias la='_ls -A'
alias fm='explorer .'                 # open current folder in Explorer
alias hs='history'
alias memory='df -h'
alias venv='source .venv/Scripts/activate'
alias shut='shutdown //s //t 0'
alias reboot='shutdown //r //t 0'

# ─── Shortcuts (key bindings) ─────────────────────────────────────────

bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'
bind 'set bell-style none'
