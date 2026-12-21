# Printing on Linux: Canon GX7000 (Arch)

Printer address: `192.168.2.103`. Queue name: `Canon_GX7000`. No Canon driver needed.

## Add the printer

```bash
# Install and start the print system
sudo pacman -S --needed cups cups-filters ghostscript
sudo systemctl enable --now cups.socket

# Add the printer and make it the default
sudo lpadmin -p Canon_GX7000 -E -v ipp://192.168.2.103/ipp/print -m everywhere
sudo lpadmin -d Canon_GX7000
```

Reserve the printer's IP address in the router. If the address changes, printing stops
until you run the first `lpadmin` command again with the new one, then set the cassette again.

## Set the default cassette

| Name    | Paper source              |
|---------|---------------------------|
| `Tray1` | Cassette 1 (upper)        |
| `Tray2` | Cassette 2 (lower)        |
| `Rear`  | Back tray                 |
| `Auto`  | Let the printer choose    |

Use the back tray by default:

```bash
sudo lpadmin -p Canon_GX7000 -o InputSlot=Rear
```

Check it (you should see `*Rear`):

```bash
lpoptions -p Canon_GX7000 -l | grep InputSlot
```

- For another tray, replace `Rear` with a name from the table.
- If the printer asks about the paper, choose A4 and plain paper.
- Restart open apps. If one still uses the wrong tray, pick `Rear` in its print window.
- If a job is stuck, run `cancel -a Canon_GX7000` and print again.

## Everyday commands

```bash
lp file.pdf                                 # print
lp -o InputSlot=Tray1 file.pdf              # use another cassette once
lp -o sides=two-sided-long-edge file.pdf    # double-sided
lpstat -t                                   # printer status and queue
cancel -a Canon_GX7000                      # cancel your waiting jobs
```

## Print only some pages

```bash
lp -P 3 file.pdf          # page 3
lp -P 2-5 file.pdf        # pages 2 to 5
lp -P 1,4,7-9 file.pdf    # pages 1, 4 and 7 to 9
```

In an app: press Ctrl+P and type the pages in the "Pages" or "Range" box.

## Choose the quality

Use `Draft` (fast, less ink), `Normal` or `High` (best, slower):

```bash
lp -o cupsPrintQuality=High file.pdf             # one time
lp -P 2-5 -o cupsPrintQuality=Draft file.pdf     # with selected pages
sudo lpadmin -p Canon_GX7000 -o cupsPrintQuality=High    # make it the default
```

For black and white, add `-o ColorModel=Gray`.
