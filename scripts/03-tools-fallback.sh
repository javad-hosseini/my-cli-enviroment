#!/usr/bin/env bash
# ==============================================================================
# 03-tools-fallback.sh - Standalone Binary Fallback for Missing Tools
# Supports Linux and macOS on x86_64 and aarch64 with SHA256 verification.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

usage() {
    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
}

parse_common_args "$@"
load_pins_manifest
load_profile_manifest "$CLI_PROFILE"
# shellcheck source=00-detect-os.sh
. "$SCRIPT_DIR/00-detect-os.sh"

if [ "${ARCH_SUPPORTED:-false}" != "true" ]; then
    die "Unsupported architecture '$ARCH' for standalone binary fallback (supported: x86_64, aarch64)."
fi

case "$OS_KERNEL" in
    Linux | Darwin) ;;
    *)
        die "Unsupported OS kernel '$OS_KERNEL' for standalone binary fallback (supported: Linux, Darwin)."
        ;;
esac

BIN_DIR="$HOME/.local/bin"
ensure_dir "$BIN_DIR"

install_usr_local_bin() {
    local src_bin="$1"
    local bin_name="$2"
    if [ -w /usr/local/bin ] || [ "$(id -u)" -eq 0 ] || [ -n "${SUDO:-}" ]; then
        if is_dry_run; then
            log_dry "Would install $bin_name -> /usr/local/bin/$bin_name"
        elif [ -w /usr/local/bin ] || [ "$(id -u)" -eq 0 ]; then
            install -m 755 "$src_bin" "/usr/local/bin/$bin_name" 2>/dev/null || true
        else
            run_sudo install -m 755 "$src_bin" "/usr/local/bin/$bin_name" 2>/dev/null || true
        fi
    fi
}

install_from_tarball() {
    local tool_name="$1"
    local url="$2"
    local expected_sha="$3"
    local archive_name="$4"
    local bin_search_name="$5"
    local install_name="$6"
    local also_usr_local="${7:-0}"

    if is_dry_run; then
        log_dry "Would download $url, verify SHA256 ($expected_sha), and install $install_name -> $BIN_DIR/$install_name"
        if [ "$also_usr_local" -eq 1 ]; then
            install_usr_local_bin "$BIN_DIR/$install_name" "$install_name"
        fi
        return 0
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"
    local archive_path="$tmp_dir/$archive_name"

    if ! download_file "$url" "$archive_path"; then
        rm -rf "$tmp_dir"
        die "Failed to download $tool_name from $url"
    fi

    if ! verify_sha256 "$archive_path" "$expected_sha"; then
        rm -rf "$tmp_dir"
        die "SHA256 verification failed for $tool_name ($archive_name)"
    fi

    if ! tar -xzf "$archive_path" -C "$tmp_dir"; then
        rm -rf "$tmp_dir"
        die "Failed to extract $tool_name archive ($archive_name)"
    fi

    local found_bin
    found_bin="$(find "$tmp_dir" -type f -name "$bin_search_name" | sed -n '1p' || true)"
    if [ -z "$found_bin" ] || [ ! -f "$found_bin" ]; then
        rm -rf "$tmp_dir"
        die "Binary '$bin_search_name' not found inside $archive_name"
    fi

    install -m 755 "$found_bin" "$BIN_DIR/$install_name"
    if [ "$also_usr_local" -eq 1 ]; then
        install_usr_local_bin "$BIN_DIR/$install_name" "$install_name"
    fi

    rm -rf "$tmp_dir"
    log_info "Installed $install_name -> $BIN_DIR/$install_name"
}

install_raw_binary() {
    local tool_name="$1"
    local url="$2"
    local expected_sha="$3"
    local install_name="$4"

    if is_dry_run; then
        log_dry "Would download $url, verify SHA256 ($expected_sha), and install $install_name -> $BIN_DIR/$install_name"
        return 0
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"
    local tmp_bin="$tmp_dir/$install_name"

    if ! download_file "$url" "$tmp_bin"; then
        rm -rf "$tmp_dir"
        die "Failed to download $tool_name from $url"
    fi

    if ! verify_sha256 "$tmp_bin" "$expected_sha"; then
        rm -rf "$tmp_dir"
        die "SHA256 verification failed for $tool_name"
    fi

    install -m 755 "$tmp_bin" "$BIN_DIR/$install_name"
    rm -rf "$tmp_dir"
    log_info "Installed $install_name -> $BIN_DIR/$install_name"
}

install_zoxide() {
    if command -v zoxide >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing zoxide standalone (v$PIN_ZOXIDE_VERSION)..."
    local target=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            target="x86_64-unknown-linux-musl"
            sha="$PIN_ZOXIDE_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            target="aarch64-unknown-linux-musl"
            sha="$PIN_ZOXIDE_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            target="x86_64-apple-darwin"
            sha="$PIN_ZOXIDE_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            target="aarch64-apple-darwin"
            sha="$PIN_ZOXIDE_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="zoxide-${PIN_ZOXIDE_VERSION}-${target}.tar.gz"
    local url="https://github.com/ajeetdsouza/zoxide/releases/download/v${PIN_ZOXIDE_VERSION}/${asset}"
    install_from_tarball "zoxide" "$url" "$sha" "$asset" "zoxide" "zoxide" 0
}

install_lazygit() {
    if command -v lazygit >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing lazygit standalone (v$PIN_LAZYGIT_VERSION)..."
    local platform=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            platform="linux_x86_64"
            sha="$PIN_LAZYGIT_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            platform="linux_arm64"
            sha="$PIN_LAZYGIT_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            platform="darwin_x86_64"
            sha="$PIN_LAZYGIT_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            platform="darwin_arm64"
            sha="$PIN_LAZYGIT_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="lazygit_${PIN_LAZYGIT_VERSION}_${platform}.tar.gz"
    local url="https://github.com/jesseduffield/lazygit/releases/download/v${PIN_LAZYGIT_VERSION}/${asset}"
    install_from_tarball "lazygit" "$url" "$sha" "$asset" "lazygit" "lazygit" 1
}

install_tealdeer() {
    if ! command -v tldr >/dev/null 2>&1 && ! command -v tealdeer >/dev/null 2>&1; then
        log_info "Installing tealdeer (tldr) standalone ($PIN_TEALDEER_VERSION)..."
        local asset=""
        local sha=""
        case "${OS_KERNEL}:${ARCH}" in
            Linux:x86_64)
                asset="tealdeer-linux-x86_64-musl"
                sha="$PIN_TEALDEER_SHA256_LINUX_X86_64"
                ;;
            Linux:aarch64)
                asset="tealdeer-linux-aarch64-musl"
                sha="$PIN_TEALDEER_SHA256_LINUX_AARCH64"
                ;;
            Darwin:x86_64)
                asset="tealdeer-macos-x86_64"
                sha="$PIN_TEALDEER_SHA256_DARWIN_X86_64"
                ;;
            Darwin:aarch64)
                asset="tealdeer-macos-aarch64"
                sha="$PIN_TEALDEER_SHA256_DARWIN_AARCH64"
                ;;
        esac
        local url="https://github.com/tealdeer-rs/tealdeer/releases/download/${PIN_TEALDEER_VERSION}/${asset}"
        install_raw_binary "tealdeer" "$url" "$sha" "tldr"
    fi

    if is_dry_run; then
        log_dry "Would update tldr cache if tldr is installed"
    elif command -v tldr >/dev/null 2>&1; then
        tldr --update >/dev/null 2>&1 || true
    fi
}

install_eza() {
    if command -v eza >/dev/null 2>&1; then
        return 0
    fi
    if [ "$OS_KERNEL" = "Darwin" ]; then
        log_warn "Skipping standalone eza binary fallback on Darwin (handled by Homebrew)."
        return 0
    fi
    log_info "Installing eza standalone ($PIN_EZA_VERSION)..."
    local sha=""
    case "$ARCH" in
        x86_64)
            sha="$PIN_EZA_SHA256_LINUX_X86_64"
            ;;
        aarch64)
            sha="$PIN_EZA_SHA256_LINUX_AARCH64"
            ;;
    esac
    local asset="eza_${ARCH}-unknown-linux-gnu.tar.gz"
    local url="https://github.com/eza-community/eza/releases/download/${PIN_EZA_VERSION}/${asset}"
    install_from_tarball "eza" "$url" "$sha" "$asset" "eza" "eza" 0
}

install_bat() {
    if command -v bat >/dev/null 2>&1 || command -v batcat >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing bat standalone (v$PIN_BAT_VERSION)..."
    local target=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            target="x86_64-unknown-linux-musl"
            sha="$PIN_BAT_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            target="aarch64-unknown-linux-musl"
            sha="$PIN_BAT_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            target="x86_64-apple-darwin"
            sha="$PIN_BAT_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            target="aarch64-apple-darwin"
            sha="$PIN_BAT_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="bat-v${PIN_BAT_VERSION}-${target}.tar.gz"
    local url="https://github.com/sharkdp/bat/releases/download/v${PIN_BAT_VERSION}/${asset}"
    install_from_tarball "bat" "$url" "$sha" "$asset" "bat" "bat" 0
}

install_fd() {
    if command -v fd >/dev/null 2>&1 || command -v fdfind >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing fd standalone (v$PIN_FD_VERSION)..."
    local target=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            target="x86_64-unknown-linux-musl"
            sha="$PIN_FD_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            target="aarch64-unknown-linux-musl"
            sha="$PIN_FD_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            target="x86_64-apple-darwin"
            sha="$PIN_FD_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            target="aarch64-apple-darwin"
            sha="$PIN_FD_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="fd-v${PIN_FD_VERSION}-${target}.tar.gz"
    local url="https://github.com/sharkdp/fd/releases/download/v${PIN_FD_VERSION}/${asset}"
    install_from_tarball "fd" "$url" "$sha" "$asset" "fd" "fd" 0
}

install_glow() {
    if command -v glow >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing glow standalone (v$PIN_GLOW_VERSION)..."
    local platform=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            platform="Linux_x86_64"
            sha="$PIN_GLOW_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            platform="Linux_arm64"
            sha="$PIN_GLOW_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            platform="Darwin_x86_64"
            sha="$PIN_GLOW_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            platform="Darwin_arm64"
            sha="$PIN_GLOW_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="glow_${PIN_GLOW_VERSION}_${platform}.tar.gz"
    local url="https://github.com/charmbracelet/glow/releases/download/v${PIN_GLOW_VERSION}/${asset}"
    install_from_tarball "glow" "$url" "$sha" "$asset" "glow" "glow" 0
}

install_fastfetch() {
    if command -v fastfetch >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing fastfetch standalone ($PIN_FASTFETCH_VERSION)..."
    local asset=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            asset="fastfetch-linux-amd64.tar.gz"
            sha="$PIN_FASTFETCH_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            asset="fastfetch-linux-aarch64.tar.gz"
            sha="$PIN_FASTFETCH_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64 | Darwin:aarch64)
            asset="fastfetch-macos-universal.tar.gz"
            sha="$PIN_FASTFETCH_SHA256_DARWIN_UNIVERSAL"
            ;;
    esac
    local url="https://github.com/fastfetch-cli/fastfetch/releases/download/${PIN_FASTFETCH_VERSION}/${asset}"
    install_from_tarball "fastfetch" "$url" "$sha" "$asset" "fastfetch" "fastfetch" 0
}

install_cliamp() {
    if command -v cliamp >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing cliamp standalone (v$PIN_CLIAMP_VERSION)..."
    local platform=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            platform="linux-amd64"
            sha="$PIN_CLIAMP_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            platform="linux-arm64"
            sha="$PIN_CLIAMP_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            platform="darwin-amd64"
            sha="$PIN_CLIAMP_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            platform="darwin-arm64"
            sha="$PIN_CLIAMP_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="cliamp-${platform}"
    local url="https://github.com/bjarneo/cliamp/releases/download/v${PIN_CLIAMP_VERSION}/${asset}"
    install_raw_binary "cliamp" "$url" "$sha" "cliamp"
}

install_pay_respects() {
    if command -v pay-respects >/dev/null 2>&1; then
        return 0
    fi
    log_info "Installing pay-respects standalone (v$PIN_PAY_RESPECTS_VERSION)..."
    local target=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            target="x86_64-unknown-linux-musl"
            sha="$PIN_PAY_RESPECTS_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            target="aarch64-unknown-linux-musl"
            sha="$PIN_PAY_RESPECTS_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            target="x86_64-apple-darwin"
            sha="$PIN_PAY_RESPECTS_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            target="aarch64-apple-darwin"
            sha="$PIN_PAY_RESPECTS_SHA256_DARWIN_AARCH64"
            ;;
    esac
    local asset="pay-respects-${PIN_PAY_RESPECTS_VERSION}-${target}.tar.zst"
    local url="https://github.com/iffse/pay-respects/releases/download/v${PIN_PAY_RESPECTS_VERSION}/${asset}"

    if is_dry_run; then
        log_dry "Would download $url, verify SHA256 ($sha), and install pay-respects + helper modules -> $BIN_DIR/"
        return 0
    fi

    if ! command -v zstd >/dev/null 2>&1; then
        die "zstd is required to extract $asset."
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"
    local archive_path="$tmp_dir/$asset"

    if ! download_file "$url" "$archive_path"; then
        rm -rf "$tmp_dir"
        die "Failed to download pay-respects from $url"
    fi

    if ! verify_sha256 "$archive_path" "$sha"; then
        rm -rf "$tmp_dir"
        die "SHA256 verification failed for pay-respects ($asset)"
    fi

    if ! zstd -dc "$archive_path" | tar -xf - -C "$tmp_dir"; then
        rm -rf "$tmp_dir"
        die "Failed to extract pay-respects archive ($asset)"
    fi

    local bin_name
    for bin_name in pay-respects _pay-respects-module-100-runtime-rules _pay-respects-fallback-100-request-ai; do
        if [ -f "$tmp_dir/$bin_name" ]; then
            install -m 755 "$tmp_dir/$bin_name" "$BIN_DIR/$bin_name"
        fi
    done

    if [ ! -x "$BIN_DIR/pay-respects" ]; then
        rm -rf "$tmp_dir"
        die "Binary 'pay-respects' not found inside $asset"
    fi

    rm -rf "$tmp_dir"
    log_info "Installed pay-respects -> $BIN_DIR/pay-respects"
}

install_wtf() {
    local wtf_src="$CLI_ROOT/bin/wtf"
    if [ ! -f "$wtf_src" ]; then
        die "Canonical wtf script not found: $wtf_src"
    fi
    if is_dry_run; then
        log_dry "Would install $wtf_src -> $BIN_DIR/wtf"
        install_usr_local_bin "$wtf_src" "wtf"
        return 0
    fi
    log_info "Installing wtf context utility in $BIN_DIR..."
    install -m 755 "$wtf_src" "$BIN_DIR/wtf"
    install_usr_local_bin "$BIN_DIR/wtf" "wtf"
}

for tool in "${FALLBACK_TOOLS[@]}"; do
    case "$tool" in
        zoxide)
            install_zoxide
            ;;
        lazygit)
            install_lazygit
            ;;
        tealdeer)
            install_tealdeer
            ;;
        eza)
            install_eza
            ;;
        bat)
            install_bat
            ;;
        fd)
            install_fd
            ;;
        glow)
            install_glow
            ;;
        fastfetch)
            install_fastfetch
            ;;
        cliamp)
            install_cliamp
            ;;
        pay-respects)
            install_pay_respects
            ;;
        wtf)
            install_wtf
            ;;
        *)
            log_warn "Unknown fallback tool '$tool'; skipping."
            ;;
    esac
done

log_info "Standalone tool fallbacks complete ($CLI_PROFILE profile)."
