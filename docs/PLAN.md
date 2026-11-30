# kali-ronin: plan

## Goal

Calm, fast, dark desktop shell for Kali Linux on niri. Works on low-end
laptops (target: Dell Latitude 7280). One visual style across the whole
system, including the terminal.

## Decisions

- Name: kali-ronin. License: MIT.
- Shell: Quickshell (QML), built from scratch, no code copied from GPL projects.
- Compositor: niri, installed from source via cargo (not in Kali apt).
- Palette: generated from the wallpaper with matugen (external program, GPL-2.0).
- Contrast: text at least 4.5:1 (WCAG AA). Auto-correct lightness if not.
- Fonts: system UI font, JetBrainsMono Nerd Font for terminal and monospace.
- Terminal: kitty, zsh, Starship. Colors from the same palette.
- Bar: top, thin, opaque. Left: niri workspace dots. Center: active window
  title. Right: status icons (tunnel, target, panic, network, battery,
  volume) and clock.
- Status icons: same shape always, color from the palette.
- Layout modes: `tiling` and `floating`, toggled per workspace. Fullscreen
  and maximized windows are skipped. Mode kept in daemon memory.
- Modes: lite (default, no blur/transparency/animations) and full.

## Stages

1. Palette and tokens: `theme.toml`, matugen wrapper, contrast check, tests.
2. Bar in lite mode: workspace dots, title, status icons, clock.
3. Apply the palette: niri, GTK, Qt, kitty, lock screen.
4. Terminal: zsh, Starship, plugins.
5. Layout modes (tiling/floating) and full mode.
6. Installer, README, release.

## Open items

- Confirm package names for niri build deps on Kali.
- Dell Latitude 7280 hardware info (CPU, GPU, Wi-Fi) not yet received.
- Timeweb API key: user accepted the risk; not changed.
- Caveman skill: enabled in opencode, default style still to decide.
