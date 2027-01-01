# 🚀 Universal Standalone CLI Environment

A complete, production-ready, one-click command-line environment engineered for instant deployment across servers, virtual machines, containers, and local developer workstations.

---

## 🌟 Philosophy & Overview

When managing multiple remote servers or setting up a fresh workstation, manual terminal configuration is slow, repetitive, and inconsistent. This environment packages a modern, high-performance terminal stack into an automated, profile-driven installer:

1. **One-Click Turnkey Setup**: Run `./install.sh` to detect your OS and architecture, install packages, clone pinned plugins, deploy dotfiles, configure `tmux-powerline`, and run health verification.
2. **Multi-OS & Multi-Arch Compatibility**:
   - **Debian / Ubuntu** (`apt-get` — Debian, Ubuntu, Linux Mint, Pop!_OS, Raspbian)
   - **Red Hat / Fedora** (`dnf`/`yum` — RHEL, Fedora, AlmaLinux, Rocky Linux, CentOS, Oracle Linux)
   - **Arch Linux** (`pacman` — Arch, Manjaro, EndeavourOS)
   - **macOS** (`brew` via Homebrew)
   - **Architectures**: `x86_64` (`amd64`) and `aarch64` (`arm64`) with pinned, SHA256-verified standalone binary fallbacks (unsupported architectures fail explicitly rather than falling back to `x86_64`).
3. **Composable Base Profiles & Safe Previews**: Choose `--profile minimal|server|full` (default: `full`) and preview any run with `--dry-run` before modifying system state or `$HOME`.
4. **Reproducibility & Download Integrity**: Upstream repositories, plugins, TPM, Nerd Fonts, and fallback release binaries are pinned in [`manifests/pins.env`](manifests/pins.env) with SHA256 verification and `https://` apt sources (avoiding blind `curl | sh` installers).
5. **Ergonomic Safety & Idempotent Backups**:
   - `cat` remains the native UNIX `cat` (not forcibly aliased); syntax-highlighted viewing is available via `bat` or `b`.
   - `htop` and `btop` operate as independent standalone utilities.
   - Modified configuration files are backed up to `*.bak.<timestamp>`, and identical re-runs skip redundant backups via `cmp -s`.

---

## 🧩 Installation Profiles

Package lists and optional components are defined in [`manifests/profiles/`](manifests/profiles/):

| Profile | Manifest | Included Components |
| :--- | :--- | :--- |
| **`minimal`** | [`manifests/profiles/minimal.env`](manifests/profiles/minimal.env) | Core shell stack (`zsh`, `tmux`, `bc`, `git`, `curl`, `wget`, `tar`, `unzip`, `ca-certificates`, `fzf`, `psmisc`), `wtf` (`bin/wtf`), Oh My Zsh + Powerlevel10k + plugins, dotfiles, and TPM + `tmux-powerline`. |
| **`server`** | [`manifests/profiles/server.env`](manifests/profiles/server.env) | Everything in `minimal`, plus headless CLI tools (`htop`, `eza`, `bat`, `fd`, `zoxide`, `btop`, `tealdeer`, `lazygit`, `glow`, `fastfetch`, `zstd`), Rust/Cargo (`rustup`), `dufs` + custom `index.html` web UI, and `pay-respects` (Rust command corrector). |
| **`full`** *(default)* | [`manifests/profiles/full.env`](manifests/profiles/full.env) | Everything in `server`, plus `xz`, `fontconfig`, Nerd Fonts (`Iosevka Nerd Font` with `MesloLGS NF` fallback), and `cliamp` (`~/.local/bin/cliamp`). |

---

## 📦 What You Get Out of the Box

| Category | Component / Tool | Command | Source / Location | Purpose & Out-of-the-Box Value |
| :--- | :--- | :--- | :--- | :--- |
| **Shell & Prompt** | **Zsh** | `zsh` | Distro / Brew Package | Modern interactive shell with advanced completion and programmability (`minimal+`). |
| **Shell & Prompt** | **Oh My Zsh** | — | `~/.oh-my-zsh` | Framework managing plugins, keybindings, and themes (pinned clone, `minimal+`). |
| **Shell & Prompt** | **Powerlevel10k** | `p10k` | OMZ Custom Theme | Fast, cached prompt displaying Git status, execution time, and exit codes (`minimal+`). |
| **Shell Plugins** | **`fzf-tab`** | `Tab` | OMZ Custom Plugin | Replaces static tab menus with interactive floating fuzzy-search popups (`minimal+`). |
| **Shell Plugins** | **`zsh-autosuggestions`** | `→` | OMZ Custom Plugin | Fish-like command history ghost suggestions as you type (`minimal+`). |
| **Shell Plugins** | **`zsh-syntax-highlighting`** | — | OMZ Custom Plugin | Real-time command syntax verification (green = valid, red = error) (`minimal+`). |
| **Shell Plugins** | **`sudo` plugin** | `Esc` `Esc` | OMZ Plugin | Double-tap escape to prefix current or previous command with `sudo` (`minimal+`). |
| **Multiplexer** | **Tmux** | `tmux` | Distro / Brew Package | Persistent terminal sessions with multi-pane and multi-window workspace tiling (`minimal+`). |
| **Multiplexer** | **TPM** | — | `~/.tmux/plugins/tpm` | Tmux Plugin Manager handling automatic plugin lifecycle and loading (`minimal+`). |
| **Multiplexer** | **tmux-powerline** | — | `~/.tmux/plugins/tmux-powerline` | Segment-based status bar powered by custom `modern-dark` theme (`minimal+`). |
| **Modern CLI** | **`fzf`** | `Ctrl+R`, `Ctrl+T` | Distro / Brew Package | Interactive fuzzy finder with live `bat` syntax and `eza` tree previews (`minimal+`). |
| **Modern CLI** | **`eza`** | `ls`, `ll`, `lt` | Distro / Brew / Fallback | Fast `ls` replacement with filetype icons, git indicators, and tree listings (`server+`). |
| **Modern CLI** | **`bat`** | `bat`, `b` | Distro / Brew / Fallback | Syntax-highlighting viewer for 200+ languages; native `cat` is preserved (`server+`). |
| **Modern CLI** | **`fd`** | `fd` | Distro / Brew / Fallback | Fast multithreaded file search honoring `.gitignore` rules (`server+`). |
| **Modern CLI** | **`zoxide`** | `z`, `zi` | Distro / Brew / Fallback | Smarter `cd` command that learns directories by frecency (`server+`). |
| **System Monitors** | **`btop`** | `btop` | Distro / Brew Package | Graphical resource monitor with CPU, RAM, disk, network, and mouse support (`server+`). |
| **System Monitors** | **`htop`** | `htop` | Distro / Brew Package | Classic ncurses interactive process viewer, independent from `btop` (`server+`). |
| **System Monitors** | **`fastfetch`** | `fastfetch` | Distro / Brew / Fallback | High-performance system hardware and OS information dashboard (`server+`). |
| **Productivity** | **`lazygit`** | `lazygit`, `lg` | Distro / Copr / Brew / Fallback | Interactive keyboard-driven Git staging, diffing, branching, and pushing (`server+`). |
| **Productivity** | **`glow`** | `glow` | Distro / Charm / Brew / Fallback | Terminal Markdown reader with typography, syntax formatting, and pager (`server+`). |
| **Productivity** | **`tealdeer`** | `tldr` | Distro / Brew / Fallback | Blazing-fast Rust client providing instant copy-pasteable command examples (`server+`). |
| **Productivity** | **`cliamp`** | `cliamp` | Verified GitHub Release | Retro Winamp 2.x audio player with 10-band EQ and visualizers (`full`). |
| **Toolchain & Web** | **Rust & Cargo** | `rustc`, `cargo`, `rustup` | Verified `rustup-init` -> `~/.cargo/bin` | Minimal stable Rust toolchain pinned via `rustup` SHA256 (`server+`). |
| **Toolchain & Web** | **`dufs`** | `dufs`, `dufs-ui` | `cargo install --locked` -> `~/.cargo/bin/dufs` | Lightweight HTTP/WebDAV file server compiled via Cargo (`server+`). |
| **Toolchain & Web** | **`dufs` Web UI** | — | [`index.html`](index.html) -> `~/.config/dufs/assets/index.html` | Single-file responsive web UI (upload, download, preview, search, auth, dark mode) (`server+`). |
| **Productivity** | **`pay-respects`** | `f`, `pay-respects` | Verified GitHub Release -> `~/.local/bin/pay-respects` | Fast Rust command corrector (replaces unmaintained `thefuck`) with inline `Ctrl+X Ctrl+X` (`server+`). |
| **Custom Utils** | **`wtf`** | `wtf` | [`bin/wtf`](bin/wtf) -> `~/.local/bin/wtf` | Instant server context: Internal/Public IP, user, host, OS, uptime, directory (`minimal+`). |
| **Custom Utils** | **`siktir`** | `siktir <proc>` | Shell Alias + Compdef | Process terminator aliasing `killall` or `pkill` when available (`minimal+`). |
| **Typography** | **Iosevka Nerd Font** | — | `~/.local/share/fonts/NerdFonts/` *(Linux)*<br>`~/Library/Fonts/NerdFonts/` *(macOS)* | Unicode developer typography with full Powerline glyphs and file icons (`full`, with `MesloLGS NF` fallback). |

---

## ⚡ Quick Start & Installation

### Option 1: Universal Auto-Detecting Installer (Recommended)
Supports Debian/Ubuntu (`apt-get`), RHEL/Fedora/AlmaLinux/Rocky/CentOS (`dnf`/`yum`), Arch Linux (`pacman`), and macOS (`brew`):

```bash
# Default full installation (all tools, Nerd Fonts, and cliamp)
./install.sh

# Select a specific profile
./install.sh --profile minimal
./install.sh --profile server
./install.sh --profile full

# Preview every step without modifying system packages or $HOME
./install.sh --dry-run --profile full
```

### Option 2: Distro-Specific Installers
Dedicated wrappers for Debian/Ubuntu and Red Hat/Fedora also accept `--profile` and `--dry-run`:

```bash
# For Debian, Ubuntu, Linux Mint, Pop!_OS (.deb / apt-get):
./install-debian.sh --profile server

# For AlmaLinux, Fedora, RHEL, Rocky, CentOS (.rpm / dnf / yum):
./install-redhat.sh --profile full
```

### Option 3: Desktop Ghostty Terminal Installer (Separate from Server Setup)
For desktop workstations (not headless servers), a standalone installer installs **Ghostty**, **`chafa`**, and **`yazi`**, deploys the TokyoNight config (with `ssh-env,ssh-terminfo` enabled so remote SSH sessions render/type cleanly) & Neovide-style cursor smear/tilt/glide shader (`dotfiles/ghostty/`), optionally deploys the Niri `opacity-1-solid.kdl` rule (when `~/.config/niri` exists), and applies the Powerlevel10k `STATUS_OK` contrast fix to `~/.p10k.zsh`:

```bash
# Preview changes without modifying system packages or $HOME
./install-ghostty.sh --dry-run

# Install packages and deploy Ghostty configs
./install-ghostty.sh

# Deploy/update configs only (skip package installation)
./install-ghostty.sh --skip-packages
```

#### Cursor Animation Shader (`dotfiles/ghostty/shaders/cursor_smear.glsl`)
Ghostty does not ship native cursor-glide settings, so `cursor_smear.glsl` combines three effects using Ghostty's GLSL shader uniforms (`iCurrentCursor`, `iPreviousCursor`, `iBackgroundColor`, `iCurrentCursorColor`):
- **Trail smear:** TokyoNight Blue (`#7aa2f7`) → Purple (`#bb9af7`) gradient fading behind the moving cursor.
- **Dynamic tilt/skew:** Slants forward like `/` when typing right, `\` when moving left, and settles upright via `easeOutCubic`.
- **Smooth glide interpolation:** Interpolates the cursor smoothly between old and new positions (fast for single-character typing, smoother for line jumps such as `\` + Enter).

| Constant | Default | Purpose |
| --- | --- | --- |
| `DURATION` | `0.40` | Trail fade duration (seconds) |
| `SKEW_DURATION` | `0.30` | Tilt/skew settle duration (seconds) |
| `MAX_SKEW` | `0.35` | Max horizontal slant ratio of cursor height (~19°) |
| `GLIDE_DURATION_MIN` | `0.08` | Glide duration for single-character moves (seconds) |
| `GLIDE_DURATION_MAX` | `0.18` | Glide duration for line jumps / long moves (seconds) |

After editing `~/.config/ghostty/shaders/cursor_smear.glsl`, press **`Ctrl+Shift+,`** inside Ghostty to hot-reload.

### Option 4: Deploying on a Remote Server via User-Created Tarball
The repository does not bundle a pre-built archive. To ship a clean copy from your local checkout to a remote host:

```bash
tar --exclude=.git -czf cli-environment.tar.gz -C .. my-cli-enviroment
scp cli-environment.tar.gz user@remote-server:/tmp/
ssh user@remote-server
mkdir -p ~/CLI && tar -xzf /tmp/cli-environment.tar.gz -C ~/CLI --strip-components=1
cd ~/CLI && ./install.sh --profile server
```

---

## ⚙️ Out-of-the-Box Configuration Files

All configuration files are versioned in [`dotfiles/`](dotfiles/) and deployed to user paths with idempotent `cmp -s` checks and `*.bak.<timestamp>` backups when existing files differ:

| Configuration File | Installed Location | Key Settings & Customizations |
| :--- | :--- | :--- |
| **Zsh Config** | `~/.zshrc` | 50k command history, instant prompt, rich fzf previews, ergonomic aliases, `siktir` (`killall`/`pkill`), `dufs-ui`, and `pay-respects` (`f`). |
| **Powerlevel10k** | `~/.p10k.zsh` | Lean/Rainbow multi-segment prompt with Git status, exit codes, and execution timers (optional TokyoNight `STATUS_OK` contrast patch via `install-ghostty.sh`). |
| **Tmux Config** | `~/.tmux.conf` | 256-color support, mouse enabled, 1-based indexing, vim pane navigation, TPM hooks. |
| **tmux-powerline** | `~/.config/tmux-powerline/config.sh` | Single-line status, centered window list, developer dark theme, 60/90 status lengths. |
| **Dark Theme** | `~/.config/tmux-powerline/themes/modern-dark.sh` | Custom slate/cyan 256-color theme with session, host, git, load, date, and time. |
| **dufs Web UI** | `~/.config/dufs/assets/index.html` | Deployed from [`index.html`](index.html) (light/dark-aware custom checkboxes, upload/download/preview/search/auth); served by `dufs-ui`. |
| **Local Binaries** | `~/.local/bin/`, `~/.cargo/bin/` | `wtf`, `pay-respects` (+ helpers), standalone fallbacks when needed, and Rust/Cargo binaries (`rustc`, `cargo`, `rustup`, `dufs`). |

---

## ⌨️ Essential Out-of-the-Box Shortcuts & Commands

### 🔍 1. Interactive Navigation & Search
- **`Ctrl + R`**: Interactive fuzzy command history search with instant execution or tab editing.
- **`Ctrl + T`**: Interactive file picker with live `bat` syntax-highlighted preview (or `eza` tree preview for directories).
- **`Alt + C`**: Interactive subdirectory browser with live directory tree preview; jumps directly on selection.
- **`Tab`**: Floating `fzf-tab` popup completion menu for commands, options, and file paths.
- **`<folder_name>` + `Enter`**: Automatically changes directory into any path (`AUTO_CD`) without typing `cd`.
- **`z <query>`**: Instantly jumps to matching visited directories based on frecency (e.g. `z down` -> `~/Downloads`).
- **`zi`**: Interactive `fzf` directory switcher sorted by frecency score.

### 📁 2. Modern Directory & File Listings
- **`ls`**: `eza --icons --group-directories-first` (colorized listing with Nerd Font icons).
- **`l`**: Detailed list format with human-readable permissions and sizes.
- **`ll`**: Detailed list with hidden dotfiles and Git modification indicators.
- **`la`**: Compact list including all hidden files.
- **`lt`**: 2-level hierarchical directory tree with icons.
- **`ltree`**: 3-level deep hierarchical directory tree with icons.

### 📄 3. File Viewing & Markdown
- **`cat <file>`**: Native, untouched UNIX `cat` (prints raw file contents cleanly).
- **`bat <file>`** / **`b <file>`**: Syntax-highlighted code viewer with line numbers and Git modification markers.
- **`glow <file.md>`**: Renders formatted Markdown files directly inside your terminal with automatic paging.
- **`glow`**: Opens an interactive TUI browser of all Markdown files in the current folder.

### 🖥️ 4. System Monitoring & Utilities
- **`wtf`**: Instant server context report (Internal IP, Public IP, directory, user, hostname, OS release, uptime; supports `WTF_OFFLINE=1` to skip external IP lookup).
- **`btop`**: Modern resource monitor with real-time graphs for CPU, memory, disks, network, and full mouse support.
- **`htop`**: Classic interactive process viewer (runs independently from `btop`).
- **`siktir <process>`**: Terminates running process instances (`killall` when available, or `pkill` fallback; omitted if neither is installed).
- **`sik`**: Fast screen clear (alias for `clear`).
- **`tldr <command>`**: Practical copy-pasteable cheat sheet for any command (e.g. `tldr tar`, `tldr git`).
- **`fastfetch`**: Fast hardware, kernel, and OS summary graphic.
- **`cliamp`**: Retro terminal audio workstation and visualizer (`full` profile).
- **`dufs-ui [flags] [path]`**: Starts `dufs` with the custom web UI at `~/.config/dufs/assets/index.html` (e.g., `dufs-ui -A -p 5000` for full upload/delete/search/zip access, or `dufs-ui -a user:pass@/:rw` for authentication; native `dufs` remains untouched).
- **`f`**: Corrects your previous mistyped command via `pay-respects` (also supports inline `Ctrl+X Ctrl+X` and `command_not_found_handler`).

### 🖥️ 5. Desktop Extras (`install-ghostty.sh`)
- **`ghostty`**: GPU-accelerated terminal with TokyoNight theme, Neovide-style cursor smear + tilt/skew + smooth glide shader (`cursor_smear.glsl`), and `ssh-env,ssh-terminfo` enabled for clean SSH sessions (`Ctrl+Shift+,` hot-reloads config).
- **`yazi`**: Terminal file manager with live full-resolution image previews via Kitty Graphics Protocol.
- **`chafa <image|gif>`**: Inline image and animated GIF viewer in Ghostty.
- **`xdg-open .`** *(Linux)* / **`open .`** *(macOS)*: Opens the current directory in the system GUI file manager.

### 🪟 6. Tmux & tmux-powerline
- **Prefix Key**: **`Ctrl + b`**
- **`Prefix + |`**: Split window horizontally (side-by-side, retaining current path).
- **`Prefix + -`**: Split window vertically (top-and-bottom, retaining current path).
- **`Prefix + h` / `j` / `k` / `l`**: Vim-style pane switching (Left, Down, Up, Right).
- **`Prefix + c`**: Create new window tab.
- **`Prefix + 1..9`**: Jump directly to window index `1` to `9`.
- **`Prefix + z`**: Toggle active pane zoom (fullscreen toggle).
- **`Prefix + r`**: Instantly reload `~/.tmux.conf` and re-render powerline status bar.
- **`Prefix + d`**: Detach session (keeps all background jobs running).

---

## 🏗️ Architecture & Pipeline Walkthrough

```text
my-cli-enviroment/
├── install.sh                      # Universal master entrypoint (--profile, --dry-run)
├── install-debian.sh               # Dedicated Debian/Ubuntu installer (--profile, --dry-run)
├── install-redhat.sh               # Dedicated Red Hat/Fedora installer (--profile, --dry-run)
├── install-ghostty.sh              # Standalone desktop Ghostty installer (--dry-run, --skip-packages)
├── index.html                      # Custom single-file web UI for dufs file server
├── bin/
│   └── wtf                         # Canonical server context & system state utility
├── manifests/
│   ├── pins.env                    # Pinned git refs, tool versions & SHA256 checksums
│   └── profiles/
│       ├── minimal.env             # Minimal base profile manifest
│       ├── server.env              # Headless server profile manifest
│       └── full.env                # Full profile manifest (tools, Nerd Fonts, cliamp)
├── dotfiles/                       # Portable configuration files
│   ├── zshrc                       # Core interactive shell dotfile
│   ├── p10k.zsh                    # Powerlevel10k prompt configuration
│   ├── tmux.conf                   # Tmux & TPM configuration
│   ├── tmux-powerline/             # tmux-powerline config.sh & modern-dark theme
│   └── ghostty/                    # Desktop Ghostty config, cursor_smear.glsl & Niri opacity rule
├── scripts/
│   ├── lib.sh                      # Shared logging, CLI parsing, sudo/proxy, SHA256 & deploy helpers
│   ├── 00-detect-os.sh             # Detects OS, family, package manager, arch & sudo context
│   ├── 01-packages-debian.sh       # Apt repository setup (HTTPS) and deb package installation
│   ├── 01-packages-redhat.sh       # Dnf/Yum/EPEL/Copr repository setup and rpm package installation
│   ├── 01-packages-arch.sh         # Arch Linux pacman package installation
│   ├── 01-packages-macos.sh        # macOS Homebrew formula installation
│   ├── 02-omz-plugins.sh           # Pinned Oh My Zsh, Powerlevel10k & plugin cloning
│   ├── 03-tools-fallback.sh        # Pinned, SHA256-verified standalone binary fallbacks & wtf install
│   ├── 04-fonts.sh                 # Downloads and verifies Nerd Fonts (full profile)
│   ├── 05-deploy-dotfiles.sh       # Idempotently deploys dotfiles to $HOME with *.bak.<timestamp>
│   ├── 06-tmux-powerline.sh        # Bootstraps pinned TPM, tmux-powerline & modern-dark theme
│   └── 07-rust-dufs.sh             # Installs verified rustup/Cargo, pinned dufs & deploys index.html
├── tests/
│   ├── verify.sh                   # Profile-aware end-to-end verification suite
│   └── test-unit.sh                # Unit & contract test suite (--dry-run, idempotency, wtf, arch)
├── .shellcheckrc                   # ShellCheck configuration
├── .editorconfig                   # Formatting rules for shfmt & editors
├── .github/workflows/ci.yml        # GitHub Actions lint, unit & multi-distro container E2E CI
├── README.md                       # Master documentation
├── shortcuts.md                    # Comprehensive keyboard shortcuts & command guide
├── packages-and-implementation.md  # Multi-OS package inventory & implementation details
├── tmux-powerline.md               # Dedicated tmux-powerline administration guide
└── cliamp.md                       # Dedicated retro terminal audio player guide
```

---

## 🔍 Health & Verification Suite

The repository includes an automated, profile-aware verification suite ([`tests/verify.sh`](tests/verify.sh)) plus a unit/contract test suite ([`tests/test-unit.sh`](tests/test-unit.sh)):

```bash
# Verify active installed profile (or pass --profile minimal|server|full explicitly)
./tests/verify.sh
./tests/verify.sh --profile full

# Run offline unit & contract tests
bash tests/test-unit.sh
```

**What `tests/verify.sh` verifies:**
1. **Profile-Aware Core Binaries**:
   - Always (`minimal`, `server`, `full`): `zsh`, `tmux`, `bc`, `fzf`, `wtf`, and at least one process terminator (`killall` or `pkill`).
   - `server` & `full`: adds `eza`, `bat` (or `batcat`), `fd` (or `fdfind`), `zoxide`, `btop`, `htop`, `glow`, `tldr` (or `tealdeer`), `lazygit`, `fastfetch`, `pay-respects` (with runtime `pay-respects --version` smoke check), `rustc`, `cargo`, `dufs`, and `~/.config/dufs/assets/index.html`.
   - `full`: adds `cliamp` and Nerd Font verification (`fc-list` match or font files in `~/.local/share/fonts/NerdFonts` / `~/Library/Fonts/NerdFonts`).
2. **`wtf` Utility Check**: Verifies `wtf` is on `PATH`, passes `bash -n`, and exits `0` under `WTF_OFFLINE=1 wtf`.
3. **Frameworks & Themes**: Validates Oh My Zsh, Powerlevel10k, and custom plugin directories.
4. **Dotfiles**: Confirms deployment of `.zshrc`, `.p10k.zsh`, `.tmux.conf`, `config.sh`, and `modern-dark.sh`.
5. **Tmux & TPM**: Checks TPM root, `tmux-powerline` plugin, entrypoints, status line rendering, and live tmux server wiring.
6. **Syntax & Ergonomics**: Confirms `zsh -n ~/.zshrc` and tmux config validation pass, native `cat` is preserved, `htop` is independent of `btop`, and `siktir` aliases `killall` or `pkill` when either binary is present.

---

## 📚 Detailed Component Guides

For specialized documentation on specific subsystems, refer to:
* **[shortcuts.md](shortcuts.md)**: Full keyboard shortcut reference, keymaps, and practical examples.
* **[packages-and-implementation.md](packages-and-implementation.md)**: Multi-OS package inventory, shell details, optional external terminal color configurations (Kitty & Ptyxis), and maintenance commands.
* **[tmux-powerline.md](tmux-powerline.md)**: Detailed tmux-powerline administration, theme layout, diagnostic tool (`doctor.sh`), and segment customization.
* **[cliamp.md](cliamp.md)**: Winamp 2.x retro audio player usage, equalizer configuration, and streaming provider setup.
