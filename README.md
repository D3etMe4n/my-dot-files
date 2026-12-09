# my-dot-files

Personal **CachyOS / Arch Linux** Wayland desktop configuration built around **Umbriel** (with **Niri** fallback), **Noctalia Shell**, **Noctalia Greeter**, **Foot**, **Fish / Zsh**, and matching system utilities.

## Structure

```text
.
├── assets/
│   ├── Wallpapers/              # 60 wallpapers (~223 MiB)
│   └── icons/                   # Custom icons
├── config/
│   ├── btop/btop.conf           # System monitor config
│   ├── fastfetch/config.jsonc   # Fastfetch layout (ANSI palette synced)
│   ├── fish/                    # config.fish & functions/
│   ├── foot/foot.ini            # Foot terminal (includes Noctalia theme)
│   ├── gtk-3.0/ & gtk-4.0/      # GTK theming & Thunar overrides
│   ├── luciole/settings.toml    # File manager settings
│   ├── niri/config.kdl          # Niri fallback compositor config
│   ├── noctalia/config.toml     # Noctalia bar, launcher & widget config
│   ├── starship.toml            # Starship prompt
│   └── umbriel/config.toml      # Umbriel primary compositor config
├── home/
│   ├── .zshrc                   # CachyOS Zsh + Powerlevel10k
│   └── .p10k.zsh
├── system/
│   └── etc/greetd/config.toml   # Copied to /etc/greetd/config.toml (never symlinked)
├── templates/
│   └── noctalia/settings.toml.tmpl  # Sanitized Noctalia state settings template
└── install.sh                   # Bootstrap script
```

## Prerequisites

- **CachyOS** (or Arch Linux with `cachyos` / `cachyos-extra-v3` repositories enabled for `umbriel`, `noctalia`, `noctalia-greeter`, `cachyos-fish-config`, `cachyos-zsh-config`).
- An AUR helper (`paru` or `yay`) for `fcitx5-lotus-bin` and `papirus-folders`.

## Quick Start

```bash
git clone git@github.com:D3etMe4n/my-dot-files.git ~/codingstation/my-dot-files
cd ~/codingstation/my-dot-files
chmod +x install.sh
./install.sh
```

### Flags

| Flag | Description |
| :--- | :--- |
| `--all` | Install packages, create symlinks, render settings, and configure system services (default). |
| `--packages` | Only install minimal repository + AUR packages. |
| `--links` | Only backup existing configs to `~/config.backup/<timestamp>/` and create symlinks. |
| `--system` | Only configure `noctalia-greeter`, copy `/etc/greetd/config.toml`, and enable systemd services. |
| `--no-wallpapers` | Skip symlinking `~/Pictures/Wallpapers`. |
| `--force-settings` | Regenerate `~/.local/state/noctalia/settings.toml` from `templates/noctalia/settings.toml.tmpl`. |

## Notes

- **Safe backups**: Any pre-existing file or directory replaced by `install.sh` is moved into `~/config.backup/<YYYYMMDD-HHMMSS>/`.
- **Greeter safety**: `/etc/greetd/config.toml` is copied via `sudo install -Dm644` rather than symlinked because `greetd`/`greeter` cannot read inside mode `700` home directories.
- **Generated files stay local**: `fish_variables`, `foot/themes/noctalia`, `btop/themes/noctalia.theme`, `luciole/colors.toml`, and `umbriel/noctalia.toml` are excluded via `.gitignore` so live theme updates do not dirty the repository.
