# 📻 cliamp: Retro Terminal Music Player Guide

> **Winamp 2.x aesthetic meets modern Wayland & Linux/macOS command-line audio.**  
> `cliamp` is a fast, terminal-based music player and audio workstation written in Go (using Bubbletea and Lip Gloss) that pairs a retro aesthetic with rich audio visualization, a 10-band equalizer, streaming services, and headless IPC.

---

## ⚡ 1. Overview & Installation Scope

* **Profile Availability:** Installed automatically only when running the **`full`** profile (`./install.sh --profile full`, where `INSTALL_CLIAMP=1` in [`manifests/profiles/full.env`](manifests/profiles/full.env)). Skipped on `minimal` and `server` profiles.
* **Installer Behavior:** [`scripts/03-tools-fallback.sh`](scripts/03-tools-fallback.sh) downloads the pinned [`bjarneo/cliamp`](https://github.com/bjarneo/cliamp) raw release binary (`cliamp-${platform}`) for your OS and architecture (`x86_64` or `aarch64`), verifies its SHA256 checksum against the pinned SHA256 in [`manifests/pins.env`](manifests/pins.env), and installs it directly to **`~/.local/bin/cliamp`** without executing blind `curl | sh` scripts.
* **Binary Location (Managed by Installer):** `~/.local/bin/cliamp`
* **User- / App-Managed Paths (Not Created by Repo Installer):**
  * Configuration directory & file: `~/.config/cliamp/` (`~/.config/cliamp/config.toml`)
  * Optional desktop launcher, icon, and `cliamp://` protocol handler (e.g. `~/.local/share/applications/cliamp.desktop`, `~/.local/share/icons/hicolor/512x512/apps/cliamp.png`) remain user- or app-managed.

---

## 🚀 2. Launching & Playback Commands

| Command | Action | Description |
| :--- | :--- | :--- |
| **`cliamp`** | Start Player | Launches the full interactive TUI player |
| **`cliamp ~/Music/`** | Play Directory | Loads all tracks in a local directory into the queue and starts playback |
| **`cliamp song.mp3`** | Play File | Plays a single local audio track directly |
| **`cliamp setup`** | Provider Wizard | Interactive setup for Spotify, YouTube Music, Tidal, Jellyfin, Navidrome |
| **`cliamp upgrade`** | Self-Update | Downloads and verifies the latest stable release binary |

---

## ⌨️ 3. Interactive TUI Keybindings

When running inside the terminal interface:

### 🎛️ Playback & Transport Controls
| Key | Action |
| :--- | :--- |
| **`Space`** | Play / Pause toggle |
| **`z`** | Previous track |
| **`x`** | Play / Restart current track |
| **`c`** | Pause |
| **`v`** | Stop playback |
| **`b`** | Next track |
| **`s`** | Toggle Shuffle mode |
| **`r`** | Toggle Repeat mode (`off` $\rightarrow$ `all` $\rightarrow$ `one`) |

### 🔊 Volume, Seek & Speed
| Key | Action |
| :--- | :--- |
| **`↑` / `↓`** | Volume Up / Down (in dB) |
| **`←` / `→`** | Seek backward / forward 5 seconds |
| **`[` / `]`** | Adjust playback speed (0.25x – 2.0x) |
| **`m`** | Toggle Mono output |

### 🖥️ Panels & Views
| Key | Action |
| :--- | :--- |
| **`Tab`** / **`Shift + Tab`** | Switch focus between panels (Controls, Visualizer, Playlist) |
| **`Ctrl + X`** | Expand / Collapse playlist view |
| **`e`** | Open / Toggle 10-band Equalizer presets |
| **`t`** | Open Theme selection menu |
| **`?`** | Toggle full interactive keymap & help overlay |
| **`q`** / **`Ctrl + C`** | Quit `cliamp` |

---

## 🌐 4. Streaming Providers & Remote Media

`cliamp` integrates directly with popular streaming and self-hosted music servers. Run the interactive wizard to connect accounts:

```bash
cliamp setup
```

Supported providers:
* **Online Streaming:** Spotify, YouTube Music (`ytmusic`), SoundCloud, Tidal, Qobuz, Mixcloud, Bandcamp, Yandex Music, NetEase.
* **Self-Hosted Audio Servers:** Navidrome, Jellyfin, Plex, Subsonic, Emby, Lyrion (LMS), Audiobookshelf (`abs`).
* **Broadcast:** Internet Radio streams and podcast RSS feeds.

---

## 🤖 5. Headless Daemon Mode & IPC Scripting

You can run `cliamp` in headless mode (no terminal UI) to stream audio in the background or control it from scripts, Waybar, or custom keybindings:

```bash
# Start background daemon
cliamp --daemon &

# Control daemon via CLI commands:
cliamp toggle        # Toggle play/pause
cliamp next          # Next song
cliamp prev          # Previous song
cliamp status        # Print JSON playback status
cliamp volume +2     # Raise volume by 2 dB
cliamp seek +15      # Jump forward 15 seconds
```

---

## 🎨 6. Themes & Lua Plugins

* **Themes:** Set UI color themes via `cliamp theme` or the `t` key in the TUI.
* **Lua Plugins:** Custom visualizers (such as VU meters or custom frequency analyzers) and scrobblers (Last.fm, Discord RPC) are managed via:
  ```bash
  cliamp plugins list
  cliamp plugins install <plugin-name>
  ```
