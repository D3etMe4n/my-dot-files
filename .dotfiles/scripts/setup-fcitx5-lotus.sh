#!/usr/bin/env bash
set -euo pipefail

# Official fcitx5-lotus (Vietnamese IME) setup for Arch Linux / CachyOS on Wayland
# Reference: https://github.com/LotusInputMethod/fcitx5-lotus

SKIP_INSTALL=0

log()  { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[ERR ]\033[0m %s\n' "$*" >&2; }

usage() {
  cat <<'USAGE'
Usage: setup-fcitx5-lotus.sh [OPTIONS]

Set up fcitx5 + fcitx5-lotus-bin (uinput, systemd service, Wayland env vars).

Options:
  --skip-install  Skip pacman/AUR package installation; configure uinput, service, and env only
  -h, --help      Show this help message
USAGE
}

while (($#)); do
  case "$1" in
    --skip-install)
      SKIP_INSTALL=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      err "Unknown option: $1"
      usage
      exit 1
      ;;
  esac
  shift
done

if ((SKIP_INSTALL == 0)); then
  if ! command -v pacman >/dev/null 2>&1; then
    err "pacman not found. This script targets Arch Linux / CachyOS."
    exit 1
  fi

  log "Installing fcitx5 and uinput dependencies..."
  sudo pacman -S --needed --noconfirm \
    fcitx5 fcitx5-configtool fcitx5-gtk fcitx5-qt acl libevdev libinput libnotify

  aur_helper=""
  if command -v paru >/dev/null 2>&1; then
    aur_helper="paru"
  elif command -v yay >/dev/null 2>&1; then
    aur_helper="yay"
  fi

  if [[ -n "$aur_helper" ]]; then
    log "Installing fcitx5-lotus-bin via $aur_helper..."
    "$aur_helper" -S --needed --noconfirm fcitx5-lotus-bin
  else
    warn "Neither paru nor yay found."
    warn "Install fcitx5-lotus-bin manually from AUR (or build https://github.com/LotusInputMethod/fcitx5-lotus) before enabling the service."
  fi
fi

log "Loading uinput kernel module and persisting /etc/modules-load.d/uinput.conf..."
sudo modprobe uinput
if [[ ! -f /etc/modules-load.d/uinput.conf ]] || ! grep -qx 'uinput' /etc/modules-load.d/uinput.conf; then
  printf 'uinput\n' | sudo tee /etc/modules-load.d/uinput.conf >/dev/null
fi

if command -v systemd-sysusers >/dev/null 2>&1; then
  log "Ensuring uinput_proxy system user exists via systemd-sysusers..."
  sudo systemd-sysusers
fi

log "Reloading udev rules for /dev/uinput..."
sudo udevadm control --reload-rules
sudo udevadm trigger

if systemctl list-unit-files 'fcitx5-lotus-server@.service' >/dev/null 2>&1; then
  log "Enabling and starting fcitx5-lotus-server@${USER}.service..."
  sudo systemctl enable --now "fcitx5-lotus-server@${USER}.service"
else
  warn "fcitx5-lotus-server@.service unit not found (fcitx5-lotus-bin may not be installed yet)."
fi

env_dir="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d"
env_file="$env_dir/fcitx5.conf"
desired_env=$(cat <<'ENV'
XMODIFIERS=@im=fcitx
QT_IM_MODULES=wayland;fcitx;ibus
SDL_IM_MODULE=fcitx
GLFW_IM_MODULE=ibus
ENV
)

mkdir -p "$env_dir"
if [[ ! -f "$env_file" ]] || [[ "$(cat "$env_file")" != "$desired_env" ]]; then
  printf '%s\n' "$desired_env" > "$env_file"
  log "Wrote Wayland/XWayland IME environment variables to $env_file"
else
  log "IME environment variables already up to date in $env_file"
fi

# Per official Fcitx 5 Wayland wiki: set gtk-im-module=fcitx in settings.ini (not GTK_IM_MODULE env)
# so native Wayland GTK3/4 apps use text-input-v3 while XWayland GTK apps fall back to fcitx.
ensure_gtk_im_module() {
  local ini_file="$1"
  mkdir -p "$(dirname "$ini_file")"
  if [[ ! -f "$ini_file" ]]; then
    printf '[Settings]\ngtk-im-module=fcitx\n' > "$ini_file"
    log "Created $ini_file with gtk-im-module=fcitx"
  elif grep -qE '^gtk-im-module=' "$ini_file"; then
    sed -i 's/^gtk-im-module=.*/gtk-im-module=fcitx/' "$ini_file"
  elif grep -q '^\[Settings\]' "$ini_file"; then
    sed -i '/^\[Settings\]/a gtk-im-module=fcitx' "$ini_file"
  else
    printf '\n[Settings]\ngtk-im-module=fcitx\n' >> "$ini_file"
  fi
}

ensure_gtk_im_module "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/settings.ini"
ensure_gtk_im_module "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-4.0/settings.ini"

log "fcitx5-lotus setup complete!"
log "Next: Log out and back in (or reboot), then verify 'Lotus' is listed in fcitx5-configtool."
