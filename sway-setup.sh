#!/usr/bin/env bash
# sway-setup.sh — §3 Sway + greetd for Ubuntu 24.04
# Idempotent: safe to re-run.
set -euo pipefail

log() { echo "▸ $*"; }

# ── Core Sway stack ───────────────────────────────────────────────────────────
log "Installing Sway stack..."
sudo apt install -y \
  sway swaybg swayidle swaylock waybar foot wofi \
  xwayland grim slurp wl-clipboard brightnessctl playerctl \
  pipewire pipewire-pulse wireplumber pavucontrol \
  fonts-noto fonts-firacode \
  greetd dunst

sudo apt install -y kanshi 2>/dev/null \
  && log "kanshi installed" \
  || log "kanshi not in repos — skipping (add manually later)"

sudo apt install -y mako 2>/dev/null \
  && log "mako installed" \
  || log "mako not in repos — dunst will be used for notifications"

# ── tuigreet (not in Ubuntu repos — pull binary from GitHub) ─────────────────
if ! command -v tuigreet &>/dev/null; then
  log "Fetching tuigreet..."
  VER=$(curl -fsSL https://api.github.com/repos/apognu/tuigreet/releases/latest \
        | grep -oP '"tag_name":\s*"\K[^"]+')
  FNAME="${VER#v}"   # strip leading v for the filename (tag may be "0.9.1" or "v0.9.1")
  curl -fsSL \
    "https://github.com/apognu/tuigreet/releases/download/${VER}/tuigreet-${FNAME}-amd64" \
    -o /tmp/tuigreet
  sudo install -m 755 /tmp/tuigreet /usr/local/bin/tuigreet
  log "tuigreet installed: $(tuigreet --version 2>&1 | head -1)"
else
  log "tuigreet already installed: $(tuigreet --version 2>&1 | head -1)"
fi

# ── greetd config ─────────────────────────────────────────────────────────────
log "Configuring greetd..."
sudo tee /etc/greetd/config.toml > /dev/null <<'EOF'
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --cmd sway"
user = "greeter"
EOF

# Ensure greeter user exists (greetd pkg usually creates it, but be safe)
id greeter &>/dev/null \
  || sudo useradd -r -M -s /usr/sbin/nologin -d /var/lib/greetd greeter

# Enable greetd; suppress getty conflict on tty1
sudo systemctl enable greetd
sudo systemctl disable getty@tty1.service 2>/dev/null || true

# ── Sway base config ──────────────────────────────────────────────────────────
mkdir -p ~/.config/sway
if [ ! -f ~/.config/sway/config ]; then
  cp /etc/sway/config ~/.config/sway/config
  log "Sway config copied to ~/.config/sway/config — edit outputs/keybinds there"
fi

# ── Pipewire user services ────────────────────────────────────────────────────
systemctl --user enable pipewire pipewire-pulse wireplumber 2>/dev/null \
  && log "Pipewire user services enabled" \
  || log "Pipewire user services: check manually after first Sway login"

log "────────────────────────────────────────"
log "Done. Reboot to launch Sway via greetd."
log "Login prompt: tuigreet  →  sway starts."
log "Mod key is Super (Win key) by default."
log "Mod+Enter = terminal (foot)"
log "Mod+d     = launcher (wofi)"
