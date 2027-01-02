#!/usr/bin/env bash
#
# hashcat.sh — crack a handshake you already have on disk.
#
# FOR RECOVERING THE PASSWORD OF A NETWORK YOU OWN / ARE AUTHORISED TO TEST.
# See README.md.
#
# No radio, no capture. Point it at an existing .hc22000 (or a .cap/.pcap/.pcapng,
# which it converts first) and it runs the SAME hashcat attack menu as
# wireshark.sh and air-recover.sh — numeric PIN / custom mask / wordlist+rules —
# via lib.sh's crack_gate, so recovering offline works exactly like the capture
# scripts do once they have a handshake.
#
#   ./hashcat.sh                                  # pick from *.hc22000 in this folder
#                                                 #   (multiple? choose one, or "a" = ALL at once)
#   ./hashcat.sh MERCUSYS_A0BD_handshake.hc22000  # crack a specific hash
#   ./hashcat.sh somecapture.cap                  # convert a capture, then crack
#
# Cracking ALL together loads every handshake into one hashcat session: the
# wordlist/mask is generated once and each guess is tested against all of them,
# so one run recovers whatever it can. WPA is salted per network (ESSID+MACs),
# so the PBKDF2 work still scales with the number of handshakes — it's one tidy
# session, not a free multi-crack.
#
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$HERE/lib.sh"

need sudo hashcat

confirm_authorised

# ---- pick the input file ----------------------------------------------------
# COMBINED, when set, is a throwaway hash file holding every *.hc22000 at once;
# cleaned up on exit so it never lingers to be re-globbed next run.
sel="" ; COMBINED=""
cleanup_combined() { [[ -n "$COMBINED" ]] && rm -f "$COMBINED" 2>/dev/null || true; }
trap cleanup_combined EXIT

if [[ -n "${1:-}" ]]; then
    sel="$(_expand_path "$1")"
    [[ -r "$sel" ]] || die "not readable: $sel"
else
    mapfile -t hits < <(ls -1t "$OUT"/*.hc22000 2>/dev/null || true)
    if [[ "${#hits[@]}" -eq 0 ]]; then
        die "no .hc22000 files in $OUT — pass one as an argument, or capture one with wireshark.sh first."
    elif [[ "${#hits[@]}" -eq 1 ]]; then
        sel="${hits[0]}"
        log "Using the only hash here: $(basename "$sel")"
    else
        printf '\n  Hash files in %s:\n' "$OUT"
        i=1; for h in "${hits[@]}"; do printf '    %d) %s\n' "$i" "$(basename "$h")"; ((i++)); done
        printf '    a) ALL of them together (one hashcat run)\n'
        read -rp $'\n  Hash number, or "a" for all: ' n
        if [[ "$n" =~ ^[Aa]$ ]]; then
            COMBINED="$(mktemp --suffix=.hc22000)"
            cat "${hits[@]}" > "$COMBINED"
            [[ -s "$COMBINED" ]] || die "combined hash file is empty"
            HC22000="$COMBINED"
            ESSID="ALL (${#hits[@]} networks)"
            log "=== Cracking ${#hits[@]} handshakes together ==="
            for h in "${hits[@]}"; do printf '      - %s\n' "$(basename "$h")"; done
            crack_gate
            log "Done."
            exit 0
        fi
        [[ "$n" =~ ^[0-9]+$ && "$n" -ge 1 && "$n" -le "${#hits[@]}" ]] || die "invalid selection"
        sel="${hits[$((n-1))]}"
    fi
fi

# ---- make sure we have a .hc22000 (convert captures on the fly) --------------
case "${sel,,}" in
    *.hc22000)
        HC22000="$sel" ;;
    *.cap|*.pcap|*.pcapng)
        need hcxpcapngtool
        HC22000="${sel%.*}.hc22000"
        log "Converting $(basename "$sel") -> $(basename "$HC22000")..."
        hcxpcapngtool -o "$HC22000" "$sel" >/dev/null 2>&1 || true
        [[ -s "$HC22000" ]] || die "conversion produced no usable hash (handshake may be incomplete)"
        rm -f "$sel" && log "Removed raw capture $(basename "$sel"); keeping $(basename "$HC22000")" ;;
    *)
        die "unsupported file: $sel (want .hc22000, .cap, .pcap or .pcapng)" ;;
esac

[[ -s "$HC22000" ]] || die "empty / missing hash file: $HC22000"

ESSID="$(basename "${HC22000%.hc22000}")"
log "=== $ESSID ==="
log "Hash: $HC22000"

# reuse lib.sh's crack_gate — the exact numeric / mask / wordlist flow the
# capture scripts use once they've produced a .hc22000.
crack_gate

log "Done."
