# 🛠️ Modern CLI Stack, Packages & Implementation Guide

This document provides a comprehensive technical reference for the packages, plugins, terminal configurations, and implementation details powering your modern command-line environment on **Fedora 44**.

---

## 🏗️ 1. Architecture Overview & Philosophy

The upgraded environment bridges the configurations originally documented in your **AlmaLinux VM-123** setup with high-performance, next-generation tools:

1. **Information Visibility**: Nerd Font icons for all files and directories via `eza`, syntax highlighting for file contents via `bat`, and clear Git branch/status indicators in both your prompt and directory listings.
2. **Instant Search & Navigation**: Direct frecency jumping with `zoxide`, fuzzy completion with `fzf-tab`, and rich syntax/tree previews inside `fzf`.
3. **Low Latency & High Speed**: Built using modern compiled Rust and C tools (`eza`, `bat`, `btop`, `tealdeer`, `zoxide`, `fd`) with Powerlevel10k instant prompt caching.
4. **Ergonomic Safety**: Real-time syntax validation (green vs. red command coloring), `sudo` toggle on double-escape, and automatic directory navigation (`AUTO_CD`).

---

## 📦 2. Complete Package & Component Inventory

| Tool / Component | Source / Repository | Binary / Location | Purpose | Key Value |
| :--- | :--- | :--- | :--- | :--- |
| **`zsh`** | Fedora Official RPM | `/usr/bin/zsh` | Core Interactive Shell | Powerful completion engine, programmable prompts, and modular plugins. |
| **Oh My Zsh** | Upstream GitHub | `~/.oh-my-zsh` | Zsh Framework | Manages themes, helper functions, and custom plugins cleanly. |
| **`powerlevel10k`** | Upstream GitHub | `~/.oh-my-zsh/custom/themes/powerlevel10k` | Zsh Prompt Theme | Instant prompt compilation, git status, execution time, and status glyphs. |
| **`eza`** | Fedora Updates RPM | `/usr/bin/eza` | Modern `ls` Replacement | Fast file listing with filetype icons, directory grouping, and Git status. |
| **`bat`** | Fedora Updates RPM | `/usr/bin/bat` | Modern `cat` Replacement | Syntax highlighting for 200+ languages, line numbers, and Git diff markings. |
| **`fzf`** | Fedora Official RPM | `/usr/bin/fzf` | Interactive Fuzzy Finder | Interactive filtering for command history, file paths, and directories. |
| **`fd-find` (`fd`)** | Fedora Official RPM | `/usr/bin/fd` | Modern `find` Replacement | Multi-threaded file search that respects `.gitignore` and ignores hidden noise. |
| **`zoxide`** | Fedora Official RPM | `/usr/bin/zoxide` | Smarter `cd` Command | Tracks visited directories by frequency and recency ("frecency"). |
| **`btop`** | Fedora Updates RPM | `/usr/bin/btop` | System Resource Monitor | Real-time graphs for CPU, RAM, GPU, disks, network, and processes with mouse support. |
| **`tealdeer` (`tldr`)** | Fedora Updates RPM | `/usr/bin/tldr` | Practical Command Manual | Blazing-fast Rust client providing instant, practical command examples. |
| **`lazygit`** | Copr (`atim/lazygit`) | `/usr/bin/lazygit` | Terminal Git Dashboard | Interactive keyboard-driven Git staging, diffing, branching, and pushing. |
| **`fastfetch`** | Fedora Official RPM | `/usr/bin/fastfetch` | System Hardware & OS Info | Neofetch successor providing fast system and hardware information. |
| **`Iosevka Nerd Font`** | Local Fonts Directory | `~/.local/share/fonts/IosevkaNerdFont` | Terminal Typography | Full Unicode glyphs for folder icons, file types, and prompt symbols. |
| **`kitty`** | Fedora Official RPM | `/usr/bin/kitty` | GPU-Accelerated Terminal | High-performance terminal with OpenGL rendering, true color, and font ligatures. |
| **`cliamp`** | Upstream GitHub Release | `~/.local/bin/cliamp` | Retro Terminal Audio Player | Winamp 2.x inspired player with audio visualizers, 10-band EQ, and streaming support. |
| **`glow`** | Distro Official / Charm | `/usr/bin/glow` | Terminal Markdown Reader | Renders Markdown files cleanly directly in terminal with full styling and pager support. |
| **`htop`** | Distro Official Package | `/usr/bin/htop` | Interactive Process Viewer | Classic terminal process monitor (runs as standalone htop, independent of btop). |
| **`tmux`** | Distro Official Package | `/usr/bin/tmux` | Terminal Multiplexer | Persistent multi-pane, multi-window workspace sessions with 256-color fidelity. |
| **TPM** | Upstream GitHub | `~/.tmux/plugins/tpm` | Tmux Plugin Manager | Automated plugin installation, updates, and lifecycle management. |
| **`tmux-powerline`**| Upstream GitHub | `~/.tmux/plugins/tmux-powerline` | Powerline Status Engine | Segment-based Bash status bar configured with developer dark theme (`modern-dark`). |

---

## 🔌 3. Oh My Zsh Plugins & Custom Extensions

Your active plugins are configured in [`~/.zshrc`](~.zshrc#L18-L24):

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
3. **`fzf-tab`** (Custom Plugin: [`~/.oh-my-zsh/custom/plugins/fzf-tab`](~.oh-my-zsh/custom/plugins/fzf-tab)):
   - Intercepts default Zsh completion menus (`Tab`) and displays a searchable `fzf` floating menu.
   - Automatically renders directory previews with `eza` when completing `cd` or `z`.
4. **`zsh-autosuggestions`** (Custom Plugin: [`~/.oh-my-zsh/custom/plugins/zsh-autosuggestions`](~.oh-my-zsh/custom/plugins/zsh-autosuggestions)):
   - Suggests commands based on your shell history in faint grey inline ghost text as you type.
   - Accepted with **`→` (Right Arrow)** or word-by-word with **`Alt + →`**.
5. **`zsh-syntax-highlighting`** (Custom Plugin: [`~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting`](~.oh-my-zsh/custom/plugins/zsh-syntax-highlighting)):
   - Must be loaded last. Checks command validity live in your prompt: **green** for existing executables/aliases, **red** for syntax errors or nonexistent binaries.

---

## ⚙️ 4. Configuration Files & Implementation Details

### A. Terminal Font & Theming: Kitty & Ptyxis

#### Kitty ([`~/.config/kitty/kitty.conf`](~.config/kitty/kitty.conf) & [`colors.conf`](~.config/kitty/colors.conf))
Ensures Kitty binds specifically to your installed `Iosevka Nerd Font` for seamless icon rendering and includes the **Catppuccin Mocha** palette:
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

Pre-configured Kitty themes are stored in [`~/.config/kitty/themes/`](~.config/kitty/themes/):
- `catppuccin-mocha.conf`
- `rose-pine.conf`
- `tokyonight.conf`

#### Ptyxis Palettes ([`~/.local/share/org.gnome.Ptyxis/palettes/`](~.local/share/org.gnome.Ptyxis/palettes/))
Custom themes are defined with `Primary=true` so they integrate directly into the Appearance preferences selector cards:
- **Catppuccin Mocha** ([`catppuccin-mocha.palette`](~.local/share/org.gnome.Ptyxis/palettes/catppuccin-mocha.palette)): Active default palette.
- **Rosé Pine** ([`rose-pine.palette`](~.local/share/org.gnome.Ptyxis/palettes/rose-pine.palette)): Minimalist aesthetic with muted pastel accents.
- **Tokyo Night** ([`tokyonight.palette`](~.local/share/org.gnome.Ptyxis/palettes/tokyonight.palette)): Clean neon-on-dark theme.

```ini
[Palette]
Name=Rose Pine
Primary=true
Foreground=#e0def4
Background=#191724
Cursor=#e0def4
...
```

---

### B. Shell Environment: [`~/.zshrc`](~.zshrc)
The core configuration file contains:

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
3. **FZF Rich Previews**:
   - Configures `fd` as the backend search utility.
   - Configures `FZF_CTRL_T_OPTS` to preview files using `bat` (with syntax highlighting and line numbers) and directories using `eza` (with trees and icons).
   - Configures `FZF_ALT_C_OPTS` to show directory trees with `eza`.
4. **Aliased Tool Stack**:
   - `ls`: `eza --icons --group-directories-first`
   - `l`: `eza -lh --icons --group-directories-first`
   - `ll`: `eza -lah --icons --git --group-directories-first`
   - `la`: `eza -a --icons --group-directories-first`
   - `lt`: `eza --tree --level=2 --icons`
   - `ltree`: `eza --tree --level=3 --icons`
   - `cat`: native standard system `cat` (preserved without alias)
   - `bat` / `b`: `bat` (syntax highlighted viewer)
   - `htop`: standalone `htop` (not aliased to btop)
   - `btop`: modern resource monitor (independent from htop)
   - `lg`: `lazygit`
   - `sik`: `clear` (fast terminal screen clear; native `clear` remains active)

---

### C. Prompt Theme: [`~/.p10k.zsh`](~.p10k.zsh)
Powerlevel10k configuration defines prompt segments:
- **Left prompt**: OS logo, current working directory, Git status (branch, dirty state, ahead/behind counters).
- **Right prompt**: Command exit status (colored return codes), execution time for slow commands, background job indicators.
- **Customization command**: You can change the theme layout, colors, or icons at any time using:
  ```bash
  p10k configure
  ```

---

## 🛠️ 5. Maintenance, Updates & Troubleshooting

### Updating Installed Tools
```bash
# Update native packages (eza, bat, btop, tealdeer, fzf, fd, lazygit)
sudo dnf upgrade -y

# Update Oh My Zsh core
omz update

# Update tealdeer tldr cache
tldr --update

# Update git-cloned plugins and themes
git -C ~/.oh-my-zsh/custom/themes/powerlevel10k pull
git -C ~/.oh-my-zsh/custom/plugins/fzf-tab pull
git -C ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions pull
git -C ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting pull

# Update cliamp to latest release
cliamp upgrade
```

### Backups & Rollback
A clean backup of your previous configuration is stored at:
- [`~/.zshrc.bak`](~.zshrc.bak)
- To revert instantly:
  ```bash
  cp ~/.zshrc.bak ~/.zshrc && source ~/.zshrc
  ```
