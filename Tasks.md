# Tasks

## Audit 2026-10-24

- [x] **[MED]** config.txt adds both Pi 4 and Pi 5 overlays but only one .dtbo is copied — README.md:11-12 — the block adds `waveshare-35dpi-4b` and `waveshare-35dpi-5b`, while the next section says to copy the .dtbo for your Pi and ignore the other. The line for the model you did not copy points at a missing file, so every boot logs an overlay load failure. No line is given for Pi 3, although the next section lists it. — fixed in f5d3965 (Pi 3 still has no overlay line; the .dtbo name for Pi 3 is not in the README, so that part is left open)
- [x] **[MED]** NetworkManager profile name is wrong in steps 2.5 and 2.6 — README.md:154, 160-161 — the netplan config in step 2.1 makes NetworkManager name the profile `netplan-eth0`, not `eth0`, so `nmcli connection up eth0` and `nmcli connection modify eth0 ...` fail with "unknown connection" and autoconnect is never set. Checked against secondary sources only, not run on the Pi. — fixed in f5d3965
- [x] **[LOW]** Touch udev rule matches only the 0x5d address — README.md:186 — the rule requires the input name `1-005d Goodix Capacitive TouchScreen`, but the README says the GT911 can sit at 0x14 (line 174), which gives `1-0014 Goodix ...`. On a board at 0x14 the rule never matches, so multitouch stays off with no error. — fixed in f5d3965
