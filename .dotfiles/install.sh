#!/usr/bin/env bash
set -euo pipefail

# Bootstrap script for CachyOS / Arch Linux dotfiles (Bare Git Repo -> Real Files in $HOME)
# Default action (no flags): --desktop (desktop packages, real config files, greeter/services, fcitx5-lotus)
# Dev tools are opt-in via --dev-tools or --all.

DOTFILES_GIT_DIR="${DOTFILES_GIT_DIR:-$HOME/.dotfiles.git}"
DEFAULT_REPO_URL="https://github.com/D3etMe4n/my-dot-files.git"
REPO_URL="$DEFAULT_REPO_URL"
BACKUP_ROOT="$HOME/config.backup"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$TIMESTAMP"

DO_PACKAGES=0
DO_CONFIG=0
DO_SYSTEM=0
DO_FCITX5=0
DO_DEV_TOOLS=0
SKIP_WALLPAPERS=0
FORCE_SETTINGS=0

DESKTOP_REPO_PACKAGES=(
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
  fcitx5-gtk
  fcitx5-qt
  acl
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

DESKTOP_AUR_PACKAGES=(
  fcitx5-lotus-bin
  papirus-folders
)

DEV_REPO_PACKAGES=(
  base-devel
  neovim
  zed
  podman
  docker-compose
  mise
  rustup
  go
  uv
  github-cli
  lazygit
  ripgrep
  bat
  duf
  meld
  obsidian
)

DEV_AUR_PACKAGES=(
  antigravity-ide
  visual-studio-code-bin
  jetbrains-toolbox
)

log()  { printf '\033[1;34m[INFO]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[ERR ]\033[0m %s\n' "$*" >&2; }

usage() {
  cat <<'USAGE'
Usage: install.sh [OPTIONS]

Bootstrap CachyOS / Arch Linux desktop and/or developer environment using a Bare Git Repo.
All configs are checked out as REAL files in $HOME (safe to delete ~/.dotfiles.git afterward).

Action Flags:
  --desktop         Install desktop packages, deploy configs, setup greeter/services & fcitx5-lotus
                    (DEFAULT when no action flags are passed; does NOT install dev tools)
  --dev-tools       Install and configure coding tools (antigravity-ide, vscode, zed, neovim,
                    podman rootless, mise runtimes, rustup, go, uv, gh, jetbrains-toolbox, etc.)
  --all             Run EVERYTHING (--desktop + --dev-tools)

Granular Action Flags:
  --packages        Install minimal desktop packages only
  --config          Clone/checkout real dotfiles into $HOME (backups go to ~/config.backup/)
  --system          Configure noctalia-greeter, copy /etc/greetd/config.toml & enable services
  --fcitx5          Run official fcitx5-lotus Vietnamese IME setup script

Modifiers:
  --no-wallpapers   Skip checking out ~/Pictures/Wallpapers
  --force-settings  Overwrite existing ~/.local/state/noctalia/settings.toml from template
  --repo <url>      Override Git repository URL (default: https://github.com/D3etMe4n/my-dot-files.git)
  -h, --help        Show this help message
USAGE
}

parse_args() {
  local action_set=0
  while (($#)); do
    case "$1" in
      --desktop)
        DO_PACKAGES=1
        DO_CONFIG=1
        DO_SYSTEM=1
        DO_FCITX5=1
        action_set=1
        ;;
      --dev-tools)
        DO_DEV_TOOLS=1
        action_set=1
        ;;
      --all)
        DO_PACKAGES=1
        DO_CONFIG=1
        DO_SYSTEM=1
        DO_FCITX5=1
        DO_DEV_TOOLS=1
        action_set=1
        ;;
      --packages)
        DO_PACKAGES=1
        action_set=1
        ;;
      --config)
        DO_CONFIG=1
        action_set=1
        ;;
      --system)
        DO_SYSTEM=1
        action_set=1
        ;;
      --fcitx5)
        DO_FCITX5=1
        action_set=1
        ;;
      --no-wallpapers)
        SKIP_WALLPAPERS=1
        ;;
      --force-settings)
        FORCE_SETTINGS=1
        ;;
      --repo)
        shift
        if (($# == 0)); then
          err "--repo requires a URL argument"
          exit 1
        fi
        REPO_URL="$1"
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
    DO_CONFIG=1
    DO_SYSTEM=1
    DO_FCITX5=1
  fi
}

detect_aur_helper() {
  if command -v paru >/dev/null 2>&1; then
    printf 'paru\n'
  elif command -v yay >/dev/null 2>&1; then
    printf 'yay\n'
  else
    printf '\n'
  fi
}

install_pkg_groups() {
  local label="$1"
  shift
  local -n repo_ref="$1"
  local -n aur_ref="$2"

  if ! command -v pacman >/dev/null 2>&1; then
    err "pacman not found. This script targets CachyOS / Arch Linux."
    exit 1
  fi

  log "Installing $label repository packages..."
  sudo pacman -S --needed --noconfirm "${repo_ref[@]}"

  local aur_helper
  aur_helper="$(detect_aur_helper)"
  if [[ -n "$aur_helper" ]]; then
    log "Installing $label AUR packages via $aur_helper..."
    "$aur_helper" -S --needed --noconfirm "${aur_ref[@]}"
  else
    warn "Neither paru nor yay found. Skipping $label AUR packages: ${aur_ref[*]}"
  fi
}

dotfiles_git() {
  git --git-dir="$DOTFILES_GIT_DIR" --work-tree="$HOME" "$@"
}

configure_bare_repo_excludes() {
  mkdir -p "$DOTFILES_GIT_DIR/info"
  cat > "$DOTFILES_GIT_DIR/info/exclude" <<'EXCL'
.config/umbriel/noctalia.toml
.config/niri/noctalia.kdl
.config/fish/fish_variables
.config/foot/themes/noctalia
.config/btop/themes/noctalia.theme
.config/luciole/colors.toml
.config/fcitx5/conf/cached_layouts
EXCL
}

render_noctalia_settings() {
  local tmpl="$HOME/.dotfiles/templates/noctalia/settings.toml.tmpl"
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
    local backup_target="$BACKUP_DIR/.local/state/noctalia/settings.toml"
    mkdir -p "$(dirname "$backup_target")"
    mv "$dest" "$backup_target"
    log "Backed up: $dest -> $backup_target"
  fi

  mkdir -p "$(dirname "$dest")"
  sed "s|__HOME__|$HOME|g" "$tmpl" > "$dest"
  chmod 600 "$dest"
  log "Rendered Noctalia settings: $dest"
}

checkout_dotfiles() {
  if ! command -v git >/dev/null 2>&1; then
    err "git is required to checkout dotfiles."
    exit 1
  fi

  local fresh_clone=0
  if [[ ! -d "$DOTFILES_GIT_DIR" ]]; then
    log "Cloning bare repository from $REPO_URL -> $DOTFILES_GIT_DIR..."
    git clone --bare "$REPO_URL" "$DOTFILES_GIT_DIR"
    fresh_clone=1
  else
    log "Using existing bare repository at $DOTFILES_GIT_DIR"
  fi

  dotfiles_git config status.showUntrackedFiles no
  dotfiles_git config remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"
  if dotfiles_git show-ref --verify --quiet refs/heads/main; then
    dotfiles_git config branch.main.remote origin
    dotfiles_git config branch.main.merge refs/heads/main
  fi
  configure_bare_repo_excludes

  if ((SKIP_WALLPAPERS == 1)); then
    log "Enabling sparse-checkout without Pictures/Wallpapers..."
    dotfiles_git config core.sparseCheckout true
    cat > "$DOTFILES_GIT_DIR/info/sparse-checkout" <<'SPARSE'
/*
!/Pictures/Wallpapers/
SPARSE
  else
    dotfiles_git config core.sparseCheckout false || true
    rm -f "$DOTFILES_GIT_DIR/info/sparse-checkout"
  fi

  log "Checking for conflicting pre-existing files (backups -> $BACKUP_DIR)..."
  local tracked_file
  while IFS= read -r -d '' tracked_file; do
    if ((SKIP_WALLPAPERS == 1)) && [[ "$tracked_file" == Pictures/Wallpapers/* ]]; then
      continue
    fi
    local dest="$HOME/$tracked_file"
    if [[ -e "$dest" || -L "$dest" ]]; then
      # Backup if it is a symlink or differs from the version in HEAD
      if [[ -L "$dest" ]] || ((fresh_clone == 1)) || ! cmp -s "$dest" <(dotfiles_git show "HEAD:$tracked_file" 2>/dev/null || true); then
        local backup_target="$BACKUP_DIR/$tracked_file"
        mkdir -p "$(dirname "$backup_target")"
        mv "$dest" "$backup_target"
        log "Backed up: $dest -> $backup_target"
      fi
    fi
  done < <(dotfiles_git ls-tree -r -z --name-only HEAD)

  log "Checking out real config files into $HOME..."
  dotfiles_git checkout -f

  chmod +x "$HOME/.dotfiles/install.sh" "$HOME/.dotfiles/scripts/setup-fcitx5-lotus.sh" 2>/dev/null || true
  render_noctalia_settings
}

setup_system() {
  local greeter_setup="/usr/share/noctalia-greeter/setup_greeter_system.sh"
  local greetd_src="$HOME/.dotfiles/system/etc/greetd/config.toml"
  local greetd_dest="/etc/greetd/config.toml"

  if [[ -x "$greeter_setup" ]]; then
    log "Running noctalia-greeter system setup..."
    sudo "$greeter_setup"
  else
    warn "Greeter setup script not found: $greeter_setup"
  fi

  # NEVER symlink /etc/greetd/config.toml into $HOME (greetd/greeter cannot traverse mode 700 home dirs)
  if [[ -f "$greetd_src" ]]; then
    if [[ -e "$greetd_dest" || -L "$greetd_dest" ]]; then
      sudo cp -a "$greetd_dest" "${greetd_dest}.bak.${TIMESTAMP}"
      log "Backed up existing $greetd_dest to ${greetd_dest}.bak.${TIMESTAMP}"
    fi
    sudo install -Dm644 "$greetd_src" "$greetd_dest"
    log "Installed $greetd_dest (copied, not symlinked)"
  else
    warn "Greetd config not found at $greetd_src"
  fi

  log "Enabling desktop system services..."
  for svc in greetd NetworkManager bluetooth power-profiles-daemon; do
    if systemctl list-unit-files "${svc}.service" >/dev/null 2>&1; then
      sudo systemctl enable "${svc}.service"
    fi
  done

  log "Enabling user audio & keyring sockets/services..."
  systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service gnome-keyring-daemon.socket 2>/dev/null || \
    warn "Could not enable user units (no active systemd user session)."
}

setup_fcitx5() {
  local script="$HOME/.dotfiles/scripts/setup-fcitx5-lotus.sh"
  if [[ -x "$script" ]]; then
    "$script"
  else
    err "fcitx5-lotus setup script not found at $script (run --config first)."
    exit 1
  fi
}

setup_dev_tools() {
  install_pkg_groups "developer tools" DEV_REPO_PACKAGES DEV_AUR_PACKAGES

  # 1. Mise runtimes
  if command -v mise >/dev/null 2>&1 && [[ -f "$HOME/.config/mise/config.toml" ]]; then
    log "Trusting and installing mise runtimes..."
    mise trust "$HOME/.config/mise/config.toml"
    mise install
  fi

  # 2. Podman rootless + socket (matches DOCKER_HOST in config.fish)
  if command -v podman >/dev/null 2>&1; then
    if ! grep -q "^${USER}:" /etc/subuid 2>/dev/null || ! grep -q "^${USER}:" /etc/subgid 2>/dev/null; then
      log "Configuring rootless Podman subuid/subgid for $USER..."
      sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 "$USER"
    fi
    podman system migrate >/dev/null 2>&1 || true
    systemctl --user enable --now podman.socket 2>/dev/null || \
      warn "Could not enable user podman.socket (no active systemd user session)."
  fi

  # 3. Rustup default toolchain
  if command -v rustup >/dev/null 2>&1; then
    if ! rustup show active-toolchain >/dev/null 2>&1; then
      log "Setting rustup default stable toolchain..."
      rustup default stable
    fi
  fi

  # 4. Neovim note
  if command -v nvim >/dev/null 2>&1; then
    log "Neovim installed ($(nvim --version | head -n 1)). Place custom init.lua in ~/.config/nvim if desired."
  fi
}

main() {
  parse_args "$@"

  if ((DO_PACKAGES == 1)); then
    install_pkg_groups "desktop" DESKTOP_REPO_PACKAGES DESKTOP_AUR_PACKAGES
  fi
  if ((DO_CONFIG == 1)); then
    checkout_dotfiles
  fi
  if ((DO_SYSTEM == 1)); then
    setup_system
  fi
  if ((DO_FCITX5 == 1)); then
    setup_fcitx5
  fi
  if ((DO_DEV_TOOLS == 1)); then
    setup_dev_tools
  fi

  log "Setup complete!"
  log "Notes:"
  log "  - Manage dotfiles from any terminal with: dotfiles status | add | commit | push"
  log "  - All files in ~/.config and ~/Pictures are real files; deleting ~/.dotfiles.git will NOT break your configs."
  log "  - Optional: Set Fish as default shell: chsh -s /usr/bin/fish"
}

main "$@"
