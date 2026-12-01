#!/usr/bin/env bash
# Install the palette automation for the current user (development setup).
# Links the scripts into ~/.local/bin and enables the path unit.
set -euo pipefail

repo=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
bin="$HOME/.local/bin"
units="$HOME/.config/systemd/user"

mkdir -p "$bin" "$units"
ln -sf "$repo/scripts/ronin-wallpaper" "$bin/ronin-wallpaper"
ln -sf "$repo/scripts/ronin-palette-update" "$bin/ronin-palette-update"
install -m 0644 "$repo/systemd/ronin-palette.path" "$units/"
install -m 0644 "$repo/systemd/ronin-palette.service" "$units/"
systemctl --user daemon-reload
systemctl --user enable --now ronin-palette.path
echo "installed. status:"
systemctl --user is-active ronin-palette.path
