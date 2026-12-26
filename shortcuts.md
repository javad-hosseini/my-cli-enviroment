# ⚡ Universal CLI Shortcuts & Capabilities Guide

This guide documents all active keyboard shortcuts, fuzzy search integrations, interactive visual tools, and productivity capabilities available out of the box in this command-line environment.

---

## 🌟 Essential CLI Shortcuts (At a Glance)

| Shortcut / Command | Tool / Feature | Description |
| :--- | :--- | :--- |
| **`Ctrl + R`** | **FZF History Search** | Fuzzy search all previous commands interactively. Press `Enter` to run, `Tab` to edit. |
| **`Ctrl + T`** | **FZF File Picker** | Fuzzy search files and folders with **live syntax preview** (`bat` / `eza`). Inserts path into command. |
| **`Alt + C`** | **FZF Directory Jump** | Interactively browse subdirectories with **live directory tree preview** and `cd` directly into it. |
| **`Tab`** | **`fzf-tab` Menu** | Replaces static Zsh completion with an interactive floating popup menu with file previews. |
| **`→` (Right) / `End`** | **Autosuggestions** | Accept the entire inline grey history suggestion. |
| **`Alt + →` / `Ctrl + →`**| **Autosuggestions** | Accept only the next word of the suggestion. |
| **`Esc` + `Esc`** (Double tap)| **`sudo` Plugin** | Automatically prepends `sudo` to the current command or the previous command. |
| **`<folder>` + `Enter`** | **`AUTO_CD`** | Type any folder name (e.g. `Documents`, `..`) directly to enter it without typing `cd`. |
| **`z <query>`** | **`zoxide` Jump** | Jump to any frequently or recently visited directory using fuzzy matching (e.g. `z doc`). |
| **`zi`** | **`zoxide` Interactive** | Opens an interactive `fzf` list of your most visited directories sorted by score. |
| **`wtf`** | **Server Context** | Instant summary: Internal IP, Public IP, user, hostname, OS, uptime, and directory. |
| **`siktir <process>`** | **Process Killer** | Kills all instances of a process (`killall <proc>`); supports full Zsh tab completion. |
| **`glow <file.md>`** | **Markdown Reader** | Formatted terminal Markdown viewer with rich typography, code highlighting, and paging. |
| **`lg` / `lazygit`** | **Git Dashboard** | Interactive terminal TUI for staging, diffing, commits, branches, stashes, and remotes. |
| **`btop`** | **System Monitor** | Real-time graphs for CPU, memory, disks, and network with full mouse interaction. |
| **`htop`** | **Process Viewer** | Classic interactive ncurses process manager (standalone, independent from `btop`). |
| **`cat <file>`** | **Native Cat** | Standard UNIX `cat` (prints raw file contents cleanly without modification). |
| **`bat <file>` / `b`** | **Syntax Viewer** | High-performance syntax-highlighted code viewer with line numbers and Git modifications. |
| **`sik`** | **Fast Clear** | Clears the terminal screen (`alias sik='clear'`). |
| **`tldr <command>`** | **Cheat Sheets** | Practical, copy-pasteable command examples (e.g. `tldr tar`, `tldr rsync`). |
| **`cliamp`** | **Audio Player** | Terminal audio workstation with visualizer, 10-band EQ, and streaming support. |
| **`dufs-ui`** | **Web File Server** | Launches `dufs` with the custom deployed web UI (`~/.config/dufs/assets/index.html`). |
| **`f`** | **Command Fixer** | Suggests fixes for mistyped previous commands via `pay-respects` (also `Ctrl+X Ctrl+X` inline). |
| **`yazi`** | **Terminal File Manager** | Browse files with live image previews in Ghostty (`install-ghostty.sh`). |
| **`chafa <img/gif>`** | **Inline Image Viewer** | Renders images and animated GIFs inside Ghostty (`install-ghostty.sh`). |
| **`xdg-open .`** | **Open File Manager** | Opens the current directory in the desktop GUI file manager (`open .` on macOS). |
| **`Prefix + |` / `-`** | **Tmux Splits** | Split tmux window horizontally or vertically retaining current path (`Prefix` = `Ctrl+b`). |
| **`Prefix + h/j/k/l`** | **Tmux Navigation** | Vim-style movement between active tmux panes. |

---

## 🔍 1. Interactive Fuzzy Search (`fzf` + `fd`)

Your fuzzy finder is fully integrated with **`fd`** (respects `.gitignore` and ignores hidden noise) and features **rich visual previews**.

### A. Reverse History Search (`Ctrl + R`)
- Press **`Ctrl + R`**.
- Type any part of a past command (e.g., `dnf`, `apt`, `git`, `ssh`, `curl`).
- Use the **Up / Down** arrows or `Ctrl + P` / `Ctrl + N` to navigate results.
- Press **`Enter`** to execute the command immediately.
- Press **`Tab`** to place the selected command onto the prompt for editing before execution.

### B. Interactive File Insertion with Live Syntax Preview (`Ctrl + T`)
- Type a command that expects a file path, such as:
  ```bash
  cat 
  nano 
  vim 
  bat 
  ```
- Press **`Ctrl + T`**.
- An interactive picker opens:
  - If hovering over a **file**: A live syntax-highlighted preview with line numbers is rendered via **`bat`**.
  - If hovering over a **directory**: A live directory tree is rendered via **`eza`**.
- Press **`Enter`** to insert the selected file or path into your command line.

### C. Interactive Directory Jumping (`Alt + C`)
- Press **`Alt + C`** anywhere in your shell.
- A directory search window opens with live 2-level directory previews.
- Highlight any directory and press **`Enter`** to immediately `cd` into it.

---

## 📑 2. Interactive Tab Completion (`fzf-tab`)

Instead of standard Zsh completions that print a static text block across your terminal, **`fzf-tab`** intercepts tab completion and displays an interactive floating popup menu.

- **How to use:**
  1. Type a command (e.g., `cd `, `git checkout `, `systemctl restart `, `siktir `) and press **`Tab`**.
  2. A floating popup list opens.
  3. Type to filter options in real time.
  4. Use arrow keys to select.
  5. For `cd` or `z`, `fzf-tab` displays a live preview of the folder's files and icons on the side!
- **Group navigation:** Use `<` and `>` to switch between completion categories (e.g., options vs. arguments).

---

## ⚡ 3. Fast Directory Navigation (`zoxide` + `AUTO_CD`)

### A. Frecency Directory Jumping (`z`)
`zoxide` tracks your most frequently and recently used folders:
```bash
z doc         # Jumps directly to ~/Documents
z CLI         # Jumps directly to ~/Downloads/CLI
z ..          # Moves up one directory level
z -           # Switches back to your previous directory
```

### B. Interactive Directory Browser (`zi`)
```bash
zi
```
Opens an interactive `fzf` list of all saved directories sorted by frecency score. Type to filter, press `Enter` to jump.

### C. Direct Folder Switching (`AUTO_CD`)
With `AUTO_CD` enabled, typing any path or directory name automatically switches into it:
```bash
Documents/CLI   # Equivalent to: cd Documents/CLI
..              # Equivalent to: cd ..
projects        # Equivalent to: cd projects
```

---

## 📂 4. Modern File & Content Inspection

### A. `eza` File Lister (Modern `ls`)

| Command | Action | Description |
| :--- | :--- | :--- |
| **`ls`** | Standard Listing | Clean, icon-rich listing with directories sorted first. |
| **`l`** | Detailed List | Formatted list with file sizes in human-readable units. |
| **`ll`** | Full Inspection | Permissions, exact sizes, hidden files, and **live git status**. |
| **`la`** | All Files | Compact list including hidden dotfiles with icons. |
| **`lt`** | Directory Tree (L2) | 2-level hierarchical directory tree with icons. |
| **`ltree`** | Deep Tree (L3) | 3-level deep hierarchical directory tree with icons. |

### B. `bat` Syntax Viewer (Separate from `cat`)

| Command | Action | Description |
| :--- | :--- | :--- |
| **`cat <file>`** | Native Cat | Standard system `cat` utility (unaliased; prints raw contents without modification). |
| **`bat <file>`** | Syntax Viewer | Prints syntax-highlighted code with line numbers and Git modifications. |
| **`b <file>`** | Shorthand Bat | Fast shortcut to view files with syntax highlighting via `bat`. |
| **`bat -A <file>`** | Non-Printable Chars | Visualizes tabs, spaces, and newline characters. |
| **`bat -l json <file>`** | Force Language | Explicitly specifies language highlighting format. |

---

## 🛠️ 5. Interactive Terminal UI Applications

### A. `lazygit` (`lg`) — Terminal Git Client
Type **`lg`** inside any Git repository to launch the full interactive Git dashboard:
- **`1` / `2` / `3` / `4` / `5`**: Switch between Status, Files, Branches, Commits, and Stash panels.
- **`Space`**: Stage / unstage file or hunk.
- **`c`**: Commit staged changes (opens commit prompt).
- **`P`**: Push commits to remote.
- **`p`**: Pull changes from remote.
- **`b`**: Open branch checkout / create menu.
- **`d`**: View diff details.
- **`q`**: Exit lazygit.

### B. `btop` & `htop` — System Monitors
`btop` and `htop` operate as distinct, independent utilities:
- **`btop`**: Next-generation resource monitor featuring real-time graphical meters for CPU, memory, disks, network, process trees, and full mouse support.
- **`htop`**: Classic interactive ncurses process viewer.

### C. `glow` — Terminal Markdown Reader
Type **`glow <file.md>`** to render Markdown files directly in your terminal:
- **`glow README.md`**: Displays formatted Markdown with automatic paging and syntax highlighting.
- **`glow`**: Launches an interactive TUI browser of all Markdown files in the current directory.

### D. `tealdeer` (`tldr`) — Practical Cheat Sheets
Instead of scrolling through huge standard man pages, type **`tldr <command>`** for immediate copy-pasteable examples:
```bash
tldr tar        # Practical archive and extraction commands
tldr git commit # Fast commit patterns
tldr rsync      # File transfer syntax
tldr dnf / apt  # Package manager shortcuts
```

### E. `cliamp` — Retro Terminal Audio Player
Type **`cliamp`** (or **`cliamp ~/Music/`**) to launch the Winamp 2.x-inspired audio player:
- **`Space`**: Play / Pause toggle.
- **`z` / `b`**: Previous / next track.
- **`x`**: Restart / play current track.
- **`v`**: Stop playback.
- **`↑` / `↓`**: Adjust volume in dB.
- **`←` / `→`**: Seek backward / forward 5 seconds.
- **`e`**: Toggle 10-band equalizer presets.
- **`t`**: Select visualizer and UI color themes.
- **`Ctrl + X`**: Expand / collapse full playlist view.
- **`?`**: Toggle interactive keymap and command help.
- **`q`**: Quit cliamp.

---

## 🎨 6. Powerlevel10k Prompt Customization

Your prompt is powered by **Powerlevel10k** with instant startup caching and Nerd Font glyphs:
- **Git status**: Shows branch name, uncommitted changes (`*`), staged changes (`+`), and untracked files (`?`).
- **Command execution time**: Shows the duration of commands that take longer than 3 seconds.
- **Exit codes**: Highlights failures with a clear red return code indicator.
- **Reconfiguring**: To reconfigure your visual prompt style at any time, run:
  ```bash
  p10k configure
  ```

---

## 🔄 7. Shell Utilities & Context Commands

| Command | Action | Description |
| :--- | :--- | :--- |
| **`wtf`** | Server Context | Displays instant server context: Internal IP, directory, user, hostname, public IP, OS release, and uptime. |
| **`dufs-ui [flags]`** | File Transfer UI | Runs `dufs --assets ~/.config/dufs/assets "$@"` (e.g. `dufs-ui -A -p 5000`); native `dufs` remains untouched. |
| **`f`** | Fix Last Command | Runs `pay-respects` on the previous mistyped command (`Ctrl+X Ctrl+X` fixes inline). |
| **`xdg-open .`** | GUI File Manager | Opens current directory in the system file manager (`open .` on macOS). |
| **`yazi`** | Terminal File Manager | Desktop extra (`install-ghostty.sh`): browse files with image previews in Ghostty. |
| **`chafa <file>`** | Inline Image/GIF | Desktop extra (`install-ghostty.sh`): display images/GIFs directly in Ghostty. |
| **`siktir <process>`** | Terminate Process | Kills all running process instances by name (`killall <proc>`). Supports tab completion (`siktir chro<tab>`). |
| **`sik`** | Fast Clear | Clears the terminal screen (`alias sik='clear'`). |
| **`clear`** | System Clear | Native terminal clear command (remains fully active). |
| **`zshconfig`** | Edit Configuration | Opens `~/.zshrc` in your default terminal editor (`nano` / `vim`). |
| **`reload`** | Source Zshrc | Reloads `~/.zshrc` changes into the current session without restarting. |

---

## 🖥️ 8. Tmux & tmux-powerline Shortcuts

Tmux uses the standard prefix: **`Ctrl + b`** (press `Ctrl + b`, release, then press key).

### 🪟 Window & Pane Management
| Shortcut | Action | Description |
| :--- | :--- | :--- |
| **`Prefix + \|`** | Split Horizontal | Split current pane into left & right panes (retains current directory). |
| **`Prefix + -`** | Split Vertical | Split current pane into top & bottom panes (retains current directory). |
| **`Prefix + h` / `j` / `k` / `l`** | Pane Navigation | Move focus to Left (`h`), Down (`j`), Up (`k`), or Right (`l`) pane. |
| **`Prefix + c`** | New Window | Create a new tmux window tab (retains current directory). |
| **`Prefix + 1..9`** | Switch Window | Jump directly to window index `1` through `9`. |
| **`Prefix + z`** | Zoom Pane | Toggle active pane between fullscreen and tiled view. |
| **`Prefix + x`** | Close Pane | Close the active pane (with confirmation prompt). |
| **`Prefix + d`** | Detach Session | Detach from active tmux session (keeps all background processes running). |

### ⚙️ Multiplexer Administration
| Shortcut | Action | Description |
| :--- | :--- | :--- |
| **`Prefix + r`** | Reload Config | Instantly reload `~/.tmux.conf` and re-render powerline status bar. |
| **`Prefix + [`** | Scroll / Copy Mode | Scroll back through terminal history with keyboard or mouse. Press `q` to exit. |
| **`Prefix + :`** | Command Prompt | Open tmux command prompt (e.g. `:source-file ~/.tmux.conf`). |
| **`Prefix + I`** | Install Plugins | Trigger TPM to fetch and install any newly added plugins in `~/.tmux.conf`. |
| **`Prefix + U`** | Update Plugins | Trigger TPM to update all installed plugins to their latest versions. |
