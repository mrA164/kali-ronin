# kali-ronin

Lightweight desktop shell for Kali Linux with the niri compositor and a
Quickshell-based panel. Dark, minimal, palette generated from the wallpaper.

Status: alpha (v0.1.0-alpha.1). For testing on real hardware only.
Not suitable for daily use yet. Expect rough edges and breaking changes.

## Install (alpha)

Works on a plain Kali install without KDE or GNOME. The installer adds the
services the panel reads from: PipeWire (sound), NetworkManager (Wi-Fi),
BlueZ (Bluetooth), UPower (battery), and a polkit agent and portals. The
login screen is SDDM, as on a stock Kali install. The installer reports which
services are not running and does not fail.


```
git clone https://github.com/mrA164/kali-ronin.git
cd kali-ronin
./install.sh --check   # show what is missing, change nothing
./install.sh           # install dependencies, build niri and matugen, configure
```

Log out and choose **Niri** on the login screen.
Set a wallpaper to generate the palette:

```
~/.local/bin/ronin-wallpaper /path/to/image.png
```

Installer backups go to `~/.config-backup-ronin-*`.

## Planned features

- Top bar: niri workspace dots, active window title, status icons, clock
- Tiling and floating layout modes per workspace
- Wallpaper-based color palette (matugen) applied to the shell, niri, GTK/Qt,
  kitty and the lock screen
- Terminal setup: kitty, zsh, Starship
- Lite mode for low-end hardware

## License

MIT. See `LICENSE`.
