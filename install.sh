#!/bin/bash
# Installs the Soloist player on a Raspberry Pi. Safe to run again.
#   ./install.sh               everything
#   ./install.sh player        only the player
#   ./install.sh ui screen     only the touchscreen page and screen on/off
set -euo pipefail
cd "$(dirname "$0")"

[ "$(id -u)" -ne 0 ] || { echo "Run this without sudo. It asks when it needs to."; exit 1; }
[ $# -gt 0 ] || set -- player ui screen
for part in "$@"; do
    case "$part" in player|ui|screen) ;; *) echo "Unknown part: $part (use player, ui, screen)"; exit 1;; esac
done
wants() { [[ " $parts " == *" $1 "* ]]; }
parts="$*"

if wants screen && ! compgen -G "/sys/class/backlight/*/bl_power" > /dev/null; then
    echo "This screen's backlight can't be controlled, so skipping screen on/off."
    parts="${parts//screen/}"
    [ -n "${parts// /}" ] || exit 1
fi

ME=$(id -un)
LIB="$HOME/.local/lib/soloist"
UNITS="$HOME/.config/systemd/user"
export XDG_RUNTIME_DIR="/run/user/$(id -u)"

packages=() groups=() services=()
if wants player; then
    packages+=(curl pipewire pipewire-pulse pipewire-alsa wireplumber)
    groups+=(audio); services+=(soloist)
fi
if wants ui; then
    packages+=(chromium cage seatd)
    groups+=(video render input); services+=(soloist-kiosk)
fi
if wants screen; then
    packages+=(python3-websockets)
    groups+=(video); services+=(soloist-screen)
fi

missing=()
for p in "${packages[@]}"; do
    dpkg-query -W -f '${Status}' "$p" 2>/dev/null | grep -q '^install ok installed' || missing+=("$p")
done
if [ ${#missing[@]} -gt 0 ]; then
    sudo apt-get update
    sudo apt-get install -y "${missing[@]}"
fi

if wants player && [ ! -s "$HOME/.soloist-key" ]; then
    read -rsp "Paste your Soloist API key (it won't be shown): " key; echo
    [ -n "$key" ] || { echo "No key entered."; exit 1; }
    (umask 077; printf '%s\n' "$key" > "$HOME/.soloist-key")
fi

if wants player && [ ! -s "$HOME/.soloist-name" ]; then
    read -rp "Speaker name to show in Spotify [$(hostname)]: " name
    printf '%s\n' "${name:-$(hostname)}" > "$HOME/.soloist-name"
fi

reboot=no
for g in "${groups[@]}"; do
    id -nG "$ME" | grep -qw "$g" || { sudo usermod -aG "$g" "$ME"; reboot=yes; }
done
sudo loginctl enable-linger "$ME"   # start at boot, without logging in

mkdir -p "$LIB" "$UNITS"
if wants player; then install -m 755 soloist.sh "$LIB/"; fi
if wants ui; then install -m 644 index.html "$LIB/"; sudo systemctl enable --now seatd; fi
if wants screen; then install -m 755 screen.py "$LIB/"; fi
if wants ui || wants screen; then
    sudo install -m 644 99-soloist.rules /etc/udev/rules.d/
    sudo udevadm control --reload
    sudo udevadm trigger --action=add --subsystem-match=backlight --settle
fi

for s in "${services[@]}"; do install -m 644 "$s.service" "$UNITS/"; done
systemctl --user daemon-reload
systemctl --user enable "${services[@]}"
systemctl --user restart "${services[@]}"

echo
echo "Installed: ${services[*]}"
if [ $reboot = yes ]; then echo "Reboot now: sudo reboot"; fi
echo "Check with: systemctl --user is-active ${services[*]}"
