# Local Wi-Fi password recovery

Scripts that automate the "my own router rotates its password and I need the
current one back" flow on Arch Linux, end to end:

```
scan → pick → capture a WPA handshake → [yes] convert → [yes] crack
```

There are **two ways to get the handshake**, sharing the same convert + crack
back end:

| Script            | Method        | How the handshake is obtained                              |
|-------------------|---------------|------------------------------------------------------------|
| `air-recover.sh`  | **deauth**    | Listens on the real AP and deauths a connected device so it reconnects. Simplest; one adapter. |
| `hotspot.sh`      | **fake hotspot (evil twin)** | Clones your AP; when a device tries to join the twin it begins the handshake, whose client reply is crackable. |

A third script, `wireshark.sh`, is **passive**: it picks no target and sends no
deauths. It channel-hops and listens, and whenever a full handshake appears it
saves that network into its own files — handy at home with several Wi-Fis.

All three share `lib.sh` (scan, select, detect, convert, crack).

> ## ⚠️ Authorised use only
> These scripts are **for recovering the password of a Wi-Fi network you own or
> are explicitly authorised to test** — e.g. your own router rotates an 8-digit
> PIN daily and you need the current one for your household devices.
>
> Capturing handshakes from, or cracking, networks you do **not** control is
> illegal in most places and is **not** a supported use. Each script makes you
> confirm ownership before it does anything.

---

## Files

- `air-recover.sh` — deauth method (entry point)
- `hotspot.sh` — fake-hotspot / evil-twin method (entry point)
- `wireshark.sh` — passive listen-and-split capture (entry point)
- `lib.sh` — shared stages, sourced by all three (not run directly)
- `README.md` — this file

The handshake capture (`<ESSID>_handshake-01.cap`) and the converted
`<ESSID>_handshake.hc22000` are written **into the scripts' own directory**,
side by side — delete them manually when you're done. On exit (even Ctrl+C) the
scripts stop capture, tear down the twin, leave monitor mode and restart
NetworkManager so your Wi-Fi comes back.

---

## Requirements

Arch packages (all present on this machine):

```bash
sudo pacman -S aircrack-ng hcxtools hashcat iw
```

- `aircrack-ng` — airmon-ng / airodump-ng / aireplay-ng / **airbase-ng** (twin)
- `hcxtools` — `hcxpcapngtool`, the `.cap → .hc22000` converter
- `hashcat` — mode **22000** (WPA-PBKDF2-PMKID+EAPOL) cracking

A wireless adapter that supports **monitor mode** and **packet injection**
(the fake-hotspot method also needs **AP mode**). Check with:

```bash
iw list | grep -A8 'Supported interface modes'
```

---

## Usage

### Deauth method (start here)

```bash
./air-recover.sh            # default adapter (wlp1s0)
./air-recover.sh wlan0      # a different adapter
```

1. Confirm ownership → monitor mode.
2. ~15s scan, prints the **10 strongest** networks, numbered, strongest first:
   ```
     #   BSSID              CH   PWR    ESSID
     1   AA:BB:CC:11:22:33  6    -41    MyHomeWiFi
   ```
3. Type the **number** of your network.
4. It listens and sends a short deauth each round; the instant a handshake is
   detected (via `hcxpcapngtool`), capture stops automatically.
5. **Gate 1 — convert? `y`** → writes the `.hc22000`.
6. **Gate 2 — crack? `y`** → choose an attack strategy (below).

### Fake-hotspot method

```bash
./hotspot.sh                        # one adapter
DEAUTH_IFACE=wlan1 ./hotspot.sh     # two adapters (recommended)
```

Same scan/pick, then it stands up a twin AP (`airbase-ng`) cloning your ESSID,
BSSID and channel. When one of your devices tries to associate, the handshake is
captured. A device has to *try to join the twin*:

- **Two adapters (best):** `DEAUTH_IFACE` continuously deauths the real AP while
  this adapter hosts the twin, so devices roam across on their own.
- **One adapter:** toggle Wi-Fi off/on on a phone, or let it roam when the twin
  is the stronger signal.

Then the same convert + crack gates run.

### Passive listen method (several networks at once)

```bash
./wireshark.sh                        # default adapter (wlp1s0)
./wireshark.sh wlan0                  # a different adapter
LISTEN_SECS=600 ./wireshark.sh        # preset: stop after 10 min (skips the prompt)
CHANNEL=6 ./wireshark.sh              # lock to channel 6 (no hopping, catches 100% of it)
POLL_SECS=2 ./wireshark.sh            # check for handshakes every 2s instead of 3
```

Confirm ownership → it asks how long to listen **in minutes** (blank / `0` /
`inf` = run until Ctrl+C) → monitor mode, then it listens **continuously**
(channel-hopping, or locked to `CHANNEL` if set) — no
target to pick, no deauths. Reconnect your devices (toggle Wi-Fi off/on) so they
hand-shake. The capture never pauses; every `POLL_SECS` (default 3) it checks
the live capture, and the
moment a network has a full handshake it writes a separate pair of files:

```
MyHomeWiFi_handshake.cap        # just that network's frames
MyHomeWiFi_handshake.hc22000    # ready for hashcat
Kitchen-IoT_handshake.cap
Kitchen-IoT_handshake.hc22000
...
```

Each network is saved once. Press **Ctrl+C** to stop (or set `LISTEN_SECS`):
the first Ctrl+C just ends listening, then it lists the captured networks and
offers to crack one (or **all**) using the same attack strategies below —
including pointing at any wordlist path.

---

## Attack strategies (the crack gate)

After converting, you pick how hashcat attacks — not just a fixed default:

1. **Numeric PIN** — all digits, length you choose (default 8):
   `hashcat -m 22000 -a 3 hash ?d?d?d?d?d?d?d?d`
2. **Custom mask** — pin the parts you *half-remember*. If you know it starts
   `2024` and is 8 digits: enter `2024?d?d?d?d`. Tokens: `?d` digit, `?l` lower,
   `?u` upper, `?s` symbol, `?a` any.
3. **Wordlist + rules** — **type the path to any `.txt` wordlist** at the prompt
   (e.g. `~/wordlists/rockyou.txt` — `~` is expanded, and a bad path just
   re-prompts instead of aborting), with an optional hashcat rule file, e.g.
   `-r /usr/share/hashcat/rules/best64.rule`. The prompt's default is the first
   `rockyou.txt` found in the usual locations, or set `WORDLIST_DEFAULT`.

When hashcat finishes it prints the recovered password with `--show`.

### Why a digit mask is fast

An 8-digit numeric password is only 10⁸ = 100,000,000 candidates — seconds to
minutes on a GPU for WPA. That's exactly why it's recoverable, and why a
rotating *numeric* PIN is weaker than a long mixed passphrase. A custom mask
that fixes the digits you remember shrinks the space much further.

---

## Tuning (environment variables)

| Variable           | Meaning                                         | Default |
|--------------------|-------------------------------------------------|---------|
| `IFACE` / `$1`     | base wireless interface                         | `wlp1s0`|
| `DEAUTH_IFACE`     | 2nd adapter for the twin's deauth (hotspot.sh)  | *(unset)* |
| `SCAN_SECS`        | scan duration                                   | `15`    |
| `POLL_SECS`        | how often wireshark.sh checks for handshakes    | `3`     |
| `CHANNEL`          | wireshark.sh: lock to one channel (no hopping)  | *(hop)* |
| `LISTEN_SECS`      | wireshark.sh auto-stop time; set = skip prompt  | *(prompt)* |
| `CAP_ROUNDS`       | handshake capture attempts                      | `12`    |
| `ROUND_SECS`       | listen time per round                           | `8`     |
| `DEAUTH_COUNT`     | deauth packets per round                        | `5` / `10` |
| `AIRBASE_ENC`      | airbase-ng `-Z` (4 = WPA2 CCMP) (hotspot.sh)    | `4`     |
| `PWLEN_DEFAULT`    | default digit count for the numeric mask        | `8`     |
| `WORDLIST_DEFAULT` | default wordlist path for strategy 3            | auto-detected `rockyou.txt` |

Example: `SCAN_SECS=25 CAP_ROUNDS=20 ./air-recover.sh`

---

## Troubleshooting

- **"no handshake captured"** — a device must actually be connected to (deauth
  method) or try to join (hotspot) the target. Connect/toggle a phone, retry.
- **Fake hotspot is flaky on one adapter** — hosting the twin and deauthing on
  the same radio compete. Use a second adapter via `DEAUTH_IFACE`.
- **Wi-Fi doesn't come back** — `sudo systemctl restart NetworkManager`.
- **Adapter won't enter monitor/AP mode** — not all chipsets support it; check
  `iw list | grep -A8 'Supported interface modes'`.

---

## Extras

### Inspect a capture by hand

Live-sniff on a monitor interface, or check a saved capture for the EAPOL
(handshake) frames:

```bash
sudo tshark -i wlp1s0mon -l              # live
tshark -r handshake-01.cap -Y eapol -V   # does the file hold a handshake?
```

Tools for manual work (superset of what the scripts need):

```bash
sudo pacman -S aircrack-ng hcxtools hashcat iw hostapd tcpdump wireshark-cli
```

### Convert + crack by hand

```bash
hcxpcapngtool -o capture.hc22000 capture.cap
hashcat -m 22000 -a 0 capture.hc22000 rockyou.txt -r /usr/share/hashcat/rules/dive.rule
```

### Kitty tip

`Ctrl+Shift+H` opens scrollback in your `$PAGER` (frozen, scrollable,
searchable with `/`, copyable) without stopping a running scan.
