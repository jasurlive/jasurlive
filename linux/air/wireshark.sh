#!/usr/bin/env bash
#
# wireshark.sh — passive "listen for handshakes around me" capture.
#
# FOR RECOVERING THE PASSWORDS OF NETWORKS YOU OWN / ARE AUTHORISED TO TEST.
# See README.md. Unlike air-recover.sh / hotspot.sh this does NOT pick one
# target or send deauths — it channel-hops, listens, and the moment a full WPA
# handshake appears for a network it splits that network's frames into its own
# file:  <ESSID>_handshake.hc22000 (ready for hashcat; the raw .cap is removed
# once the conversion succeeds).
#
# Handy at home with several Wi-Fis: leave it running, reconnect your devices,
# and each network lands in its own .hc22000 file. Ctrl+C to stop.
#
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$HERE/lib.sh"

IFACE="${1:-$IFACE}"
POLL_SECS="${POLL_SECS:-3}"              # how often to check the capture for handshakes
CHANNEL="${CHANNEL:-}"                    # lock to one channel (no hopping) if set, e.g. CHANNEL=6
LISTEN_SECS_SET="${LISTEN_SECS+1}"       # was LISTEN_SECS preset in the environment?
LISTEN_SECS="${LISTEN_SECS:-0}"          # stop after this many seconds (0 = until Ctrl+C)

LIVE_DIR=""
STOP=0
declare -A SAVED=()                      # safe-name -> ESSID, once captured
declare -a ORDER=()                      # safe-names in capture order

# return non-zero once the optional LISTEN_SECS deadline has passed.
_listen_tick() {
    [[ "$LISTEN_SECS" -gt 0 ]] || return 0
    (( $(date +%s) - START < LISTEN_SECS )) || { log "Reached LISTEN_SECS=$LISTEN_SECS."; return 1; }
}

# surf SECS — the "shark is surfing..." line, redrawn in place once a second for
# SECS seconds (never a wall of text). The main loop calls it with SECS=1 so the
# dots animate continuously. A single Ctrl+C (STOP=1) breaks out within a
# second. Stays quiet when output isn't a terminal.
_SURF_I=0
_SURF_DOTS=('   ' '.  ' '.. ' '...')
surf() {
    local secs="$1" i dots
    if [ ! -t 1 ]; then sleep "$secs" || true; return 0; fi
    for ((i = 0; i < secs; i++)); do
        [ "${STOP:-0}" = 1 ] && break
        dots="${_SURF_DOTS[_SURF_I % ${#_SURF_DOTS[@]}]}"
        printf '\r\033[K\033[1;36m  🦈 shark is surfing%s\033[0m' "$dots"
        _SURF_I=$((_SURF_I + 1))
        sleep 1 || true
    done
    printf '\r\033[K'
}

wcleanup() { cleanup; [[ -n "$LIVE_DIR" ]] && rm -rf "$LIVE_DIR" 2>/dev/null || true; }
trap wcleanup EXIT
# first Ctrl+C just stops listening, so the crack menu still runs afterwards.
trap 'STOP=1' INT
trap 'exit 143' TERM

need sudo airmon-ng airodump-ng tshark hcxpcapngtool
[[ -e "/sys/class/net/$IFACE" ]] || die "interface not found: $IFACE"

confirm_authorised

# Ask how long to listen, in minutes. Blank / 0 / inf / infinite = until Ctrl+C.
# Honour a preset LISTEN_SECS from the environment by skipping the prompt.
if [[ -z "${LISTEN_SECS_SET:-}" && "$LISTEN_SECS" -eq 0 ]]; then
    read -rp $'\n  Listen time in minutes (blank / 0 / "inf" = until Ctrl+C): ' mins
    mins="${mins,,}"; mins="${mins// /}"
    if [[ -z "$mins" || "$mins" == "0" || "$mins" == "inf" || "$mins" == "infinite" ]]; then
        LISTEN_SECS=0
        log "Listening until you press Ctrl+C."
    elif [[ "$mins" =~ ^[0-9]+$ ]]; then
        LISTEN_SECS=$(( mins * 60 ))
        log "Listening for $mins minute(s) (${LISTEN_SECS}s), or until Ctrl+C."
    else
        die "not a number of minutes: $mins"
    fi
fi

log "Enabling monitor mode on $IFACE..."
sudo airmon-ng check kill >/dev/null 2>&1 || true
MON_IFACE="$(start_monitor "$IFACE")"
log "Monitor interface: $MON_IFACE"

# Capture everything in range (no --bssid filter). airodump runs CONTINUOUSLY
# in the background for the whole session — it never pauses between our checks.
# With CHANNEL set it stays on that one channel (catches 100% of its traffic);
# otherwise it channel-hops across all channels.
LIVE_DIR="$(mktemp -d)"
hop_args=()
if [[ -n "$CHANNEL" ]]; then
    [[ "$CHANNEL" =~ ^[0-9]+$ ]] || die "CHANNEL must be a number, e.g. CHANNEL=6"
    hop_args=(--channel "$CHANNEL")
fi
sudo airodump-ng --write "$LIVE_DIR/live" --output-format pcap,csv \
    "${hop_args[@]}" "$MON_IFACE" >/dev/null 2>&1 &
PIDS+=("$!")
countdown 3 "Warming up capture"

if [[ -n "$CHANNEL" ]]; then
    log "Shark in the water on channel $CHANNEL. Reconnect your devices; Ctrl+C to stop. Saving to: $OUT"
else
    log "Shark in the water (all channels). Reconnect your devices; Ctrl+C to stop. Saving to: $OUT"
fi

# scan_once — pull any NEW handshakes out of the live capture. Stays silent:
# it only ever prints via log() when it actually catches one. "Nothing yet" is
# not worth a line — the surfing animation already shows we're alive.
scan_once() {
    local csv cap bssid essid safe part dst_cap dst_hc
    csv="$(ls -t "$LIVE_DIR"/live-*.csv 2>/dev/null | head -1 || true)"
    cap="$(ls -t "$LIVE_DIR"/live-*.cap 2>/dev/null | head -1 || true)"
    [[ -s "$csv" && -s "$cap" ]] || return 0

    # Read BSSID \t ESSID for every named AP airodump has seen so far.
    while IFS=$'\t' read -r bssid essid; do
        [[ -n "$bssid" && -n "$essid" && "$essid" != "<hidden>" ]] || continue
        safe="$(tr -cd '[:alnum:]_.-' <<< "$essid")"; safe="${safe:-net}"
        [[ -n "${SAVED[$safe]:-}" ]] && continue          # already captured this one

        # Pull just this network's frames out of the live capture.
        part="$(mktemp --suffix=.cap)"
        tshark -r "$cap" -Y "wlan.addr==$bssid" -w "$part" >/dev/null 2>&1 || true

        if have_handshake "$part"; then
            dst_cap="$OUT/${safe}_handshake.cap"
            dst_hc="$OUT/${safe}_handshake.hc22000"
            cp -f "$part" "$dst_cap"
            hcxpcapngtool -o "$dst_hc" "$dst_cap" >/dev/null 2>&1 || true
            [[ -s "$dst_hc" ]] && rm -f "$dst_cap"   # converted ok -> drop the raw .cap
            SAVED[$safe]="$essid"; ORDER+=("$safe")
            log "🦈 caught a handshake: '$essid' -> ${safe}_handshake.hc22000"
        fi
        rm -f "$part"
    done < <(awk -F',' '
        /Station MAC/ { exit }
        NF >= 14 && $1 ~ /^ *([0-9A-Fa-f]{2}:){5}/ {
            for (i=1;i<=14;i++) gsub(/^ +| +$/,"",$i)
            printf "%s\t%s\n", $1, ($14==""?"<hidden>":$14)
        }' "$csv")
}

# The shark surfs non-stop (one frame a second, never a pause) while we quietly
# check the capture every POLL_SECS. Only a real catch — or Ctrl+C / the
# LISTEN_SECS deadline — ever breaks the animation with a line of its own.
START="$(date +%s)"
_next_scan=0
while :; do
    (( STOP )) && { printf '\r\033[K'; log "Ctrl+C — shark is leaving the water."; break; }
    _listen_tick || break

    now="$(date +%s)"
    if (( now >= _next_scan )); then
        scan_once
        _next_scan=$(( now + POLL_SECS ))
    fi

    surf 1
done

# stop the capture and restore normal Ctrl+C for the interactive part below.
for p in "${PIDS[@]:-}"; do [[ -n "$p" ]] && sudo kill "$p" 2>/dev/null || true; done
PIDS=()
trap 'exit 130' INT

log "Stopped. Captured ${#SAVED[@]} network(s). Files in: $OUT"
(( ${#SAVED[@]} )) || { log "No handshakes captured — reconnect a device and retry."; exit 0; }

printf '\n  Captured networks:\n'
i=1
for s in "${ORDER[@]}"; do printf '    %d) %s\n' "$i" "${SAVED[$s]}"; ((i++)); done

ask "Try to recover a password now with hashcat?" || { log "Done. Files in: $OUT"; exit 0; }

read -rp $'\n  Network number (or \'a\' for all): ' pick
if [[ "$pick" == "a" || "$pick" == "A" ]]; then
    sel=("${ORDER[@]}")
elif [[ "$pick" =~ ^[0-9]+$ && "$pick" -ge 1 && "$pick" -le "${#ORDER[@]}" ]]; then
    sel=("${ORDER[$((pick-1))]}")
else
    die "invalid selection"
fi

# reuse lib.sh's crack_gate, which offers numeric / mask / wordlist-path attacks.
for s in "${sel[@]}"; do
    ESSID="${SAVED[$s]}"
    HC22000="$OUT/${s}_handshake.hc22000"
    [[ -s "$HC22000" ]] || { log "Skipping '$ESSID' — no .hc22000 on disk."; continue; }
    log "=== $ESSID ==="
    crack_gate
done

log "Done. Files in: $OUT"
