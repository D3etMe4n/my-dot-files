#!/usr/bin/env bash
set -euo pipefail

# Bootstrap script for CachyOS/Arch dotfiles (Umbriel + Niri + Noctalia + Foot + Fish/Zsh)

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="$HOME/config.backup"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$TIMESTAMP"

DO_PACKAGES=0
DO_LINKS=0
DO_SYSTEM=0
SKIP_WALLPAPERS=0
FORCE_SETTINGS=0

# Minimal packages from CachyOS / Arch official repositories
REPO_PACKAGES=(
  # Compositors & Portals
  umbriel
  xdg-desktop-portal-umbriel
  niri
  xwayland-satellite
  xdg-desktop-portal-gtk
  xdg-desktop-portal-gnome
  polkit-gnome
  gnome-keyring

  # Desktop Shell & Greeter
  noctalia
  noctalia-greeter
  greetd
  ddcutil
  power-profiles-daemon
  upower
  slurp

  # Terminal, Shells & CLI
  foot
  fish
  zsh
  cachyos-fish-config
  cachyos-zsh-config
  starship
  fastfetch
  btop
  eza
  zoxide
  direnv
  mise
  lazygit
  git
  wl-clipboard
  jq

  # File Manager, Audio, IME & Browser
  luciole
  thunar
  gvfs
  gvfs-mtp
  pipewire
  pipewire-alsa
  pipewire-pulse
  pipewire-jack
  wireplumber
  pwvucontrol
  fcitx5
  fcitx5-configtool
  firefox

  # Themes & Fonts
  adw-gtk-theme
  papirus-icon-theme
  ttf-jetbrains-mono-nerd
  ttf-meslo-nerd
  ttf-googlesanscode-nerd
  noto-fonts
  noto-fonts-cjk
  noto-fonts-emoji
  cantarell-fonts

  # Network & Bluetooth
  networkmanager
  bluez
  bluez-utils
)

# AUR packages (installed via paru or yay if available)
AUR_PACKAGES=(
  fcitx5-lotus-bin
  papirus-folders
)

log()  { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[ERR ]\033[0m %s\n' "$*" >&2; }

usage() {
  cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Bootstrap CachyOS/Arch desktop environment (Umbriel, Niri, Noctalia, Foot, Fish/Zsh).
When no action flags are provided, --all is assumed.

Options:
  --all             Run packages, links, and system setup (default)
  --packages        Install minimal repository and AUR dependencies
  --links           Backup existing configs into ~/config.backup/ and create symlinks
  --system          Configure noctalia-greeter, /etc/greetd/config.toml, and systemd services
  --no-wallpapers   Skip symlinking ~/Pictures/Wallpapers
  --force-settings  Overwrite existing ~/.local/state/noctalia/settings.toml from template
  -h, --help        Show this help message
EOF
}

parse_args() {
  local action_set=0
  while (($#)); do
    case "$1" in
      --all)
        DO_PACKAGES=1
        DO_LINKS=1
        DO_SYSTEM=1
        action_set=1
        ;;
      --packages)
        DO_PACKAGES=1
        action_set=1
        ;;
      --links)
        DO_LINKS=1
        action_set=1
        ;;
      --system)
        DO_SYSTEM=1
        action_set=1
        ;;
      --no-wallpapers)
        SKIP_WALLPAPERS=1
        ;;
      --force-settings)
        FORCE_SETTINGS=1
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

  if ((action_set == 0)); then
    DO_PACKAGES=1
    DO_LINKS=1
    DO_SYSTEM=1
  fi
}

install_packages() {
  if ! command -v pacman >/dev/null 2>&1; then
    err "pacman not found. This script targets CachyOS / Arch Linux."
    exit 1
  fi

  log "Refreshing package database and installing official packages..."
  sudo pacman -S --needed --noconfirm "${REPO_PACKAGES[@]}"

  local aur_helper=""
  if command -v paru >/dev/null 2>&1; then
    aur_helper="paru"
  elif command -v yay >/dev/null 2>&1; then
    aur_helper="yay"
  fi

  if [[ -n "$aur_helper" ]]; then
    log "Installing AUR packages via $aur_helper..."
    "$aur_helper" -S --needed --noconfirm "${AUR_PACKAGES[@]}"
  else
    warn "Neither paru nor yay found. Skipping AUR packages: ${AUR_PACKAGES[*]}"
  fi
}

backup_and_link() {
  local src="$1"
  local dest="$2"

  if [[ ! -e "$src" ]]; then
    warn "Source missing, skipping: $src"
    return 0
  fi

  # Already linked to the exact target
  if [[ -L "$dest" ]]; then
    local current_target
    current_target="$(readlink -f "$dest" || true)"
    if [[ "$current_target" == "$(readlink -f "$src")" ]]; then
      log "Already linked: $dest -> $src"
      return 0
    fi
  fi

  # Backup any existing file, directory, or conflicting symlink
  if [[ -e "$dest" || -L "$dest" ]]; then
    local rel="${dest#"$HOME"/}"
    local backup_target="$BACKUP_DIR/$rel"
    mkdir -p "$(dirname "$backup_target")"
    mv "$dest" "$backup_target"
    log "Backed up: $dest -> $backup_target"
  fi

  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  log "Linked: $dest -> $src"
}

render_noctalia_settings() {
  local tmpl="$REPO_DIR/templates/noctalia/settings.toml.tmpl"
  local dest="$HOME/.local/state/noctalia/settings.toml"

  if [[ ! -f "$tmpl" ]]; then
    warn "Noctalia settings template not found: $tmpl"
    return 0
  fi

  if [[ -f "$dest" && "$FORCE_SETTINGS" -eq 0 ]]; then
    log "Keeping existing $dest (pass --force-settings to overwrite)"
    return 0
  fi

  if [[ -e "$dest" || -L "$dest" ]]; then
    local rel="${dest#"$HOME"/}"
    local backup_target="$BACKUP_DIR/$rel"
    mkdir -p "$(dirname "$backup_target")"
    mv "$dest" "$backup_target"
    log "Backed up: $dest -> $backup_target"
  fi

  mkdir -p "$(dirname "$dest")"
  sed "s|__HOME__|$HOME|g" "$tmpl" > "$dest"
  chmod 600 "$dest"
  log "Rendered Noctalia settings: $dest"
}

setup_links() {
  log "Linking dotfiles (backups if needed go to $BACKUP_DIR)..."

  # Whole config directories
  backup_and_link "$REPO_DIR/config/umbriel"   "$HOME/.config/umbriel"
  backup_and_link "$REPO_DIR/config/niri"      "$HOME/.config/niri"
  backup_and_link "$REPO_DIR/config/noctalia"  "$HOME/.config/noctalia"
  backup_and_link "$REPO_DIR/config/fastfetch" "$HOME/.config/fastfetch"
  backup_and_link "$REPO_DIR/config/gtk-3.0"   "$HOME/.config/gtk-3.0"
  backup_and_link "$REPO_DIR/config/gtk-4.0"   "$HOME/.config/gtk-4.0"

  # Individual files/subdirs (preserve local runtime files & generated themes)
  backup_and_link "$REPO_DIR/config/foot/foot.ini"       "$HOME/.config/foot/foot.ini"
  backup_and_link "$REPO_DIR/config/btop/btop.conf"      "$HOME/.config/btop/btop.conf"
  backup_and_link "$REPO_DIR/config/luciole/settings.toml" "$HOME/.config/luciole/settings.toml"
  backup_and_link "$REPO_DIR/config/fish/config.fish"    "$HOME/.config/fish/config.fish"
  backup_and_link "$REPO_DIR/config/fish/functions"      "$HOME/.config/fish/functions"
  backup_and_link "$REPO_DIR/config/starship.toml"       "$HOME/.config/starship.toml"

  # Home dotfiles
  backup_and_link "$REPO_DIR/home/.zshrc"    "$HOME/.zshrc"
  backup_and_link "$REPO_DIR/home/.p10k.zsh" "$HOME/.p10k.zsh"

  # Assets
  backup_and_link "$REPO_DIR/assets/icons" "$HOME/Pictures/icons"
  if ((SKIP_WALLPAPERS == 0)); then
    backup_and_link "$REPO_DIR/assets/Wallpapers" "$HOME/Pictures/Wallpapers"
  else
    log "Skipping Wallpapers symlink (--no-wallpapers)"
  fi

  # Noctalia runtime settings from sanitized template
  render_noctalia_settings
}

setup_system() {
  local greeter_setup="/usr/share/noctalia-greeter/setup_greeter_system.sh"
  local greetd_src="$REPO_DIR/system/etc/greetd/config.toml"
  local greetd_dest="/etc/greetd/config.toml"

  if [[ -x "$greeter_setup" ]]; then
    log "Running noctalia-greeter system setup..."
    sudo "$greeter_setup"
  else
    warn "Greeter setup script not found: $greeter_setup"
  fi

  # NEVER symlink /etc/greetd/config.toml into $HOME (greetd/greeter cannot traverse 700 home dirs)
  if [[ -f "$greetd_src" ]]; then
    if [[ -e "$greetd_dest" || -L "$greetd_dest" ]]; then
      sudo cp -a "$greetd_dest" "${greetd_dest}.bak.${TIMESTAMP}"
      log "Backed up existing $greetd_dest to ${greetd_dest}.bak.${TIMESTAMP}"
    fi
    sudo install -Dm644 "$greetd_src" "$greetd_dest"
    log "Installed $greetd_dest (copied, not symlinked)"
  fi

  log "Enabling system services..."
  for svc in greetd NetworkManager bluetooth power-profiles-daemon; do
    if systemctl list-unit-files "${svc}.service" >/dev/null 2>&1; then
      sudo systemctl enable "${svc}.service"
    fi
  done

  log "Enabling user audio & keyring sockets/services..."
  systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service gnome-keyring-daemon.socket 2>/dev/null || \
    warn "Could not enable user units (no active systemd user session)."
}

main() {
  parse_args "$@"

  if ((DO_PACKAGES == 1)); then
    install_packages
  fi
  if ((DO_LINKS == 1)); then
    setup_links
  fi
  if ((DO_SYSTEM == 1)); then
    setup_system
  fi

  log "Done! Recommended next steps:"
  log "  1. Set Fish as default shell (optional): chsh -s /usr/bin/fish"
  log "  2. Launch Umbriel or Niri from greetd after reboot, or run: umbriel config validate"
  log "  3. In Noctalia Settings -> Templates, verify Foot / Btop / Luciole are enabled."
}

main "$@"
