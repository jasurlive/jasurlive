#
# jasur's ~/.bashrc v2.2
#

# Setup: ~/.bashrc on a new machine, create a symlink or just copy it
# ln -sf ~/www/jasurlive/linux/.bashrc ~/.bashrc

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# ─── Environment ──────────────────────────────────────────────────────

export PATH="$HOME/.local/bin:$PATH"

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
PROMPT_COMMAND='_histclean'

# ex: runnable files are bold Shell green (89e051); ls gives ex priority over the
# extension color, so a non-executable .sh falls through to the paler color below
LS_COLORS='di=38;5;187:ln=36:ex=1;38;2;137;224;81:fi=0'
# code files: GitHub's language colors (github/linguist) as 24-bit color;
# colors too dark for a dark terminal are lightened (GitHub's original in the comment)
_lsc() { # $1 = hex color, rest = extensions
    local h=$1 e; shift
    for e; do LS_COLORS+=":*.$e=38;2;$((16#${h:0:2}));$((16#${h:2:2}));$((16#${h:4:2}))"; done
}
_lsc 6e8a5c sh bash zsh                 # Shell, not executable (paled 89e051)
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

PS1='\[\e[38;2;150;210;240m\]\u@\h \[\e[38;5;110m\]\w\[\e[38;5;108m\]$(git_branch)\[\e[38;5;117m\]❯ \[\e[0m\]'

eval "$(zoxide init bash)"

# ─── Functions ────────────────────────────────────────────────────────

git_branch() {
    local branch
    branch=$(git branch --show-current 2>/dev/null)
    [[ -n "$branch" ]] && printf "(%s)" "$branch"
}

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

hx() { helix "${@:-.}"; }

fr() { firefox "${@:-.}"; }

c() { setsid -f code . >/dev/null 2>&1; }

# claude, with all its usual args: cl, cl -c, cl -r, cl "fix this", cl mcp list
cl() { claude "$@"; }

wifi() { nmcli -f IN-USE,SSID,SIGNAL,SECURITY device wifi list; }

connect() { nmcli --ask device wifi connect "$*"; }

scale1() { sed -i 's/scale = [0-9.]*/scale = 1/' ~/.config/hypr/monitors.lua; }

scale2() { sed -i 's/scale = [0-9.]*/scale = 1.25/' ~/.config/hypr/monitors.lua; }

batterylive() {
    watch -n 2 'upower -i "$(upower -e | grep BAT)" | grep -E "energy:|energy-full:|energy-rate:|percentage:|time to empty:"'
}

batteryrep() {
    upower -i "$(upower -e | grep BAT)" | grep -E 'state|energy'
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

# copy files to the Wayland clipboard (paste into a file manager)
cc() {
    [[ $# -gt 0 ]] || { echo "Usage: cc <file|folder> [...]"; return 1; }
    local uris=() file
    for file in "$@"; do
        if [[ -e "$file" ]]; then
            uris+=("$(python3 -c 'import pathlib,sys; print(pathlib.Path(sys.argv[1]).resolve().as_uri())' "$file")")
        else
            echo "✗ Not found: $file"
        fi
    done
    ((${#uris[@]})) || return 1
    {
        printf 'copy\n'
        printf '%s\n' "${uris[@]}"
    } | wl-copy --type 'x-special/gnome-copied-files' &&
    printf '%s\r\n' "${uris[@]}" | wl-copy --type 'text/uri-list'
    echo "✓ Clipboard prepared: ${#uris[@]} item(s)"
}

# linux version of scannetw
scannetw() {
    local subnet ip mac vendor
    subnet=$(ip -4 route get 1.1.1.1 2>/dev/null |
        awk '{for(i=1;i<=NF;i++) if($i=="src") {split($(i+1),a,"."); print a[1]"."a[2]"."a[3]; exit}}')
    if [[ -z "$subnet" ]]; then
        echo "Could not detect subnet."
        return 1
    fi
    echo "Scanning $subnet.0/24..."
    for i in {1..254}; do
        ping -c 1 -W 1 "$subnet.$i" >/dev/null 2>&1 &
    done
    wait
    printf '\033[2J\033[H'
    printf "%-16s %-18s %s\n" "IP" "MAC" "VENDOR"
    printf '%s\n' "------------------------------------------------------------"
    ip neigh show |
    awk -v subnet="$subnet" '
        $1 ~ "^" subnet "\\." &&
        $0 ~ /lladdr/ {
            for(i=1;i<=NF;i++)
                if($i=="lladdr") {
                    print $1, tolower($(i+1))
                    break
                }
        }
    ' |
    while read -r ip mac; do
        vendor=$(curl -fsS --max-time 3 "https://api.macvendors.com/$mac" 2>/dev/null)
        printf "%-16s %-18s %s\n" "$ip" "$mac" "${vendor:-Unknown}"
    done
}

# usb — list, mount, unmount, format and flash USB drives
#
#   usb                                  list block devices (find your USB, e.g. sda1)
#   usb mount sda1                       mount /dev/sda1 at /mnt/usb-sda1 and cd into it
#   usb sda1                             same as "usb mount sda1" (short form)
#   usb unmount sda1                     unmount /dev/sda1 wherever it is mounted
#   usb unmount                          unmount ALL USBs mounted with this function
#
# Each stick gets its own folder (/mnt/usb-sda1, /mnt/usb-sdb1, ...), so you
# can have several plugged in at once. FAT32/NTFS sticks are mounted as your
# user, so you can copy files to them without sudo.
#   usb format --fat32 sda1              format /dev/sda1 as FAT32 (label "USB")
#   usb format --ntfs sda1               format /dev/sda1 as NTFS  (label "USB")
#   usb format --fat32 sda1 MYSTICK      format with a custom label
#   usb format --fat32 sdb               WHOLE stick: wipe all partitions (e.g. an
#                                        old Arch/Windows ISO), make one partition
#                                        sdb1 using all the space, format it
#
# Formatting ERASES everything on the partition. It only works on USB devices
# and asks you to type "yes" first. Needs: dosfstools (FAT32), ntfsprogs (NTFS)
#   sudo pacman -S dosfstools ntfsprogs
#
#   usb flash sdb                        make a bootable stick: asks for the ISO path,
#                                        checks it, then writes it to the WHOLE stick
#                                        (sdb, not sdb1). ERASES everything on it.
#                                        Confirm with Enter, y or yes
#
# Works with Linux ISOs (Arch, Ubuntu, ...). Windows ISOs don't boot when written
# this way, so they are refused: use Ventoy or WoeUSB for those.
usb() {
    local mountpoint="/mnt/usb"
    local cmd="$1"

    case "$cmd" in
    "")
        lsblk -o NAME,TRAN,LABEL,SIZE,FSTYPE,MOUNTPOINTS
        ;;

    unmount | umount)
        # leave the mount dir first, otherwise umount says "target is busy"
        [[ "$PWD" == "$mountpoint"* ]] && cd ~
        local t
        if [[ -n "$2" ]]; then
            t=$(findmnt -rno TARGET "/dev/$2" | head -n1)
            sudo umount "/dev/$2" || return 1
            echo "USB /dev/$2 unmounted."
            # remove the empty /mnt/usb-sda1 folder
            [[ "$t" == "$mountpoint"* ]] && sudo rmdir "$t" 2>/dev/null
        else
            # no device given: unmount every USB mounted by this function
            local any=""
            while read -r t; do
                sudo umount "$t" && echo "Unmounted: $t" && any=1
            done < <(findmnt -rno TARGET | grep -E "^$mountpoint(-|$)" | tac)
            [[ -n "$any" ]] || echo "No USB mounted."
            sudo rmdir "$mountpoint"-* 2>/dev/null
        fi
        ;;

    format)
        local fs="" name="" label="USB"
        shift
        # options and device can be in any order: usb format sda1 --ntfs
        while (($#)); do
            case "$1" in
            --fat32 | --fat | --vfat) fs="fat32" ;;
            --ntfs | --nfts) fs="ntfs" ;;
            -*) echo "Unknown option: $1"; return 1 ;;
            *) if [[ -z "$name" ]]; then name="$1"; else label="$1"; fi ;;
            esac
            shift
        done
        if [[ -z "$fs" || -z "$name" ]]; then
            echo "Usage: usb format --fat32|--ntfs <device> [label]   (e.g. usb format --fat32 sda1)"
            return 1
        fi

        local dev="/dev/$name"
        [[ -b "$dev" ]] || { echo "Device not found: $dev"; return 1; }

        # safety: only allow devices connected over USB (never your internal disk)
        local parent tran
        parent=$(lsblk -no PKNAME "$dev" | head -n1)
        tran=$(lsblk -ndo TRAN "/dev/${parent:-$name}")
        if [[ "$tran" != "usb" ]]; then
            echo "✗ $dev is not a USB device (transport: ${tran:-unknown}). Refusing to format."
            return 1
        fi

        # check the formatting tool is installed
        local tool pkg
        if [[ "$fs" == "fat32" ]]; then tool="mkfs.fat" pkg="dosfstools"; else tool="mkfs.ntfs" pkg="ntfsprogs"; fi
        if ! command -v "$tool" &>/dev/null; then
            echo "✗ $tool not found. Install it: sudo pacman -S $pkg"
            return 1
        fi

        lsblk -o NAME,TRAN,LABEL,SIZE,FSTYPE,MOUNTPOINTS "$dev"
        echo
        local ans
        read -rp "ERASE ALL DATA on $dev and format as ${fs^^} (label: $label)? Type 'yes': " ans
        [[ "$ans" == "yes" ]] || { echo "Cancelled."; return 1; }

        # unmount it (and any of its partitions) if mounted anywhere
        [[ "$PWD" == "$mountpoint"* ]] && cd ~
        local p mp
        while read -r p mp; do
            [[ -n "$mp" ]] && { sudo umount "$p" || return 1; }
        done < <(lsblk -lnpo NAME,MOUNTPOINT "$dev")

        # whole disk (e.g. sdb): wipe old partitions/ISO, make one new partition
        # that fills the stick, then format that partition (e.g. sdb1)
        if [[ "$(lsblk -ndo TYPE "$dev")" == "disk" ]]; then
            command -v parted &>/dev/null || { echo "✗ parted not found: sudo pacman -S parted"; return 1; }
            echo "Wiping $dev and creating a single partition..."
            sudo wipefs -a "$dev"?* &>/dev/null
            sudo wipefs -a "$dev" >/dev/null || return 1
            sudo parted -s "$dev" mklabel msdos mkpart primary "$fs" 1MiB 100% || return 1
            sudo partprobe "$dev" 2>/dev/null
            sudo udevadm settle
            dev=$(lsblk -lnpo NAME,TYPE "$dev" | awk '$2 == "part" { print $1; exit }')
            [[ -b "$dev" ]] || { echo "✗ New partition not found."; return 1; }
            # the new partition may still have old filesystem signatures on it
            sudo wipefs -a "$dev" >/dev/null
        fi

        if [[ "$fs" == "fat32" ]]; then
            # FAT32 labels: max 11 chars, uppercase
            label="${label^^}"
            sudo mkfs.fat -F 32 -n "${label:0:11}" "$dev" || return 1
        else
            # -f = quick format (skips zeroing the whole drive)
            sudo mkfs.ntfs -f -L "$label" "$dev" || return 1
        fi
        sync
        echo "✓ $dev formatted as ${fs^^}."
        ;;

    flash)
        local name="${2#/dev/}"
        [[ -z "$name" ]] && { echo "Usage: usb flash <device>   (e.g. usb flash sdb)"; return 1; }
        local dev="/dev/$name"
        [[ -b "$dev" ]] || { echo "Device not found: $dev"; return 1; }
        if [[ "$(lsblk -ndo TYPE "$dev")" != "disk" ]]; then
            echo "✗ $dev is not a whole disk. Use the stick itself, e.g. sdb instead of sdb1."
            return 1
        fi

        # safety: only allow devices connected over USB (never your internal disk)
        local tran
        tran=$(lsblk -ndo TRAN "$dev")
        if [[ "$tran" != "usb" ]]; then
            echo "✗ $dev is not a USB device (transport: ${tran:-unknown}). Refusing to flash."
            return 1
        fi

        # ask for the ISO until we get a good one (-e: Tab completes the path)
        local iso
        while true; do
            read -rep "ISO file path (empty to cancel): " iso || { echo; echo "Cancelled."; return 1; }
            # clean up pasted paths: outer spaces, quotes, "\ " escapes, ~
            iso="${iso#"${iso%%[![:space:]]*}"}"
            iso="${iso%"${iso##*[![:space:]]}"}"
            [[ -z "$iso" ]] && { echo "Cancelled."; return 1; }
            if [[ "$iso" == \'*\' || "$iso" == \"*\" ]]; then iso="${iso:1:-1}"; fi
            [[ "$iso" == "~/"* ]] && iso="$HOME/${iso:2}"
            [[ -f "$iso" ]] || iso="${iso//\\/}"

            [[ -f "$iso" && -r "$iso" ]] || { echo "✗ File not found or not readable: $iso"; continue; }
            iso=$(realpath -- "$iso") # full path, because we may cd away below

            # USB-bootable ISOs have a boot sector ending in 55 aa, Windows ISOs don't
            if [[ "$(od -An -tx1 -j510 -N2 -- "$iso" | tr -d ' \n')" != "55aa" ]]; then
                echo "✗ This file can't boot from USB when written directly (Windows ISO?)."
                echo "  Use Ventoy or WoeUSB for it."
                continue
            fi
            if (($(stat -c %s -- "$iso") > $(lsblk -bndo SIZE "$dev"))); then
                echo "✗ The ISO is bigger than $dev."
                continue
            fi
            if lsblk -lnpo NAME "$dev" | grep -qxF -- "$(findmnt -nvo SOURCE -T "$iso")"; then
                echo "✗ The ISO is on $dev itself. Copy it to your disk first."
                continue
            fi
            break
        done
        echo "✓ All good: $(basename -- "$iso") ($(du -h --apparent-size -- "$iso" | cut -f1))"
        echo
        lsblk -o NAME,TRAN,MODEL,LABEL,SIZE,FSTYPE,MOUNTPOINTS "$dev"
        echo
        local ans
        # Ctrl+D cancels; only a real Enter counts as yes
        read -rp "ERASE ALL DATA on $dev and flash? [Y/n]: " ans || { echo; echo "Cancelled."; return 1; }
        case "${ans,,}" in
        "" | y | yes) ;;
        *) echo "Cancelled."; return 1 ;;
        esac

        # unmount all its partitions if mounted anywhere
        [[ "$PWD" == "$mountpoint"* ]] && cd ~
        local p mp
        while read -r p mp; do
            [[ -n "$mp" ]] && { sudo umount "$p" || return 1; }
        done < <(lsblk -lnpo NAME,MOUNTPOINT "$dev")

        # conv=fsync: dd only finishes once everything is really on the stick
        sudo wipefs -a "$dev" >/dev/null || return 1
        if ! sudo dd if="$iso" of="$dev" bs=4M iflag=fullblock oflag=direct conv=fsync status=progress; then
            echo "✗ Flashing failed, the stick is not usable. Try again."
            return 1
        fi
        sudo udevadm settle
        echo "✓ $(basename -- "$iso") flashed to $dev. You can unplug it and boot from it."
        ;;

    *)
        # "usb mount sda1" or the short form "usb sda1"
        local name="$1"
        [[ "$cmd" == "mount" ]] && name="$2"
        [[ -z "$name" ]] && { echo "Usage: usb mount <device>   (e.g. usb mount sda1)"; return 1; }
        local dev="/dev/$name"
        if [[ ! -b "$dev" ]]; then
            echo "Device not found: $dev"
            return 1
        fi
        # already mounted? just go there
        local target
        target=$(findmnt -rno TARGET "$dev" | head -n1)
        if [[ -n "$target" ]]; then
            echo "Already mounted at: $target"
            cd "$target"
            return
        fi

        # each stick gets its own folder: sda1 → /mnt/usb-sda1
        target="$mountpoint-$name"
        sudo mkdir -p "$target"
        # FAT/NTFS have no Linux owners: mount them as you, so you can write without sudo
        local opts=()
        case "$(lsblk -no FSTYPE "$dev")" in
        vfat | ntfs | exfat) opts=(-o "uid=$(id -u),gid=$(id -g)") ;;
        esac
        sudo mount "${opts[@]}" "$dev" "$target" || { sudo rmdir "$target"; return 1; }
        echo "Mounted at: $target"
        cd "$target"
        ;;
    esac
}

# clone a repo from GitHub and cd into it
#   gitclone              → pick the owner (you, your orgs, collaborators), then type the repo name
#   gitclone repo         → pick the owner only
#   gitclone owner/repo   → no questions
gitclone() {
    local me="jasurlive" repo="$1" owner pick i
    if [[ "$repo" == */* ]]; then
        owner="${repo%%/*}" repo="${repo#*/}"
    else
        # you first, then your orgs + owners of every repo shared with you
        local owners=("$me")
        mapfile -t -O 1 owners < <({
            gh api --paginate 'user/orgs?per_page=100' --jq '.[].login'
            gh api --paginate 'user/repos?per_page=100' --jq '.[].owner.login'
        } 2>/dev/null | grep -vixF -- "$me" | sort -fu)
        ((${#owners[@]} > 1)) || echo "No other owners found (offline, or not logged in to gh?)"

        for i in "${!owners[@]}"; do echo "$((i + 1))) ${owners[i]}"; done
        read -rp "Clone from [1]: " pick || { echo; return 1; }
        pick="${pick:-1}"
        [[ "$pick" =~ ^[1-9][0-9]?$ ]] && ((pick <= ${#owners[@]})) || { echo "Invalid choice."; return 1; }
        owner="${owners[pick - 1]}"
    fi
    [[ -z "$repo" ]] && read -rp "Repo name: $owner/" repo
    [[ -z "$repo" ]] && { echo "No repo name given."; return 1; }
    git clone --depth 1 "https://github.com/${owner}/${repo}.git" && cd "$repo"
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
    for d in . */; do
        [[ -d "$d/.git" ]] || continue
        git -C "$d" fetch -q &>/dev/null   # one repo at a time, so results print as they come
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

# ls with folders as name/ (slash in the same color as the name)
_ls() {
    if [[ -t 1 ]]; then
        command ls -Cp --color=always -w "${COLUMNS:-80}" "$@" | sed 's/\x1b\[0m\//\/\x1b[0m/g'
    else
        command ls -p "$@"
    fi
}

# zp <items...>  → zip files/folders
#   one item:   zp my_folder      → my_folder.zip
#   many items: zp *              → firstname+3dirs+2files.zip
zp() {
    (($#)) || { echo "Usage: zp <file|folder> [...]   (e.g. zp *)"; return 1; }
    local f name out n=1 dirs=0 files=0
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
    command zip -rq "$out" -- "$@" && echo "✓ $out ($(du -h -- "$out" | cut -f1))"
}

# uz <archive> [...]  → extract into a folder named after the archive
#   backup.zip → backup/   (no double folder if the zip already has one top folder)
uz() {
    (($#)) || { echo "Usage: uz <archive.zip> [...]"; return 1; }
    local a base dest tmp only n
    for a in "$@"; do
        [[ -f "$a" ]] || { echo "✗ Not found: $a"; continue; }
        base="${a##*/}"; base="${base%.*}"; base="${base%.tar}"
        dest="$base"; n=1
        while [[ -e "$dest" ]]; do dest="$base-$((n++))"; done
        tmp=".uz.$$.$RANDOM"; mkdir -- "$tmp" || return 1
        if [[ "$a" == *.zip ]]; then command unzip -q "$a" -d "$tmp"; else bsdtar -xf "$a" -C "$tmp"; fi \
            || { rm -rf -- "$tmp"; echo "✗ Failed: $a"; continue; }
        if [[ $(find "$tmp" -mindepth 1 -maxdepth 1 -printf x) == x ]] \
            && only=$(find "$tmp" -mindepth 1 -maxdepth 1) && [[ -d "$only" ]]; then
            mv -- "$only" "$dest" && rmdir -- "$tmp"
        else
            mv -- "$tmp" "$dest"
        fi
        echo "✓ $a → $dest/"
    done
}

killports() {
    local pid

    while read -r pid; do
        [[ -n "$pid" ]] || continue
        if [[ "$(ps -o uid= -p "$pid" 2>/dev/null | tr -d ' ')" == "$UID" ]]; then
            echo "Killing PID $pid"
            kill "$pid"
        fi
    done < <(ss -ltnpH | grep -oP 'pid=\K[0-9]+' | sort -u)

    echo "Done."
}

# sshcopy — push files to / pull files from a remote host over scp.
# Remembers the last host, and the last paths for push and pull separately,
# so next time just press Enter. Type "." (local) or "~" (remote) to reset a folder.
sshcopy() {
    local mode h p d last paths lp ld f="$HOME/.cache/sshcopy_host" IFS=$'\n'
    [[ -r $f ]] && last=$(<"$f")

    echo "  1) push  local → remote"
    echo "  2) pull  remote → local"
    read -rp "choose [1/2]: " mode
    [[ $mode == [12] ]] || { echo "✗ Cancelled"; return 1; }

    read -rp "user@ip${last:+ [$last]}: " h
    h=${h:-$last}
    [[ -n $h ]] || { echo "✗ No host given"; return 1; }
    mkdir -p "${f%/*}" && echo "$h" >"$f"

    # line 1 = last source, line 2 = last destination
    [[ $mode == 1 ]] && paths="${f%/*}/sshcopy_push" || paths="${f%/*}/sshcopy_pull"
    [[ -r $paths ]] && { read -r lp; read -r ld; } <"$paths"

    if [[ $mode == 1 ]]; then
        read -erp "local path (file/folder/*.ext)${lp:+ [$lp]}: " p
        p=${p:-$lp}
        [[ -n $p ]] || { echo "✗ No path given"; return 1; }
        read -rp "remote folder [${ld:-~}]: " d
        d=${d:-$ld}
        p=${p/#\~/$HOME}
        [[ $p == /* ]] || p="$PWD/$p"   # absolute, so it works from any folder
        d=${d//\\//}
        printf '%s\n' "$p" "$d" >"$paths"
        echo "→ Sending $p to $h:${d:-~}"
        scp -r $p "$h:$d" && echo "✓ Done" || echo "✗ Failed"
    else
        read -rp "remote path (file/folder/*.ext)${lp:+ [$lp]}: " p
        p=${p:-$lp}
        [[ -n $p ]] || { echo "✗ No path given"; return 1; }
        [[ $ld == . ]] && ld=
        read -erp "local folder [${ld:-$PWD}]: " d
        d=${d:-$ld}
        p=${p//\\//}
        d=${d/#\~/$HOME}
        d=${d:-.}
        [[ $d == /* || $d == . ]] || d="$PWD/$d"
        printf '%s\n' "$p" "$d" >"$paths"
        echo "→ Pulling $h:$p to $d"
        scp -r "$h:$p" "$d" && echo "✓ Done" || echo "✗ Failed"
    fi
}

icat() {
  local n=${ICAT_COLS:-6} pw ph cw ch w h row col i=0 f img tmp
  (( $# )) || set -- *.{png,jpg,jpeg,gif,webp,svg}
  tmp=$(mktemp -d) || return
  IFS=x read -r pw ph < <(kitten icat --print-window-size)
  cw=$(( pw / $(tput cols) )); ch=$(( ph / $(tput lines) ))
  w=$(( $(tput cols) / n )); h=$(( (w - 1) * cw * 9 / 16 / ch ))

  for f in "$@"; do
    [[ -f $f ]] || continue
    if (( i % n == 0 )); then
      printf '\n%.0s' $(seq 0 $((h + 1))); printf '\e[%dA' $((h + 2))
      IFS='[;' read -rsdR -p $'\e[6n' _ row col
    fi
    img=$f
    if [[ ${f,,} == *.svg ]]; then
      img="$tmp/$i.png"
      rsvg-convert -w $(( (w - 1) * cw )) -a -b white "$f" -o "$img" 2>/dev/null || img=$f
    fi
    kitten icat --place "$((w - 1))x${h}@$((i % n * w))x$((row - 1))" "$img"
    printf '\e[%d;%dH%.*s' $((row + h + 1)) $((i % n * w + 1)) $((w - 1)) "${f##*/}"
    (( ++i % n == 0 )) && printf '\e[%d;1H' $((row + h + 2))
  done
  printf '\e[%d;1H' $((row + h + 2))
  rm -rf "$tmp"
}

# ─── Aliases ──────────────────────────────────────────────────────────

alias grep='grep --color=auto'
alias ls='_ls'
alias l='_ls -lh'
alias la='_ls -A'
alias tg='Telegram &'
alias hs='history'
alias venv='source .venv/bin/activate'
alias memory='df -h'
alias display='nwg-displays'
alias shut='sudo shutdown now'
alias reboot='sudo reboot now'
alias airon='sudo airmon-ng start wlp1s0'
alias airoff='sudo airmon-ng stop wlp1s0mon'
alias autotune='sudo powertop --auto-tune'

# ─── Shortcuts (key bindings) ─────────────────────────────────────────

bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'
