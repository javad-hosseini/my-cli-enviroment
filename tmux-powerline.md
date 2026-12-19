# 📟 tmux-powerline Setup, Architecture & Administration Guide

This document outlines the detailed architecture, configuration, diagnostics, and customization of **tmux-powerline** within this portable CLI environment.

---

## 1. Overview

[tmux-powerline](https://github.com/erikw/tmux-powerline) is a hackable, segment-based status bar plugin for tmux implemented entirely in Bash. It transforms the default tmux status bar into a modern, rich Powerline-style interface displaying contextual segments such as session details, hostname, Git status, system workload, and timestamps.

In this CLI environment, tmux-powerline is fully automated and deployed using **TPM (Tmux Plugin Manager)** with a custom minimalist dark theme (`modern-dark`) designed specifically for developer productivity without clutter or unnecessary network calls.

---

## 2. Automated Installation & Lifecycle

tmux and tmux-powerline are automatically set up during the CLI installation pipeline via [`scripts/06-tmux-powerline.sh`](scripts/06-tmux-powerline.sh):

```bash
# Direct execution (or run ./install.sh):
./scripts/06-tmux-powerline.sh
```

### Automation Steps:
1. **Ensures Core Packages**: Installs `tmux` and `bc` via system package manager (`apt`, `dnf`, `yum`, or `pacman`).
2. **Bootstraps TPM**: Clones `tmux-plugins/tpm` to `~/.tmux/plugins/tpm` if missing.
3. **Clones tmux-powerline**: Clones `erikw/tmux-powerline` (v4.0+) to `~/.tmux/plugins/tmux-powerline`.
4. **Deploys Tmux Configuration**: Deploys `dotfiles/tmux.conf` to `~/.tmux.conf` (with automatic timestamped backup).
5. **Generates & Deploys Configuration**: Deploys `~/.config/tmux-powerline/config.sh` and generates upstream `config.sh.default`.
6. **Deploys Custom Theme**: Deploys `dotfiles/tmux-powerline/themes/modern-dark.sh` to `~/.config/tmux-powerline/themes/modern-dark.sh`.
7. **Syncs TPM Plugins**: Executes TPM's non-interactive plugin installer to wire all plugins.
8. **Applies Live Settings**: Reloads tmux configuration live (`tmux source-file ~/.tmux.conf` & `tmux refresh-client -S`).
9. **Runs Smoke Tests**: Tests left and right status line rendering immediately.

---

## 3. System and Installation Paths

| Component | Filesystem Path | Description |
| :--- | :--- | :--- |
| **tmux Configuration** | `~/.tmux.conf` | Primary tmux configuration file |
| **TPM Root Directory** | `~/.tmux/plugins/tpm/` | Tmux Plugin Manager binaries and scripts |
| **tmux-powerline Plugin** | `~/.tmux/plugins/tmux-powerline/` | tmux-powerline engine, segments, and bundled themes |
| **User Configuration** | `~/.config/tmux-powerline/config.sh` | Main runtime configuration file |
| **Default Config Template** | `~/.config/tmux-powerline/config.sh.default` | Upstream reference template |
| **User Custom Themes** | `~/.config/tmux-powerline/themes/modern-dark.sh` | Active developer dark theme |
| **User Custom Segments** | `~/.config/tmux-powerline/segments/` | Directory for custom user segments |
| **Runtime Cache** | `/tmp/tmux-powerline_${USER}/tmux-powerline/` | Transient runtime cache and state files |
| **Repository Dotfiles** | `dotfiles/tmux.conf`, `dotfiles/tmux-powerline/` | Portable repository source files |

---

## 4. Configuration Summary (`modern-dark`)

- **Theme**: `modern-dark`
- **Status Visibility**: Enabled single-line status bar (`TMUX_POWERLINE_STATUS_VISIBILITY="on"`).
- **Window Justification**: Center (`TMUX_POWERLINE_STATUS_JUSTIFICATION="centre"`).
- **Status Left Length**: 60 characters.
- **Status Right Length**: 90 characters.
- **Status Bar Base Color**: Background `colour235` (dark charcoal), Foreground `colour255` (crisp white).
- **Active Segments**:
  - **Left**:
    1. `tmux_session_info` (`colour31` cyan / `colour234` charcoal): Displays active session name (e.g. `[#S]`).
    2. `hostname` (`colour238` slate / `colour250` soft white): Displays short system hostname.
    3. `vcs_branch` (`colour29` deep green / `colour255` white): Displays current Git branch when active pane is inside a repository.
  - **Center**:
    - Window list with Powerline separators (`` / ``), active window highlighted with high-contrast tab formatting.
  - **Right**:
    1. `load` (`colour237` slate / `colour250` white): System 1, 5, 15-minute load averages.
    2. `date_day` (`colour236` dark slate / `colour248` grey): Current day of week.
    3. `date` (`colour236` dark slate / `colour248` grey with thin separator): Current date (`YYYY-MM-DD`).
    4. `time` (`colour31` cyan / `colour234` charcoal): Current time (`HH:MM`).

---

## 5. How to Reload the Configuration

Whenever you modify `~/.tmux.conf` or your tmux-powerline configuration:

### Method 1: From the Command Line
Run this command from any shell prompt (inside or outside tmux):
```bash
tmux source-file ~/.tmux.conf
```

### Method 2: From Inside an Active tmux Session
1. Press the tmux prefix: `Ctrl-b`
2. Enter command mode by typing: `:`
3. Type:
   ```text
   source-file ~/.tmux.conf
   ```
4. Press `Enter`. (Alternatively, press `Ctrl-b` followed by `r` to trigger the fast-reload shortcut).

### Method 3: Reloading tmux-powerline Cache Directly
If you edited a theme or segment and want to immediately re-render without reloading other tmux options:
```bash
tmux refresh-client -S
```

---

## 6. How to Verify That the Plugin Is Working

1. **Run the Automated Health & Verification Suite**:
   ```bash
   ./tests/verify.sh
   ```

2. **Run the Built-in Diagnostic Tool**:
   ```bash
   cd ~/.tmux/plugins/tmux-powerline && ./doctor.sh
   ```
   **Expected result:**
   - `tmux-powerline wired: yes`
   - `live powerline.sh path: ~/.tmux/plugins/tmux-powerline/powerline.sh`
   - `active theme file: ~/.config/tmux-powerline/themes/modern-dark.sh`
   - `Warnings: None`

3. **Verify Segment Generation**:
   Test the left and right status output directly in your terminal:
   ```bash
   ~/.tmux/plugins/tmux-powerline/powerline.sh left
   ~/.tmux/plugins/tmux-powerline/powerline.sh right
   ```

4. **Verify Active Tmux Options**:
   Query tmux directly to ensure options are mapped:
   ```bash
   tmux show -g status-left
   tmux show -g status-right
   ```
