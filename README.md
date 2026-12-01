# Omarchy macOS Liquid Glass Setup

Fast, lightweight macOS-inspired desktop setup for **Omarchy (Arch + Hyprland + Quickshell)** — tuned for smooth performance on integrated graphics (tested on Intel i5-8265U / UHD 620, 8 GB RAM).

---

## What's Included

### Top Navbar (`omarchy-bar`)
- Keeps the **Omarchy menu icon** on the top-left
- Live active window/task title (`omarchy.active-window`)
- Sleek macOS-style **capsule & dot workspace indicators** (`pr4xh4r.workspaces`)
- macOS-style **horizontal battery icons** (`pr4xh4r.power`), Display sun glyph & brightness (`pr4xh4r.monitor`), Audio + EQ panel (`pr4xh4r.audio`), first-party Wi-Fi (`omarchy.network`), Bluetooth (`omarchy.bluetooth`), World Clock (`omarchy.elsewhen`), and far-right Clock (`omarchy.clock`)
- Frosted translucent **Liquid Glass** bar & dropdown sheets across any theme via `config/omarchy/shell.toml` and `themes/mac/shell.toml`

### Native Quickshell Bottom Dock (`pr4xh4r.dock`)
Runs directly inside `omarchy-shell` (replacing separate `nwg-dock-hyprland` to save ~63 MB RAM):
- **Cosine fish-eye hover magnification** (`44px → 66px`)
- **Launch bounce** animation when opening pinned apps
- **Smooth slide-up/down autohide** on bottom-edge hover (or `SUPER + D` / 3-finger swipe down)
- **Lightweight default system icons** (`Yaru-blue-dark`) — zero heavy external icon packs
- **Left-click**: launch / focus / cycle windows · **Right-click**: pin / unpin · **Middle-click**: close

### Fonts, Cursors & Compositor Speed
- **Inter 4.1** UI font (`sans-serif`, GTK3/4, Omarchy menus) + **JetBrainsMono Nerd Font** (`monospace`, bar glyphs, `foot`)
- **MacTahoe-cursors** (`24px`)
- **Optimized 3-pass Hyprland blur** (`size = 8, passes = 3`) with frosted layer rules for `omarchy-bar`, `pr4xh4r-dock`, `omarchy-menu`, and `omarchy-notifications`

### Touchpad Gestures (`config/hypr/input.lua`)
| Gesture | Action |
|---|---|
| 3-finger swipe Left / Right | 1:1 live workspace switch (macOS Spaces) |
| 3-finger swipe Up | Apps / Launchpad (`omarchy-menu toggle apps`) |
| 3-finger swipe Down | Toggle bottom dock |
| 4-finger swipe Up | True Fullscreen toggle (auto-hides top navbar) |
| 4-finger swipe Down | Pop out to centered floating window (`1080×640`) / snap back to tile |
| 4-finger swipe Left / Right | Focus left / right window on same workspace |

### Browser & System Performance (`system/`)
- Hardware VAAPI video decode & GPU rasterization flags for Chromium & Brave
- `sysctl` tuning (`vm.swappiness=10`, `dirty_ratio=15`, `vfs_cache_pressure=50`, `tcp_fastopen=3`)
- `zram-generator` config (`zstd` compressed RAM swap, priority `100`)
- `journald` `100M` disk cap + `system/optimize-pc.sh`

---

## Quick Install (on any Omarchy setup)

```bash
git clone https://github.com/pr4xh4r/omarchy-mac-dotfiles.git
cd omarchy-mac-dotfiles

# Recommended on a different laptop/monitor so your display scale isn't overwritten:
./install.sh --keep-monitors

# Or include kernel/ZRAM/journald optimizations (asks for sudo):
./install.sh --keep-monitors --with-system
```

### Notes
- `config/hypr/monitors.lua` defaults to `scale = 1.25` (for 1080p 14" screens). Use `--keep-monitors` or adjust it to match your display.
- Make sure `ttf-jetbrains-mono-nerd` (included by default in Omarchy) is installed for top-bar glyphs.
- After installing, existing backups are safely stored in `~/.config/omarchy-mac-backup-<timestamp>/`.
