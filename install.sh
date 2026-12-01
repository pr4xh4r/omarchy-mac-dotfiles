#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Omarchy macOS Liquid Glass Setup Installer
# Usage:
#   ./install.sh                  # Install UI, dock, icons, fonts & gestures
#   ./install.sh --keep-monitors  # Keep your existing monitors.lua
#   ./install.sh --with-system    # Also apply sysctl/ZRAM/journald tweaks (sudo)
# ============================================================

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KEEP_MONITORS=false
WITH_SYSTEM=false

for arg in "$@"; do
  case "$arg" in
    --keep-monitors) KEEP_MONITORS=true ;;
    --with-system)   WITH_SYSTEM=true ;;
    -h|--help)
      sed -n '3,10p' "$0"
      exit 0
      ;;
  esac
done

BACKUP_DIR="$HOME/.config/omarchy-mac-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"

echo "==> Backing up existing configs to $BACKUP_DIR"
for rel in hypr omarchy/shell.json omarchy/shell.toml fontconfig gtk-3.0/settings.ini gtk-4.0/settings.ini foot/foot.ini; do
  if [[ -e "$HOME/.config/$rel" ]]; then
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -a "$HOME/.config/$rel" "$BACKUP_DIR/$rel"
  fi
done

echo "==> Installing Hyprland configs"
mkdir -p "$HOME/.config/hypr"
for f in "$REPO_DIR"/config/hypr/*; do
  base="$(basename "$f")"
  if [[ "$KEEP_MONITORS" == "true" && "$base" == "monitors.lua" && -f "$HOME/.config/hypr/monitors.lua" ]]; then
    echo "    Skipping monitors.lua (--keep-monitors)"
    continue
  fi
  cp -a "$f" "$HOME/.config/hypr/$base"
done

echo "==> Installing Omarchy shell config, plugins, Mac theme & dock pins"
mkdir -p "$HOME/.config/omarchy/plugins" "$HOME/.config/omarchy/themes" "$HOME/.cache"
rm -rf "$HOME/.config/omarchy/plugins/pr4xh4r.bluetooth" "$HOME/.config/omarchy/plugins/pr4xh4r.network"
cp -a "$REPO_DIR/config/omarchy/shell.json" "$HOME/.config/omarchy/shell.json"
cp -a "$REPO_DIR/config/omarchy/shell.toml" "$HOME/.config/omarchy/shell.toml"
cp -a "$REPO_DIR/config/omarchy/dock-pinned" "$HOME/.cache/nwg-dock-pinned"
cp -a "$REPO_DIR/config/omarchy/themes/mac" "$HOME/.config/omarchy/themes/"
for p in "$REPO_DIR"/config/omarchy/plugins/*; do
  name="$(basename "$p")"
  rm -rf "$HOME/.config/omarchy/plugins/$name"
  cp -a "$p" "$HOME/.config/omarchy/plugins/$name"
done

echo "==> Installing Fontconfig, GTK, and foot settings"
mkdir -p "$HOME/.config/fontconfig/conf.d" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" "$HOME/.config/foot"
cp -a "$REPO_DIR/config/fontconfig/fonts.conf" "$HOME/.config/fontconfig/fonts.conf"
cp -a "$REPO_DIR/config/fontconfig/conf.d/10-macos-ui.conf" "$HOME/.config/fontconfig/conf.d/10-macos-ui.conf"
cp -a "$REPO_DIR/config/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
cp -a "$REPO_DIR/config/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
cp -a "$REPO_DIR/config/foot/foot.ini" "$HOME/.config/foot/foot.ini"

echo "==> Merging browser GPU & VAAPI flags (preserving existing flags)"
for browser in chromium brave; do
  src="$REPO_DIR/config/browser/${browser}-flags.conf"
  dst="$HOME/.config/${browser}-flags.conf"
  if [[ -f "$dst" ]]; then
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      grep -Fxq "$line" "$dst" || echo "$line" >> "$dst"
    done < "$src"
  else
    cp -a "$src" "$dst"
  fi
done

# Install Inter font if missing
if ! fc-list : family 2>/dev/null | grep -qi "^Inter$"; then
  echo "==> Installing Inter 4.1 UI font"
  tmp_inter="$(mktemp -d)"
  mkdir -p "$HOME/.local/share/fonts/Inter"
  if curl -sL "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip" -o "$tmp_inter/inter.zip"; then
    unzip -q "$tmp_inter/inter.zip" -d "$tmp_inter"
    cp "$tmp_inter"/extras/otf/Inter-*.otf "$tmp_inter"/extras/otf/InterDisplay-*.otf "$HOME/.local/share/fonts/Inter/" 2>/dev/null || true
  fi
  rm -rf "$tmp_inter"
fi
fc-cache -f >/dev/null 2>&1 || true

# Install MacTahoe cursors if missing (lightweight sparse clone of cursors only)
if [[ ! -d "$HOME/.local/share/icons/MacTahoe-cursors" ]]; then
  echo "==> Installing MacTahoe cursors"
  tmp_cur="$(mktemp -d)"
  if git clone --depth=1 --filter=blob:none --sparse https://github.com/vinceliuice/MacTahoe-icon-theme.git "$tmp_cur" >/dev/null 2>&1; then
    (cd "$tmp_cur" && git sparse-checkout set cursors && cd cursors && ./install.sh) || true
  fi
  rm -rf "$tmp_cur"
fi

# Stop legacy nwg-dock-hyprland if running (replaced by pr4xh4r.dock)
pkill -x nwg-dock-hyprla 2>/dev/null || true

# Disable EasyEffects autostart by default if present
systemctl --user disable --now easyeffects 2>/dev/null || true

if command -v omarchy >/dev/null 2>&1; then
  echo "==> Applying Mac theme and reloading Omarchy shell"
  omarchy theme set mac || true
fi

if command -v gsettings >/dev/null 2>&1 && [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
  gsettings set org.gnome.desktop.interface font-name "Inter 11" || true
  gsettings set org.gnome.desktop.interface document-font-name "Inter 11" || true
  gsettings set org.gnome.desktop.interface monospace-font-name "JetBrainsMono Nerd Font 11" || true
  gsettings set org.gnome.desktop.interface icon-theme "Yaru-blue-dark" || true
  [[ -d "$HOME/.local/share/icons/MacTahoe-cursors" ]] && gsettings set org.gnome.desktop.interface cursor-theme "MacTahoe-cursors" || true
  gsettings set org.gnome.desktop.interface cursor-size 24 || true
fi

if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  hyprctl reload || true
  hyprctl setcursor MacTahoe-cursors 24 >/dev/null 2>&1 || true
fi

if command -v omarchy >/dev/null 2>&1; then
  OMARCHY_MENU_FONT=Inter XCURSOR_THEME=MacTahoe-cursors HYPRCURSOR_THEME=MacTahoe-cursors omarchy restart shell || true
fi

if [[ "$WITH_SYSTEM" == "true" ]]; then
  echo "==> Running system performance script (requires sudo)"
  bash "$REPO_DIR/system/optimize-pc.sh"
fi

echo ""
echo "Done! Your Omarchy macOS Liquid Glass setup is installed."
echo "Optional system tweaks (swappiness=10, ZRAM, journald cap): bash $REPO_DIR/system/optimize-pc.sh"
