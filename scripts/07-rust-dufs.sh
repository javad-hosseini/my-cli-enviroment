#!/usr/bin/env bash
# ==============================================================================
# 07-rust-dufs.sh - Rust/Cargo (rustup), dufs File Server & Custom Web UI
# Installs Rust/Cargo via SHA256-verified rustup-init, compiles pinned dufs
# with Cargo, and deploys root index.html to ~/.config/dufs/assets/index.html.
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

if [ "${INSTALL_RUST_DUFS:-0}" != "1" ]; then
    log_info "Skipping Rust/Cargo, dufs, and web UI setup (profile: $CLI_PROFILE)."
    exit 0
fi

if [ "${ARCH_SUPPORTED:-false}" != "true" ]; then
    die "Unsupported architecture '$ARCH' for Rust/Cargo installation (supported: x86_64, aarch64)."
fi

case "$OS_KERNEL" in
    Linux | Darwin) ;;
    *)
        die "Unsupported OS kernel '$OS_KERNEL' for Rust/Cargo installation (supported: Linux, Darwin)."
        ;;
esac

CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
export CARGO_HOME RUSTUP_HOME

DUFS_INDEX_SRC="$CLI_ROOT/index.html"
DUFS_ASSETS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/dufs/assets"
DUFS_INDEX_DEST="$DUFS_ASSETS_DIR/index.html"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"

install_rust_and_cargo() {
    if command -v rustc >/dev/null 2>&1 && command -v cargo >/dev/null 2>&1; then
        if is_dry_run; then
            log_dry "Rust and Cargo already installed (skipping rustup-init)."
        else
            log_info "Rust and Cargo already installed ($(rustc --version 2>/dev/null || printf 'rustc'), $(cargo --version 2>/dev/null || printf 'cargo'))."
        fi
        return 0
    fi

    local target=""
    local sha=""
    case "${OS_KERNEL}:${ARCH}" in
        Linux:x86_64)
            target="x86_64-unknown-linux-gnu"
            sha="$PIN_RUSTUP_SHA256_LINUX_X86_64"
            ;;
        Linux:aarch64)
            target="aarch64-unknown-linux-gnu"
            sha="$PIN_RUSTUP_SHA256_LINUX_AARCH64"
            ;;
        Darwin:x86_64)
            target="x86_64-apple-darwin"
            sha="$PIN_RUSTUP_SHA256_DARWIN_X86_64"
            ;;
        Darwin:aarch64)
            target="aarch64-apple-darwin"
            sha="$PIN_RUSTUP_SHA256_DARWIN_AARCH64"
            ;;
    esac

    local url="https://static.rust-lang.org/rustup/archive/${PIN_RUSTUP_VERSION}/${target}/rustup-init"

    if is_dry_run; then
        log_dry "Would download $url, verify SHA256 ($sha), and run rustup-init -y --no-modify-path --profile minimal --default-toolchain stable"
        return 0
    fi

    log_info "Installing Rust and Cargo via rustup-init ($PIN_RUSTUP_VERSION, $target)..."
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    local installer="$tmp_dir/rustup-init"

    if ! download_file "$url" "$installer"; then
        rm -rf "$tmp_dir"
        die "Failed to download rustup-init from $url"
    fi

    if ! verify_sha256 "$installer" "$sha"; then
        rm -rf "$tmp_dir"
        die "SHA256 verification failed for rustup-init ($target)"
    fi

    chmod +x "$installer"
    if ! "$installer" -y --no-modify-path --profile minimal --default-toolchain stable; then
        rm -rf "$tmp_dir"
        die "rustup-init failed to install Rust/Cargo toolchain."
    fi
    rm -rf "$tmp_dir"

    if ! command -v rustc >/dev/null 2>&1 || ! command -v cargo >/dev/null 2>&1; then
        die "Rust/Cargo binaries not found on PATH after rustup installation (expected in $CARGO_HOME/bin)."
    fi

    log_info "Installed Rust/Cargo ($(rustc --version), $(cargo --version))."
}

install_dufs() {
    if command -v dufs >/dev/null 2>&1; then
        if is_dry_run; then
            log_dry "dufs is already installed (skipping cargo install)."
        else
            log_info "dufs is already installed ($(dufs --version 2>/dev/null || command -v dufs))."
        fi
        return 0
    fi

    if is_dry_run; then
        log_dry "Would install dufs v${PIN_DUFS_VERSION} via: cargo install --locked --version ${PIN_DUFS_VERSION} dufs"
        return 0
    fi

    if ! command -v cc >/dev/null 2>&1 && ! command -v gcc >/dev/null 2>&1 && ! command -v clang >/dev/null 2>&1; then
        if [ "$OS_KERNEL" = "Darwin" ]; then
            die "A C compiler (clang/cc) is required to build dufs. Run 'xcode-select --install' and retry."
        else
            die "A C compiler (cc/gcc) is required to build dufs. Install build-essential (Debian/Ubuntu) or gcc (RHEL/Fedora/Arch) and retry."
        fi
    fi

    log_info "Installing dufs v${PIN_DUFS_VERSION} via Cargo (this may take a few minutes)..."
    if ! cargo install --locked --version "$PIN_DUFS_VERSION" dufs; then
        die "Failed to install dufs v${PIN_DUFS_VERSION} via Cargo."
    fi

    if ! command -v dufs >/dev/null 2>&1; then
        die "dufs binary not found on PATH after cargo install (expected in $CARGO_HOME/bin)."
    fi

    log_info "Installed dufs ($(dufs --version 2>/dev/null || printf 'v%s' "$PIN_DUFS_VERSION"))."
}

deploy_dufs_ui() {
    if [ ! -f "$DUFS_INDEX_SRC" ]; then
        die "dufs custom UI file not found: $DUFS_INDEX_SRC"
    fi
    log_info "Deploying dufs web UI to $DUFS_INDEX_DEST..."
    deploy_file "$DUFS_INDEX_SRC" "$DUFS_INDEX_DEST" "$TIMESTAMP"
}

install_rust_and_cargo
install_dufs
deploy_dufs_ui

log_info "Rust/Cargo, dufs, and web UI setup complete ($CLI_PROFILE profile)."
