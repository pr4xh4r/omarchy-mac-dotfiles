#!/bin/bash
# ============================================================
# 🚀 Omarchy PC Optimizer (Intel P-State + power-profiles-daemon safe)
# Run with: bash ~/optimize-pc.sh
# ============================================================

set -e
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

ok()     { echo -e "${GREEN}✅ $1${NC}"; }
header() { echo -e "\n${BLUE}━━ $1 ━━${NC}"; }

header "FIX 1 — Kernel / VM Performance (swappiness 150 -> 10)"
sudo tee /etc/sysctl.d/99-performance.conf > /dev/null << 'SYSCTL'
vm.swappiness=10
vm.dirty_ratio=15
vm.dirty_background_ratio=5
vm.vfs_cache_pressure=50
net.core.netdev_max_backlog=16384
net.ipv4.tcp_fastopen=3
SYSCTL
sudo sysctl -p /etc/sysctl.d/99-performance.conf
ok "Kernel VM params applied"

header "FIX 2 — ZRAM (compressed RAM like macOS)"
sudo pacman -S --noconfirm --needed zram-generator
sudo tee /etc/systemd/zram-generator.conf > /dev/null << 'ZRAM'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
swap-priority = 100
ZRAM
sudo systemctl daemon-reload
sudo systemctl start systemd-zram-setup@zram0
ok "ZRAM enabled with zstd compression"

header "FIX 3 — Shrink & Cap Journal Logs"
sudo mkdir -p /etc/systemd/journald.conf.d
sudo tee /etc/systemd/journald.conf.d/99-limit.conf > /dev/null << 'JOURNAL'
[Journal]
SystemMaxUse=100M
RuntimeMaxUse=50M
JOURNAL
sudo journalctl --vacuum-size=100M
sudo systemctl restart systemd-journald
ok "Journal capped at 100M"

header "FIX 4 — Disable Ollama Boot Autostart"
sudo systemctl disable ollama 2>/dev/null || true
ok "Ollama disabled at boot (start manually anytime: sudo systemctl start ollama)"

header "FIX 5 — Clean Old Pacman Cache"
sudo pacman -Sc --noconfirm
ok "Old pacman package cache cleaned"
