# Tasks

## Audit 2026-10-24

- [x] **[MED]** config.txt adds both Pi 4 and Pi 5 overlays but only one .dtbo is copied — README.md:11-12 — the block adds `waveshare-35dpi-4b` and `waveshare-35dpi-5b`, while the next section says to copy the .dtbo for your Pi and ignore the other. The line for the model you did not copy points at a missing file, so every boot logs an overlay load failure. No line is given for Pi 3, although the next section lists it. — fixed in f5d3965 (Pi 3 still has no overlay line; the .dtbo name for Pi 3 is not in the README, so that part is left open)
- [x] **[MED]** NetworkManager profile name is wrong in steps 2.5 and 2.6 — README.md:154, 160-161 — the netplan config in step 2.1 makes NetworkManager name the profile `netplan-eth0`, not `eth0`, so `nmcli connection up eth0` and `nmcli connection modify eth0 ...` fail with "unknown connection" and autoconnect is never set. Checked against secondary sources only, not run on the Pi. — fixed in f5d3965
- [x] **[LOW]** Touch udev rule matches only the 0x5d address — README.md:186 — the rule requires the input name `1-005d Goodix Capacitive TouchScreen`, but the README says the GT911 can sit at 0x14 (line 174), which gives `1-0014 Goodix ...`. On a board at 0x14 the rule never matches, so multitouch stays off with no error. — fixed in f5d3965

## GitHub issues (synced 2026-10-24)

Open issues checked: #1 only. Its line numbers predate the current README, so the references below use current lines.

- [ ] #1 Overlay setup enables both Pi models with no per-model choice — README.md:10-16, 23 — FIX — open: the keep-one note at line 16 came in f5d3965. Pi 3 has no overlay line and the overlay names in the zip are not in the repo, so that part stays open. Load check and dwc2 rationale not added (additions, not defects).
- [ ] #1 Setup relies on configs and an OS image the repo never defines — README.md:7, 37 — FIX — planned: name the OS image and add the uname -r check. Snippets-as-files part is SKIP (refactor).
- [ ] #1 Purge step removes essential packages with no preview — README.md:63-64 — FIX — planned: quote the xfce4 glob and drop -y so the removal list is read first.
- [x] #1 Multitouch udev rule matches one I2C address — README.md:181, 190 — FIX — fixed in f5d3965 (wildcard match, earlier pass). KDE test not done: no device here.
- [ ] #1 netplan apply can drop the network mid-setup with no warning — README.md:102-107 — FIX — planned: add a warning before the apply.
- [ ] #1 Netplan example hard-codes DE and an inline Wi-Fi password — README.md:94, 99 — FIX — planned: note that regulatory-domain must match the user's country. Root-only note on the Wi-Fi secret: SKIP, security hardening not wanted for pentesting gadgets (Kali handheld, treated as one).
- [ ] #1 NetworkManager.conf step shows the end state, not the starting state — README.md:111-121 — SKIP — clarity only. The step is actionable as written (paste the target file). Showing the stock file needs the device to verify.
- [ ] #1 Hardware claim cites guides the README does not link — README.md:179 — SKIP — not a step in the flow. The Assembly Guide and FAQ are not linked in the repo and cannot be checked offline.
- [ ] #1 Two guides merged under inconsistent headings and fragments — README.md:1, 19, 21, 33, 35 — SKIP — formatting only. No step is wrong or unreachable.
