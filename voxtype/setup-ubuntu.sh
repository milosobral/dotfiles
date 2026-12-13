#!/usr/bin/env bash
# One-time Ubuntu system setup for Voxtype hold-to-talk dictation on GNOME Wayland.
# Safe to re-run. Requires sudo (install.sh itself stays sudo-free).
#
# What this does:
#   1. Installs wl-clipboard (Wayland clipboard for paste mode).
#   2. Grants user access to /dev/uinput via udev (for ydotoold, zero GNOME popups).
#   3. Adds your user to the `input` group so Voxtype can read hold-to-talk
#      key release events directly via evdev.

set -euo pipefail

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }

say "Installing Ubuntu packages (wl-clipboard)"
sudo apt-get update -qq
sudo apt-get install -y wl-clipboard

say "Granting user access to /dev/uinput (for ydotoold paste injection)"
RULE='KERNEL=="uinput", SUBSYSTEM=="misc", GROUP="input", MODE="0660", TAG+="uaccess", OPTIONS+="static_node=uinput"'
printf '%s\n' "$RULE" | sudo tee /etc/udev/rules.d/80-uinput.rules >/dev/null
printf 'uinput\n' | sudo tee /etc/modules-load.d/uinput.conf >/dev/null
sudo modprobe uinput
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=misc --sysname-match=uinput
note "ok       /etc/udev/rules.d/80-uinput.rules applied"

say "Granting evdev access for hold-to-talk (input group)"
if id -nG "$USER" | grep -qw input; then
    note "ok       $USER is already in the input group"
else
    sudo usermod -aG input "$USER"
    note "added    $USER to input group (reboot needed if loginctl Linger=yes)"
fi

if command -v systemctl >/dev/null 2>&1 && [ -e "$HOME/.config/systemd/user/ydotoold.service" ]; then
    say "Starting ydotoold user service"
    systemctl --user daemon-reload
    systemctl --user enable --now ydotoold
    note "ok       ydotoold.service active"
fi

say "Done."
note "Verify with: voxtype doctor"
note "If the input-group check still warns, reboot once (loginctl Linger=yes keeps"
note "systemd --user alive across logouts)."
