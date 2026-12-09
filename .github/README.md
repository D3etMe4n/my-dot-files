# my-dot-files

Personal **CachyOS / Arch Linux** Wayland desktop & developer dotfiles built around **Umbriel** (with **Niri** fallback), **Noctalia Shell**, **Noctalia Greeter**, **Foot**, **Fish / Zsh**, and **fcitx5-lotus**.

## Bare Git Repository Model (Zero Symlinks)

This repository uses a **Git Bare Repo** (`~/.dotfiles.git` with `--work-tree=$HOME`):

- Every config and wallpaper is checked out as a **real file** directly in `~/.config/`, `~/Pictures/`, and `~/` — **no symlinks**.
- **Safe deletion**: You can safely delete `~/.dotfiles.git` (or any temporary files) on a new or existing machine without losing or breaking any configuration.
- No `$HOME/.gitignore` is created (to avoid interfering with other Git projects); untracked files are hidden via `status.showUntrackedFiles = no` and `~/.dotfiles.git/info/exclude`.

## Quick Start (Fresh Machine)

### 1. Desktop Only (Default)
Installs minimal desktop packages, checks out real configs & wallpapers (backing up conflicts to `~/config.backup/<timestamp>/`), sets up `noctalia-greeter`/`greetd`, and configures **fcitx5-lotus**:

```bash
curl -fsSL https://raw.githubusercontent.com/D3etMe4n/my-dot-files/main/.dotfiles/install.sh | bash
```

*(Or clone first and run `~/.dotfiles/install.sh --desktop`.)*

### 2. Add Developer Tools (`--dev-tools`) or Everything (`--all`)

```bash
# Add coding tools (antigravity-ide, vscode, zed, neovim, podman rootless, mise, rustup, go, uv, gh, jetbrains-toolbox...)
~/.dotfiles/install.sh --dev-tools

# Or install desktop + dev tools together on a fresh machine:
curl -fsSL https://raw.githubusercontent.com/D3etMe4n/my-dot-files/main/.dotfiles/install.sh | bash -s -- --all
```

## CLI Flags (`~/.dotfiles/install.sh`)

| Flag | Description |
| :--- | :--- |
| `--desktop` | **Default** when no flags are passed. Desktop packages + config checkout + greeter/services + `fcitx5-lotus` (no dev tools). |
| `--dev-tools` | Install & configure coding tools (`antigravity-ide`, `visual-studio-code-bin`, `zed`, `neovim`, `podman` rootless + socket, `mise`, `rustup`, `go`, `uv`, `github-cli`, `jetbrains-toolbox`, `meld`, `obsidian`). |
| `--all` | Run both `--desktop` and `--dev-tools`. |
| `--packages` | Only install minimal desktop packages. |
| `--config` | Only checkout real dotfiles into `$HOME` and render Noctalia `settings.toml`. |
| `--system` | Only configure `noctalia-greeter`, copy `/etc/greetd/config.toml`, and enable desktop systemd services. |
| `--fcitx5` | Only run the official `fcitx5-lotus` setup script (`~/.dotfiles/scripts/setup-fcitx5-lotus.sh`). |
| `--no-wallpapers` | Skip checking out `~/Pictures/Wallpapers` via sparse-checkout. |
| `--force-settings` | Overwrite `~/.local/state/noctalia/settings.toml` from `settings.toml.tmpl`. |
| `--repo <url>` | Custom Git repo URL for the bare clone. |

## Daily Usage

Both **Fish** and **Zsh** include the `dotfiles` helper (`git --git-dir="$HOME/.dotfiles.git" --work-tree="$HOME"`):

```bash
dotfiles status
dotfiles add ~/.config/umbriel/config.toml
dotfiles commit -m "update umbriel keybinds"
dotfiles push
```

## Vietnamese IME (`fcitx5-lotus`)

Configured by `~/.dotfiles/scripts/setup-fcitx5-lotus.sh` following the official `LotusInputMethod/fcitx5-lotus` Arch + Wayland guide:

- Installs `fcitx5`, `fcitx5-configtool`, `fcitx5-gtk`, `fcitx5-qt`, `acl`, and `fcitx5-lotus-bin`.
- Loads `uinput` and persists `/etc/modules-load.d/uinput.conf`, runs `systemd-sysusers`, reloads udev rules, and enables `fcitx5-lotus-server@$USER.service`.
- Writes Wayland-native IME env vars (`XMODIFIERS=@im=fcitx`, `QT_IM_MODULES=wayland;fcitx;ibus`, `SDL_IM_MODULE=fcitx`, `GLFW_IM_MODULE=ibus`) to `~/.config/environment.d/fcitx5.conf` and sets `gtk-im-module=fcitx` in GTK 3/4 `settings.ini` (keeping `GTK_IM_MODULE` and `QT_IM_MODULE` unset globally per the official Fcitx 5 Wayland wiki).

## Repository Layout

```text
$HOME/
├── .github/README.md                       # Rendered by GitHub as repo homepage
├── .dotfiles/
│   ├── install.sh                          # Main bootstrap script
│   ├── scripts/setup-fcitx5-lotus.sh       # Official fcitx5-lotus IME setup
│   ├── system/etc/greetd/config.toml       # Copied to /etc/greetd/config.toml (never symlinked)
│   └── templates/noctalia/settings.toml.tmpl # Sanitized Noctalia state template
├── .config/
│   ├── umbriel/config.toml
│   ├── niri/config.kdl
│   ├── noctalia/config.toml
│   ├── foot/foot.ini
│   ├── btop/btop.conf
│   ├── fastfetch/config.jsonc
│   ├── fish/{config.fish,functions/}
│   ├── fcitx5/{config,profile,conf/}
│   ├── environment.d/fcitx5.conf
│   ├── gtk-3.0/ & gtk-4.0/ (incl. settings.ini)
│   ├── luciole/settings.toml
│   ├── mise/config.toml
│   ├── zed/{settings.json,keymap.json}
│   └── starship.toml
├── .zshrc & .p10k.zsh
└── Pictures/{Wallpapers/,icons/}
```
