# 🚀 Universal Standalone CLI Environment

A complete, production-ready, one-click command-line environment engineered for instant deployment across servers, virtual machines, containers, and local developer workstations.

---

## 🌟 Philosophy & Overview

When managing multiple remote servers or setting up a fresh workstation, manual terminal configuration is slow, repetitive, and inconsistent. This environment packages a modern, high-performance terminal stack into an automated, zero-configuration installer:

1. **One-Click Turnkey Setup**: Run a single script (`./install.sh`) and get a fully configured shell, terminal multiplexer, fuzzy search, prompt, and modern CLI tools out of the box.
2. **Universal Compatibility**: Native package installation for both **Red Hat / Fedora / AlmaLinux / CentOS** (`dnf`/`yum`) and **Debian / Ubuntu** (`apt`), with automated standalone binary fallbacks for unprivileged or minimal environments.
3. **Ergonomic Safety & Respect for Standards**:
   - `cat` remains the native UNIX `cat` (not forcibly aliased); syntax-highlighted viewing is available via `bat` or `b`.
   - `htop` and `btop` operate as independent standalone utilities.
   - Clean backups (`*.bak.<timestamp>`) are created before any existing configuration is modified.
4. **Rich Information Visibility**: Powerlevel10k instant-prompt, Powerline status bars in tmux, live syntax highlighting, directory icons, and git state previews.

---

## 📦 What You Get Out of the Box

| Category | Component / Tool | Command | Source / Location | Purpose & Out-of-the-Box Value |
| :--- | :--- | :--- | :--- | :--- |
| **Shell & Prompt** | **Zsh** | `zsh` | Distro Package | Modern interactive shell with advanced completion and programmability. |
| **Shell & Prompt** | **Oh My Zsh** | — | `~/.oh-my-zsh` | Framework managing plugins, keybindings, and themes. |
| **Shell & Prompt** | **Powerlevel10k** | `p10k` | OMZ Custom Theme | Fast, cached prompt displaying Git status, execution time, and exit codes. |
| **Shell Plugins** | **`fzf-tab`** | `Tab` | OMZ Custom Plugin | Replaces static tab menus with interactive floating fuzzy-search popups. |
| **Shell Plugins** | **`zsh-autosuggestions`**| `→` | OMZ Custom Plugin | Fish-like command history ghost suggestions as you type. |
| **Shell Plugins** | **`zsh-syntax-highlighting`**| — | OMZ Custom Plugin | Real-time command syntax verification (green = valid, red = error). |
| **Shell Plugins** | **`sudo` plugin** | `Esc` `Esc` | OMZ Plugin | Double-tap escape to prefix current or previous command with `sudo`. |
| **Multiplexer** | **Tmux** | `tmux` | Distro Package | Persistent terminal sessions with multi-pane and multi-window workspace tiling. |
| **Multiplexer** | **TPM** | — | `~/.tmux/plugins/tpm` | Tmux Plugin Manager handling automatic plugin lifecycle and loading. |
| **Multiplexer** | **tmux-powerline** | — | `~/.tmux/plugins/tmux-powerline` | Segment-based status bar powered by custom `modern-dark` theme. |
| **Modern CLI** | **`eza`** | `ls`, `ll`, `lt` | Distro / Fallback | Fast `ls` replacement with filetype icons, git indicators, and tree listings. |
| **Modern CLI** | **`bat`** | `bat`, `b` | Distro / Fallback | Syntax-highlighting viewer for 200+ languages (native `cat` is preserved). |
| **Modern CLI** | **`fzf`** | `Ctrl+R`, `Ctrl+T` | Distro Package | Interactive fuzzy finder with live `bat` syntax and `eza` tree previews. |
| **Modern CLI** | **`fd`** | `fd` | Distro Package | Fast multithreaded file search honoring `.gitignore` rules. |
| **Modern CLI** | **`zoxide`** | `z`, `zi` | Distro / Fallback | Smarter `cd` command that learns directories by frecency (frequency + recency). |
| **System Monitors**| **`btop`** | `btop` | Distro Package | Graphical resource monitor with CPU, RAM, disk, network, and mouse support. |
| **System Monitors**| **`htop`** | `htop` | Distro Package | Classic ncurses interactive process viewer (independent from `btop`). |
| **System Monitors**| **`fastfetch`** | `fastfetch` | Distro Package | High-performance system hardware and OS information dashboard. |
| **Productivity** | **`lazygit`** | `lazygit`, `lg` | Copr / Fallback | Interactive keyboard-driven Git staging, diffing, branching, and pushing. |
| **Productivity** | **`glow`** | `glow` | Charm / Fallback | Terminal Markdown reader with typography, syntax formatting, and pager. |
| **Productivity** | **`tealdeer`** | `tldr` | Distro / Fallback | Blazing-fast Rust client providing instant copy-pasteable command examples. |
| **Productivity** | **`cliamp`** | `cliamp` | Standalone Binary | Retro Winamp 2.x audio player with 10-band EQ and visualizers. |
| **Custom Utils** | **`wtf`** | `wtf` | Shell Function / Binary | Instant server context: Internal/Public IP, user, host, OS, uptime, directory. |
| **Custom Utils** | **`siktir`** | `siktir <proc>` | Shell Alias + Compdef | Process terminator (`killall <process>` with Zsh tab-completion support). |
| **Typography** | **Iosevka Nerd Font** | — | `~/.local/share/fonts/` | Unicode developer typography with full Powerline glyphs and file icons. |

---

## ⚡ Quick Start & Installation

### Option 1: Universal Auto-Detecting Installer (Recommended)
Clones or downloads the repository and executes:
```bash
./install.sh
```
The universal installer automatically identifies your Linux distribution, configures repositories, installs packages, sets up Oh My Zsh plugins, downloads standalone fallbacks, installs fonts, deploys dotfiles, configures tmux-powerline, and executes the complete health verification suite.

### Option 2: Distro-Specific Installers
```bash
# For Ubuntu, Debian, Linux Mint, Pop!_OS (.deb / apt):
./install-debian.sh

# For AlmaLinux, Fedora, RHEL, Rocky, CentOS (.rpm / dnf / yum):
./install-redhat.sh
```

### Option 3: Deploying on a Remote Server via Tarball
Copy the bundled standalone archive to any server:
```bash
scp cli-environment.tar.gz user@remote-server:/tmp/
ssh user@remote-server
tar -xzf /tmp/cli-environment.tar.gz -C ~/CLI
cd ~/CLI && ./install.sh
```

---

## ⚙️ Out-of-the-Box Configuration Files

All configuration files are versioned in [`dotfiles/`](dotfiles/) and deployed directly to user paths with automatic backup:

| Configuration File | Installed Location | Key Settings & Customizations |
| :--- | :--- | :--- |
| **Zsh Config** | `~/.zshrc` | 50k command history, instant prompt, rich fzf previews, ergonomic aliases, `wtf` command. |
| **Powerlevel10k** | `~/.p10k.zsh` | Lean/Rainbow multi-segment prompt with Git status, exit codes, and execution timers. |
| **Tmux Config** | `~/.tmux.conf` | 256-color support, mouse enabled, 1-based indexing, vim pane navigation, TPM hooks. |
| **tmux-powerline** | `~/.config/tmux-powerline/config.sh` | Single-line status, centered window list, developer dark theme, 60/90 status lengths. |
| **Dark Theme** | `~/.config/tmux-powerline/themes/modern-dark.sh` | Custom slate/cyan 256-color theme with session, host, git, load, date, and time. |
| **Local Binaries** | `~/.local/bin/` | Standalone binaries (`lazygit`, `eza`, `tldr`, `glow`, `cliamp`, `wtf`, `bat`, `fd`). |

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
- **`wtf`**: Instant server context report (Internal IP, Public IP, directory, user, hostname, OS release, uptime).
- **`btop`**: Modern resource monitor with real-time graphs for CPU, memory, disks, network, and full mouse support.
- **`htop`**: Classic interactive process viewer (runs independently from `btop`).
- **`siktir <process>`**: Terminates all running process instances by name (e.g. `siktir chro<tab>` -> `siktir chrome`).
- **`sik`**: Fast screen clear (alias for `clear`).
- **`tldr <command>`**: Practical copy-pasteable cheat sheet for any command (e.g. `tldr tar`, `tldr git`).
- **`fastfetch`**: Fast hardware, kernel, and OS summary graphic.
- **`cliamp`**: Full-featured retro terminal audio workstation and visualizer.

### 🪟 5. Tmux & tmux-powerline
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

The setup pipeline is modularized into dedicated scripts inside [`scripts/`](scripts/):

```
CLI/
├── install.sh                  # Universal master entrypoint
├── install-debian.sh           # Dedicated Debian/Ubuntu installer
├── install-redhat.sh           # Dedicated Red Hat/Fedora installer
├── dotfiles/                   # Portable configuration files
│   ├── zshrc                   # Core interactive shell dotfile
│   ├── p10k.zsh                # Powerlevel10k prompt configuration
│   ├── tmux.conf               # Tmux & TPM configuration
│   └── tmux-powerline/         # tmux-powerline config & modern-dark theme
├── scripts/
│   ├── 00-detect-os.sh         # Detects OS release, package manager, and architecture
│   ├── 01-packages-debian.sh   # Apt repository setup and deb package installation
│   ├── 01-packages-redhat.sh   # Dnf/Copr repository setup and rpm package installation
│   ├── 02-omz-plugins.sh       # Non-interactive Oh My Zsh and plugin cloning
│   ├── 03-tools-fallback.sh    # Standalone binary downloads for unprivileged environments
│   ├── 04-fonts.sh             # Downloads and installs Iosevka Nerd Font
│   ├── 05-deploy-dotfiles.sh   # Backs up and deploys dotfiles to $HOME
│   └── 06-tmux-powerline.sh    # Bootstraps TPM, tmux-powerline, and modern-dark theme
├── tests/
│   └── verify.sh               # Complete 42-point system verification suite
├── cli-environment.tar.gz      # Pre-packaged self-contained archive for remote scp
├── README.md                   # This master documentation
├── shortcuts.md                # Comprehensive keyboard shortcuts & command guide
├── packages-and-implementation.md # Technical implementation details & inventory
├── tmux-powerline.md           # Dedicated tmux-powerline administration guide
└── cliamp.md                   # Dedicated retro terminal audio player guide
```

---

## 🔍 Health & Verification Suite

The repository includes an automated verification check ([`tests/verify.sh`](tests/verify.sh)) that validates the complete system:

```bash
./tests/verify.sh
```

**What it verifies:**
1. **Core Binaries**: Confirms `zsh`, `tmux`, `bc`, `eza`, `bat`, `fd`, `fzf`, `zoxide`, `btop`, `htop`, `killall`, `glow`, `wtf`, `tldr`, `lazygit`, `fastfetch`, and `cliamp` are executable.
2. **Frameworks & Themes**: Validates Oh My Zsh, Powerlevel10k, and custom plugin directories.
3. **Dotfiles**: Confirms deployment of `.zshrc`, `.p10k.zsh`, `.tmux.conf`, `config.sh`, and `modern-dark.sh`.
4. **Tmux & TPM**: Checks TPM root, tmux-powerline plugin, and entrypoints.
5. **Status Bar Rendering**: Tests that left and right Powerline segments render without error and validates tmux server wiring.
6. **Syntax & Ergonomics**: Confirms 0 syntax errors in `.zshrc` and `.tmux.conf`, verifies native `cat` is preserved, verifies `htop` is independent of `btop`, and checks `siktir` and `wtf` integrations.

---

## 📚 Detailed Component Guides

For specialized documentation on specific subsystems, refer to:
* **[shortcuts.md](shortcuts.md)**: Full keyboard shortcut reference, keymaps, and practical examples.
* **[packages-and-implementation.md](packages-and-implementation.md)**: In-depth package specifications, terminal color configurations (Kitty & Ptyxis), and system architecture.
* **[tmux-powerline.md](tmux-powerline.md)**: Detailed tmux-powerline administration, theme layout, diagnostic tool (`doctor.sh`), and segment customization.
* **[cliamp.md](cliamp.md)**: Winamp 2.x retro audio player usage, equalizer configuration, and streaming provider setup.
