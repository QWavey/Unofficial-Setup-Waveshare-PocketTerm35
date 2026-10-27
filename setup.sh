#!/usr/bin/env bash
# PocketTerm35 setup for Kali Linux ARM64 on Raspberry Pi 4 or 5.
# Does everything in README.md: boot config and display overlay, KDE Plasma, NetworkManager, multitouch.
# Must run as root:  sudo ./setup.sh
#
# Options:
#   --yes            do not ask questions (you accept the removal list and the Wi-Fi prompt defaults)
#   --reboot         reboot at the end without asking
#   --skip-desktop   leave XFCE and the display manager alone
#   --skip-network   leave the network stack alone
#   --wifi           ask for a Wi-Fi network to write into netplan
#   --boot DIR       boot partition path (default: /boot/firmware, then /boot)
#
# Every file that is changed is backed up next to it as <name>.pocketterm-bak.
# Steps that are already done are skipped, so the script can be run again.

set -euo pipefail

DTBO_URL="https://files.waveshare.com/wiki/common/3.5HDMI_E_DTBO.zip"
YES=0; REBOOT=0; SKIP_DESKTOP=0; SKIP_NETWORK=0; ASK_WIFI=0; BOOT_DIR=""

for arg in "$@"; do
  case "$arg" in
    --yes) YES=1 ;;
    --reboot) REBOOT=1 ;;
    --skip-desktop) SKIP_DESKTOP=1 ;;
    --skip-network) SKIP_NETWORK=1 ;;
    --wifi) ASK_WIFI=1 ;;
    --boot) shift_next=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) if [ "${shift_next:-0}" = "1" ]; then BOOT_DIR="$arg"; shift_next=0; else echo "Unknown option: $arg"; exit 2; fi ;;
  esac
done

log()  { printf '\n==> %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '    WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

confirm() { # confirm "question" -> returns 0 for yes
  [ "$YES" = "1" ] && return 0
  read -r -p "$1 [y/N] " answer
  case "$answer" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

backup_once() { # backup_once FILE
  [ -f "$1" ] && [ ! -f "$1.pocketterm-bak" ] && cp -p "$1" "$1.pocketterm-bak" && info "backup: $1.pocketterm-bak"
  return 0
}

# ---------------------------------------------------------------- checks
[ "$(id -u)" -eq 0 ] || die "run as root: sudo ./setup.sh"
command -v apt-get >/dev/null || die "apt-get not found. This script is for Kali / Debian ARM64."

MODEL="$(tr -d '\0' < /proc/device-tree/model 2>/dev/null || true)"
case "$MODEL" in
  *"Raspberry Pi 5"*) PI_GEN=5 ;;
  *"Raspberry Pi 4"*) PI_GEN=4 ;;
  *"Raspberry Pi 3"*) PI_GEN=3 ;;
  *) die "not a Raspberry Pi 3/4/5 (model: '${MODEL:-unknown}'). PocketTerm35 is set up for Pi 4 and Pi 5." ;;
esac
KERNEL="$(uname -r)"
info "model: $MODEL"
info "kernel: $KERNEL (the guide was written for 6.12.34+rpt-rpi-2712)"

if [ -z "$BOOT_DIR" ]; then
  if [ -d /boot/firmware ]; then BOOT_DIR=/boot/firmware; else BOOT_DIR=/boot; fi
fi
CONFIG="$BOOT_DIR/config.txt"
OVERLAYS="$BOOT_DIR/overlays"
[ -f "$CONFIG" ] || die "config.txt not found at $CONFIG (use --boot DIR)"
info "boot partition: $BOOT_DIR"

if [ -n "${SSH_CONNECTION:-}" ] && [ "$SKIP_NETWORK" = "0" ]; then
  warn "you are connected over SSH. The network step can drop this session."
  confirm "Continue with the network step?" || SKIP_NETWORK=1
fi

# ---------------------------------------------------------------- 1. boot config and display overlay
log "1. Boot config and display overlay"
case "$PI_GEN" in
  4) OVERLAY_NAME="waveshare-35dpi-4b" ;;
  5) OVERLAY_NAME="waveshare-35dpi-5b" ;;
  3) OVERLAY_NAME="" ;;
esac

backup_once "$CONFIG"
add_line() { grep -qxF "$1" "$CONFIG" || { printf '%s\n' "$1" >> "$CONFIG"; info "added: $1"; }; }
add_line "dtparam=i2c_arm=on"
add_line "dtoverlay=dwc2,dr_mode=host"
if [ -n "$OVERLAY_NAME" ]; then
  add_line "dtoverlay=$OVERLAY_NAME"
  # The guide adds both 4b and 5b lines. Keep only the one for this board, so the boot
  # log does not report an overlay that is not on the card.
  for other in waveshare-35dpi-4b waveshare-35dpi-5b; do
    [ "$other" = "$OVERLAY_NAME" ] && continue
    if grep -qxF "dtoverlay=$other" "$CONFIG"; then
      sed -i "/^dtoverlay=$other\$/d" "$CONFIG"; info "removed: dtoverlay=$other"
    fi
  done
else
  warn "Pi 3 has no overlay line in the guide. Skipping the display overlay."
fi

if [ -n "$OVERLAY_NAME" ]; then
  if [ -f "$OVERLAYS/$OVERLAY_NAME.dtbo" ]; then
    info "overlay file already present: $OVERLAYS/$OVERLAY_NAME.dtbo"
  else
    TMP="$(mktemp -d)"
    info "downloading the .dtbo pack from Waveshare"
    curl -fsSL -o "$TMP/dtbo.zip" "$DTBO_URL" || die "download failed: $DTBO_URL"
    unzip -q "$TMP/dtbo.zip" -d "$TMP/x"
    PICK="$(find "$TMP/x" -type f -iname '*.dtbo' | grep -i "${PI_GEN}b" | head -1 || true)"
    [ -n "$PICK" ] || die "no .dtbo for the Pi $PI_GEN in the Waveshare pack"
    mkdir -p "$OVERLAYS"
    install -m 644 "$PICK" "$OVERLAYS/$OVERLAY_NAME.dtbo"
    info "installed: $OVERLAYS/$OVERLAY_NAME.dtbo (from $(basename "$PICK"))"
    rm -rf "$TMP"
  fi
fi

# ---------------------------------------------------------------- 2. KDE Plasma desktop
if [ "$SKIP_DESKTOP" = "0" ]; then
  log "2. KDE Plasma desktop (XFCE removed)"
  apt-get update -qq
  apt-get install -y -qq kali-desktop-kde
  if [ -x /usr/bin/startplasma-x11 ]; then
    update-alternatives --set x-session-manager /usr/bin/startplasma-x11
    info "x-session-manager set to startplasma-x11"
  else
    warn "startplasma-x11 not found; set the session manager by hand after the install."
  fi

  XFCE_PKGS="$(dpkg-query -W -f='${Package}\n' 'kali-desktop-xfce' 'xfce4' 'xfce4-*' 2>/dev/null | sort -u | tr '\n' ' ' || true)"
  if [ -n "$XFCE_PKGS" ]; then
    echo "    These XFCE packages will be removed:"
    # shellcheck disable=SC2086
    apt-get -s purge --allow-remove-essential $XFCE_PKGS 2>/dev/null | grep '^Remv' | sed 's/^/      /' || true
    if confirm "Remove XFCE now? Read the list above first."; then
      # shellcheck disable=SC2086
      apt-get purge -y -qq --allow-remove-essential $XFCE_PKGS
      apt-get autoremove -y -qq --purge
      info "XFCE removed"
    else
      warn "XFCE kept. The Plasma login may still default to XFCE."
    fi
  else
    info "no XFCE packages installed"
  fi

  systemctl enable sddm >/dev/null 2>&1 && info "display manager: sddm enabled"
  systemctl disable lightdm >/dev/null 2>&1 || true
else
  log "2. Desktop skipped (--skip-desktop)"
fi

# ---------------------------------------------------------------- 3. network: NetworkManager owns the devices
if [ "$SKIP_NETWORK" = "0" ]; then
  log "3. Network: hand control to NetworkManager"

  NETPLAN_FILE=/etc/netplan/50-cloud-init.yaml
  WIFI_BLOCK=""
  if [ "$ASK_WIFI" = "1" ]; then
    read -r -p "    Wi-Fi SSID (empty to skip): " WIFI_SSID
    if [ -n "$WIFI_SSID" ]; then
      read -r -s -p "    Wi-Fi password: " WIFI_PASS; echo
      read -r -p "    Regulatory domain, two letters (e.g. DE): " REG
      WIFI_BLOCK="  wifis:
    wlan0:
      optional: true
      dhcp4: true
      regulatory-domain: \"${REG:-DE}\"
      access-points:
        \"$WIFI_SSID\":
          auth:
            key-management: \"psk\"
            password: \"$WIFI_PASS\""
    fi
  fi

  backup_once "$NETPLAN_FILE"
  mkdir -p /etc/netplan
  cat > "$NETPLAN_FILE" <<EOF
network:
  version: 2
  renderer: NetworkManager
  ethernets:
    eth0:
      optional: true
      dhcp4: true
      dhcp6: true
${WIFI_BLOCK}
EOF
  chmod 600 "$NETPLAN_FILE"
  info "netplan renderer set to NetworkManager ($NETPLAN_FILE)"

  NM_CONF=/etc/NetworkManager/NetworkManager.conf
  if [ -f "$NM_CONF" ]; then
    backup_once "$NM_CONF"
    sed -i 's/^plugins=.*/plugins=keyfile/' "$NM_CONF"
    if ! grep -q '^\[ifupdown\]' "$NM_CONF"; then printf '\n[ifupdown]\nmanaged=true\n' >> "$NM_CONF"; fi
    sed -i '/^\[ifupdown\]/,/^\[/{s/^managed=.*/managed=true/}' "$NM_CONF"
    info "NetworkManager.conf: plugins=keyfile, managed=true"
  else
    warn "$NM_CONF not found; NetworkManager may not be installed"
  fi

  systemctl disable --now systemd-networkd systemd-networkd.socket systemd-networkd-varlink.socket \
    systemd-networkd-resolve-hook.socket systemd-networkd-varlink-metrics.socket >/dev/null 2>&1 || true
  systemctl mask systemd-networkd systemd-networkd.socket systemd-networkd-varlink.socket \
    systemd-networkd-resolve-hook.socket systemd-networkd-varlink-metrics.socket >/dev/null 2>&1 || true
  info "systemd-networkd disabled and masked"

  if confirm "Apply netplan now? This restarts the network and can drop SSH."; then
    netplan generate
    netplan apply || warn "netplan apply reported an error; check after the reboot"
    sleep 3
    if nmcli -t -f NAME connection show | grep -qx 'netplan-eth0'; then
      nmcli connection modify netplan-eth0 connection.autoconnect yes
      nmcli connection modify netplan-eth0 connection.autoconnect-priority 10
      info "netplan-eth0 autoconnects on cable plug-in"
    fi
    nmcli -t -f DEVICE,STATE device status | sed 's/^/    device: /'
  else
    warn "netplan not applied. Run 'sudo netplan generate && sudo netplan apply' from a console."
  fi
else
  log "3. Network skipped (--skip-network)"
fi

# ---------------------------------------------------------------- 4. multitouch (Goodix GT911)
log "4. Multitouch rule"
UDEV=/etc/udev/rules.d/99-touchscreen.rules
backup_once "$UDEV"
cat > "$UDEV" <<'EOF'
SUBSYSTEM=="input", ATTRS{name}=="*Goodix Capacitive TouchScreen", ENV{ID_INPUT_TOUCHSCREEN}="1", ENV{ID_INPUT_MOUSE}="0"
EOF
udevadm control --reload-rules && udevadm trigger
info "installed: $UDEV (matches the GT911 at 0x5d and 0x14)"

# ---------------------------------------------------------------- done
log "Done"
info "Check after the reboot:"
info "  uname -r                 (expect 6.12.34+rpt-rpi-2712)"
info "  nmcli device status      (eth0 and wlan0 should be 'connected')"
info "  systemctl status sddm    (Plasma login screen)"
if [ "$REBOOT" = "1" ] || confirm "Reboot now?"; then
  reboot
fi
