# 🛠️ Modern CLI Stack, Packages & Implementation Guide

This document provides a technical reference for the packages, plugins, standalone fallbacks, and implementation details powering this multi-OS command-line environment across **Debian/Ubuntu** (`apt-get`), **RHEL/Fedora/AlmaLinux/Rocky/CentOS** (`dnf`/`yum`), **Arch Linux** (`pacman`), and **macOS** (`brew`) on `x86_64` and `aarch64` across the `minimal`, `server`, and `full` profiles.

---

## 🏗️ 1. Architecture Overview & Philosophy

The installer combines native distribution packages with pinned, SHA256-verified standalone binary fallbacks so the exact same shell experience works uniformly across workstations, headless servers, and containers:

1. **Multi-OS & Multi-Arch Support**: Detects the OS family (`debian`, `redhat`, `arch`, `macos`), package manager (`apt-get`, `dnf`/`yum`, `pacman`, `brew`), and normalized architecture (`x86_64`, `aarch64`). Unsupported architectures fail explicitly during binary fallback rather than silently defaulting to `x86_64`.
2. **Tiered Profiles (`minimal`, `server`, `full`)**: Defined in [`manifests/profiles/`](manifests/profiles/), allowing minimal shell-only deployments, headless server toolsets, or full workstation setups with Nerd Fonts and `cliamp`.
3. **Information Visibility**: Nerd Font icons for files and directories via `eza`, syntax highlighting via `bat`, Git branch/status indicators in Powerlevel10k, and a `tmux-powerline` status bar.
4. **Instant Search & Navigation**: Direct frecency jumping with `zoxide`, fuzzy completion with `fzf-tab`, and `bat`/`eza` previews inside `fzf`.
5. **Reproducibility & Ergonomic Safety**: Upstream repositories and release binaries are pinned with SHA256 checksums in [`manifests/pins.env`](manifests/pins.env), `cat` remains untouched UNIX `cat`, `htop` and `btop` remain independent, and dotfiles are deployed idempotently with `cmp -s` before creating `*.bak.<timestamp>` backups.

---

## 📦 2. Complete Package & Component Inventory

| Tool / Component | Profile(s) | Package / Source | Binary / Location | Purpose & Key Value |
| :--- | :--- | :--- | :--- | :--- |
| **`zsh`** | `minimal+` | `apt` / `dnf` / `pacman` / `brew` | `zsh` | Core interactive shell with completion engine and programmable prompts. |
| **Oh My Zsh** | `minimal+` | Pinned Git Clone (`manifests/pins.env`) | `~/.oh-my-zsh` | Framework managing themes, helper functions, and plugins. |
| **`powerlevel10k`** | `minimal+` | Pinned Git Clone (`manifests/pins.env`) | `~/.oh-my-zsh/custom/themes/powerlevel10k` | Instant prompt compilation, git status, execution time, and status glyphs. |
| **`tmux`** | `minimal+` | `apt` / `dnf` / `pacman` / `brew` | `tmux` | Persistent multi-pane, multi-window terminal multiplexer. |
| **TPM** | `minimal+` | Pinned Git Clone (`manifests/pins.env`) | `~/.tmux/plugins/tpm` | Tmux Plugin Manager for plugin installation and lifecycle. |
| **`tmux-powerline`** | `minimal+` | Pinned Git Clone (`manifests/pins.env`) | `~/.tmux/plugins/tmux-powerline` | Segment-based Bash status bar configured with `modern-dark` theme. |
| **`fzf`** | `minimal+` | `apt` / `dnf` / `pacman` / `brew` | `fzf` | Interactive fuzzy filter for history, files, and directories. |
| **`psmisc` (`killall`)** | `minimal+` | `apt` / `dnf` / `pacman` *(Linux)* | `killall` / `pkill` | Process termination utility backing the `siktir` alias. |
| **`wtf`** | `minimal+` | Repo Script (`bin/wtf`) | `~/.local/bin/wtf` *(and `/usr/local/bin/wtf` when writable/`sudo`)* | Instant server context summary (IPs, user, host, OS, uptime, directory). |
| **`eza`** | `server+` | Gierens HTTPS Apt / Dnf / Pacman / Brew / Fallback | `eza` (`~/.local/bin/eza` fallback) | Modern `ls` replacement with icons, grouping, and Git status. |
| **`bat`** | `server+` | `apt` (`bat` + `~/.local/bin/bat` -> `batcat`) / `dnf` / `pacman` / `brew` / Fallback | `bat` / `batcat` | Syntax-highlighted file viewer for 200+ languages (native `cat` preserved). |
| **`fd`** | `server+` | `apt` (`fd-find` + `~/.local/bin/fd` -> `fdfind`) / `dnf` (`fd-find`) / `pacman` / `brew` / Fallback | `fd` / `fdfind` | Multi-threaded file search honoring `.gitignore`. |
| **`zoxide`** | `server+` | `apt` / `dnf` / `pacman` / `brew` / Fallback | `zoxide` (`~/.local/bin/zoxide` fallback) | Frecency-based directory jumper (`z` / `zi`). |
| **`btop`** | `server+` | `apt` / `dnf` / `pacman` / `brew` | `btop` | Resource monitor with CPU, RAM, disk, network, and mouse support. |
| **`htop`** | `server+` | `apt` / `dnf` / `pacman` / `brew` | `htop` | Classic interactive process viewer (independent from `btop`). |
| **`tealdeer` (`tldr`)** | `server+` | `apt` / `dnf` / `pacman` / `brew` / Fallback | `tldr` (`~/.local/bin/tldr` fallback) | Fast Rust client providing practical command examples. |
| **`lazygit`** | `server+` | `apt` / Fedora Copr (`atim/lazygit`) / `pacman` / `brew` / Fallback | `lazygit` (`~/.local/bin/lazygit` fallback) | Keyboard-driven terminal Git TUI. |
| **`glow`** | `server+` | Charm Apt / `dnf` / `pacman` / `brew` / Fallback | `glow` (`~/.local/bin/glow` fallback) | Terminal Markdown reader with styling and pager support. |
| **`fastfetch`** | `server+` | `apt` / `dnf` / `pacman` / `brew` / Fallback | `fastfetch` (`~/.local/bin/fastfetch` fallback) | Fast system hardware and OS summary tool. |
| **`cliamp`** | `full` | Verified GitHub Release (`bjarneo/cliamp`) | `~/.local/bin/cliamp` | Retro Winamp 2.x audio player with visualizers, 10-band EQ, and streaming support. |
| **Rust & Cargo (`rustup`)** | `server+` | Verified `rustup-init` binary (`manifests/pins.env`) | `~/.cargo/bin/{rustc,cargo,rustup}` | Minimal stable Rust toolchain installed without blind `curl \| sh` (`build-essential` on Debian, `gcc` on RHEL/Arch). |
| **`dufs`** | `server+` | Cargo (`cargo install --locked --version <PIN_DUFS_VERSION> dufs`) | `~/.cargo/bin/dufs` | Lightweight HTTP/WebDAV file server compiled from crates.io via Cargo. |
| **`dufs` Web UI (`index.html`)** | `server+` | Repo File ([`index.html`](index.html)) | `~/.config/dufs/assets/index.html` | Self-contained responsive web UI for `dufs` (`?json`, `?zip`, upload/delete/rename/mkdir, preview, search, auth, light/dark theme). |
| **`pay-respects`** | `server+` | Verified GitHub Release (`iffse/pay-respects`, `.tar.zst`) | `~/.local/bin/pay-respects` *(+ helper modules)* | Fast Rust command corrector (`f`, `Ctrl+X Ctrl+X`, `command_not_found_handler`). |
| **Nerd Fonts (`Iosevka` / `MesloLGS NF`)** | `full` | Pinned GitHub Release (`manifests/pins.env`) | `~/.local/share/fonts/NerdFonts` *(Linux)*<br>`~/Library/Fonts/NerdFonts` *(macOS)* | Unicode developer typography for Powerline glyphs and file/folder icons. |

---

## 🔌 3. Oh My Zsh Plugins & Custom Extensions

Active plugins are configured in [`dotfiles/zshrc`](dotfiles/zshrc) (deployed to `~/.zshrc`):

```zsh
plugins=(
  git
  sudo
  fzf-tab
  zsh-autosuggestions
  zsh-syntax-highlighting
)
```

### Detailed Plugin Breakdown:

1. **`git`** (Built-in Oh My Zsh):
   - Out-of-the-box aliases: `gst` (`git status`), `ga` (`git add`), `gcmsg` (`git commit -m`), `gp` (`git push`), `gl` (`git pull`), `gco` (`git checkout`).
2. **`sudo`** (Built-in Oh My Zsh):
   - Double-tapping **`Esc`** (`Esc` + `Esc`) inserts `sudo` at the beginning of your current command line or prefixes your last run command if the line is empty.
3. **`fzf-tab`** (Pinned Custom Plugin: `~/.oh-my-zsh/custom/plugins/fzf-tab`):
   - Intercepts default Zsh completion menus (`Tab`) and displays a searchable `fzf` floating menu.
   - Automatically renders directory previews with `eza` when completing `cd` or `z`.
4. **`zsh-autosuggestions`** (Pinned Custom Plugin: `~/.oh-my-zsh/custom/plugins/zsh-autosuggestions`):
   - Suggests commands based on your shell history in faint grey inline ghost text as you type.
   - Accepted with **`→` (Right Arrow)** or word-by-word with **`Alt + →`**.
5. **`zsh-syntax-highlighting`** (Pinned Custom Plugin: `~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting`):
   - Must be loaded last. Checks command validity live in your prompt: **green** for existing executables/aliases, **red** for syntax errors or nonexistent binaries.

---

## ⚙️ 4. Configuration Files & Implementation Details

### A. Optional External Terminal Emulators: Kitty & Ptyxis

> **Note:** Kitty and Ptyxis configurations shown below are **optional external terminal emulator setups** for desktop workstations and are **not** deployed by this repository's installer (`install.sh` / `05-deploy-dotfiles.sh`).

#### Kitty (`~/.config/kitty/kitty.conf` & `~/.config/kitty/colors.conf`)
Binds Kitty to the installed `Iosevka Nerd Font` for icon rendering alongside a dark palette (such as Catppuccin Mocha):
```conf
# Include Theme Colors (Catppuccin Mocha)
include colors.conf

# Fonts
font_family      Iosevka Nerd Font
bold_font        auto
italic_font      auto
bold_italic_font auto
font_size        12.0

# Window Appearance
window_padding_width 8
confirm_os_window_close 0

# Behavior
enable_audio_bell no
scrollback_lines 10000
cursor_shape beam
cursor_blink_interval -1
```

Optional theme files can be kept in `~/.config/kitty/themes/` (e.g. `catppuccin-mocha.conf`, `rose-pine.conf`, `tokyonight.conf`).

#### Ptyxis Palettes (`~/.local/share/org.gnome.Ptyxis/palettes/`)
Custom Ptyxis themes can be defined with `Primary=true` so they appear in the Appearance preferences selector (e.g. `catppuccin-mocha.palette`, `rose-pine.palette`, `tokyonight.palette`):

```ini
[Palette]
Name=Rose Pine
Primary=true
Foreground=#e0def4
Background=#191724
Cursor=#e0def4
```

---

### B. Shell Environment (`~/.zshrc`) & Custom Utilities (`wtf`, `siktir`)

The deployed `~/.zshrc` (from [`dotfiles/zshrc`](dotfiles/zshrc)) contains:

1. **Instant Prompt Bootstrap**:
   ```zsh
   if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
     source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
   fi
   ```
2. **Optimized History & Ergonomics**:
   - Stores up to 50,000 commands (`HISTSIZE=50000`, `SAVEHIST=50000`).
   - `SHARE_HISTORY`: Live sharing of history across concurrent terminal tabs.
   - `HIST_IGNORE_ALL_DUPS`: Deduplicates history to prevent clutter.
   - `AUTO_CD`: Allows moving into directories by typing their path directly.
3. **Binary Harmonization & FZF Rich Previews**:
   - Debian/Ubuntu binary names (`batcat` -> `bat`, `fdfind` -> `fd`) are harmonized via symlinks in `~/.local/bin` and fallback shell aliases.
   - Configures `fd` / `fdfind` as the backend search utility for `fzf`.
   - Configures `FZF_CTRL_T_OPTS` to preview files using `bat`/`batcat` and directories using `eza`, and `FZF_ALT_C_OPTS` to show directory trees with `eza`.
4. **Aliased Tool Stack**:
   - `ls`: `eza --icons --group-directories-first`
   - `l`: `eza -lh --icons --group-directories-first`
   - `ll`: `eza -lah --icons --git --group-directories-first`
   - `la`: `eza -a --icons --group-directories-first`
   - `lt`: `eza --tree --level=2 --icons`
   - `ltree`: `eza --tree --level=3 --icons`
   - `cat`: native standard system `cat` (preserved without alias)
   - `bat` / `b`: `bat` (or `batcat` on Debian/Ubuntu)
   - `htop`: standalone `htop` (not aliased to `btop`)
   - `btop`: modern resource monitor (independent from `htop`)
   - `lg`: `lazygit`
   - `sik`: `clear` (fast terminal screen clear; native `clear` remains active)
5. **`siktir` Process Terminator Alias**:
   - Defined in `~/.zshrc` using `killall` when available, falling back to `pkill` if `killall` is absent (with corresponding Zsh completion `compdef _killall siktir` / `compdef _pkill siktir`). If neither `killall` nor `pkill` is installed on the host, no alias is defined.
6. **`wtf` Server Context Utility (`bin/wtf`)**:
   - Installed from [`bin/wtf`](bin/wtf) into `~/.local/bin/wtf` (and `/usr/local/bin/wtf` when writable or `sudo` is available).
   - Prints internal IP (`hostname -I`, `ip route`, or `ipconfig`), working directory, date/time, user/UID, FQDN hostname, public IP (HTTPS check via `checkip.amazonaws.com` / `api.ipify.org`, skipped when `WTF_OFFLINE=1`), OS name (`/etc/os-release` or `sw_vers` on macOS), and uptime.
7. **Rust/Cargo, `dufs`, and Custom Web UI (`scripts/07-rust-dufs.sh`)**:
   - Enabled in `server` and `full` profiles (`INSTALL_RUST_DUFS=1`).
   - Adds C compiler build dependencies needed by `dufs` (`ring` crate): `build-essential` on Debian/Ubuntu, `gcc` on RHEL/Fedora/AlmaLinux/Rocky/Arch, and Xcode Command Line Tools (`clang`/`cc`) on macOS.
   - Downloads the pinned `rustup-init` binary (`PIN_RUSTUP_VERSION` in [`manifests/pins.env`](manifests/pins.env)), verifies its SHA256 checksum, and installs the `minimal` `stable` toolchain with `--no-modify-path` (`${CARGO_HOME:-$HOME/.cargo}/bin` is added to `PATH` by both `scripts/lib.sh` and `dotfiles/zshrc`).
   - Compiles and installs pinned `dufs` with `cargo install --locked --version "$PIN_DUFS_VERSION" dufs`.
   - Deploys the repository root [`index.html`](index.html) to `${XDG_CONFIG_HOME:-$HOME/.config}/dufs/assets/index.html` using `deploy_file` (idempotent `cmp -s` check with `*.bak.<timestamp>` backups when modified).
   - Exposes the `dufs-ui` shell function in `~/.zshrc` (leaves native `dufs` untouched):
     ```bash
     dufs-ui -A -p 5000                # Serve current directory with upload/delete/search/zip UI
     dufs-ui -a admin:secret@/:rw .    # Enable auth with read/write access
     dufs --assets ~/.config/dufs/assets -p 5000  # Equivalent direct invocation
     ```
8. **`pay-respects` Command Correction (`scripts/03-tools-fallback.sh` + `dotfiles/zshrc`)**:
   - Enabled in `server` and `full` profiles (requires `zstd` for `.tar.zst` extraction; installed by `01-packages-*.sh`).
   - Downloads the pinned, SHA256-verified `pay-respects` release (`PIN_PAY_RESPECTS_VERSION` in [`manifests/pins.env`](manifests/pins.env)) for Linux/macOS (`x86_64`/`aarch64`), extracts it with `zstd -dc | tar -xf -`, and installs `pay-respects` along with its `_pay-respects-module-100-runtime-rules` and `_pay-respects-fallback-100-request-ai` helpers into `~/.local/bin/`.
   - Initialized in `~/.zshrc` via `eval "$(pay-respects zsh --alias)"` (default alias `f`, inline `Ctrl+X Ctrl+X`, and `command_not_found_handler`). Replaces unmaintained `thefuck`, which crashes on Python 3.12–3.14 due to removed `distutils` and `imp` modules.

---

### C. Prompt Theme (`~/.p10k.zsh`)

Powerlevel10k configuration ([`dotfiles/p10k.zsh`](dotfiles/p10k.zsh)) defines prompt segments:
- **Left prompt**: OS logo, current working directory, Git status (branch, dirty state, ahead/behind counters).
- **Right prompt**: Command exit status (colored return codes), execution time for slow commands, background job indicators.
- **Customization command**: Reconfigure prompt layout, colors, or icons at any time with:
  ```bash
  p10k configure
  ```

---

## 🛠️ 5. Maintenance, Updates & Troubleshooting

### Updating Installed Tools

Update native packages with your OS package manager:

```bash
# Debian / Ubuntu
sudo apt-get update && sudo apt-get upgrade -y

# Fedora / RHEL / AlmaLinux / Rocky Linux / CentOS
sudo dnf upgrade -y

# Arch Linux
sudo pacman -Syu

# macOS (Homebrew)
brew update && brew upgrade
```

Update user-space frameworks, caches, and standalone tools:

```bash
# Update Oh My Zsh core
omz update

# Update tealdeer tldr cache
tldr --update

# Update git-cloned plugins and themes (or check out newer pins)
git -C ~/.oh-my-zsh/custom/themes/powerlevel10k pull
git -C ~/.oh-my-zsh/custom/plugins/fzf-tab pull
git -C ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions pull
git -C ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting pull

# Update cliamp (if installed via full profile)
cliamp upgrade

# Update Rust toolchain and rebuild dufs (if installed via server/full profile)
rustup update
cargo install --locked dufs
```

### Backups & Rollback

When `scripts/05-deploy-dotfiles.sh`, `scripts/06-tmux-powerline.sh`, or `scripts/07-rust-dufs.sh` deploys a file (`~/.zshrc`, `~/.p10k.zsh`, `~/.tmux.conf`, `~/.config/tmux-powerline/config.sh`, `~/.config/tmux-powerline/themes/modern-dark.sh`, or `~/.config/dufs/assets/index.html`), it compares the source and destination with `cmp -s`:
- If the destination file is **identical**, it is left untouched and **no** backup is created.
- If the destination file **differs**, a timestamped backup is created using the `*.bak.<timestamp>` convention (for example, `~/.zshrc.bak.20261225_120000`).

To revert a modified configuration manually from a timestamped backup:

```bash
ls -la ~/.zshrc.bak.*
cp ~/.zshrc.bak.<timestamp> ~/.zshrc && source ~/.zshrc
```
