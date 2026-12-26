#!/usr/bin/env bash
# ==============================================================================
# lib.sh - Shared Helper Library for my-cli-enviroment
# ==============================================================================
# Safe to source multiple times; does not mutate caller shell options.

if [ "${_CLI_LIB_LOADED:-0}" = "1" ]; then
    return 0
fi
_CLI_LIB_LOADED=1

if [ -z "${CLI_ROOT:-}" ]; then
    CLI_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
export CLI_ROOT

# Ensure user-local binary directories are on PATH for non-interactive runs
if [ -n "${HOME:-}" ]; then
    case ":${PATH:-}:" in
        *":${HOME}/bin:"*) ;;
        *) PATH="${HOME}/bin${PATH:+:${PATH}}" ;;
    esac
    case ":${PATH:-}:" in
        *":${HOME}/.local/bin:"*) ;;
        *) PATH="${HOME}/.local/bin${PATH:+:${PATH}}" ;;
    esac
    _cli_cargo_bin="${CARGO_HOME:-$HOME/.cargo}/bin"
    case ":${PATH:-}:" in
        *":${_cli_cargo_bin}:"*) ;;
        *) PATH="${_cli_cargo_bin}${PATH:+:${PATH}}" ;;
    esac
    unset _cli_cargo_bin
    export PATH
fi

# ------------------------------------------------------------------------------
# Logging
# ------------------------------------------------------------------------------
log_info() {
    printf '[+] %s\n' "$*"
}

log_warn() {
    printf '[-] Warning: %s\n' "$*" >&2
}

log_error() {
    printf '[-] Error: %s\n' "$*" >&2
}

log_dry() {
    printf '[DRY-RUN] %s\n' "$*"
}

die() {
    log_error "$*"
    exit 1
}

# ------------------------------------------------------------------------------
# CLI Parsing & Manifest Loading
# ------------------------------------------------------------------------------
parse_common_args() {
    local profile="${CLI_PROFILE:-full}"
    local dry_run="${DRY_RUN:-0}"

    while [ "$#" -gt 0 ]; do
        case "$1" in
            --profile)
                if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
                    log_error "--profile requires an argument (minimal|server|full)"
                    exit 2
                fi
                profile="$2"
                shift 2
                ;;
            --profile=*)
                profile="${1#--profile=}"
                if [ -z "$profile" ]; then
                    log_error "--profile requires an argument (minimal|server|full)"
                    exit 2
                fi
                shift
                ;;
            --dry-run)
                dry_run=1
                shift
                ;;
            -h | --help)
                if declare -F usage >/dev/null 2>&1; then
                    usage
                else
                    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
                fi
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                exit 2
                ;;
        esac
    done

    case "$profile" in
        minimal | server | full) ;;
        *)
            log_error "Invalid profile '$profile'. Valid profiles: minimal, server, full."
            exit 2
            ;;
    esac

    case "$dry_run" in
        0 | 1) ;;
        *)
            log_error "Invalid DRY_RUN value '$dry_run'. Expected 0 or 1."
            exit 2
            ;;
    esac

    CLI_PROFILE="$profile"
    DRY_RUN="$dry_run"
    export CLI_PROFILE DRY_RUN
}

load_profile_manifest() {
    local profile="${1:-${CLI_PROFILE:-full}}"
    case "$profile" in
        minimal | server | full) ;;
        *)
            log_error "Invalid profile '$profile'. Valid profiles: minimal, server, full."
            exit 2
            ;;
    esac

    local manifest="${CLI_ROOT}/manifests/profiles/${profile}.env"
    if [ ! -f "$manifest" ]; then
        die "Profile manifest not found: $manifest"
    fi
    # shellcheck source=/dev/null
    . "$manifest"
}

load_pins_manifest() {
    local pins="${CLI_ROOT}/manifests/pins.env"
    if [ ! -f "$pins" ]; then
        die "Pins manifest not found: $pins"
    fi
    # shellcheck source=/dev/null
    . "$pins"
}

# ------------------------------------------------------------------------------
# Dry-Run & Command Execution
# ------------------------------------------------------------------------------
is_dry_run() {
    [ "${DRY_RUN:-0}" = "1" ]
}

run_cmd() {
    if is_dry_run; then
        log_dry "Would run: $*"
        return 0
    fi
    "$@"
}

ensure_dir() {
    local dir="$1"
    if is_dry_run; then
        if [ ! -d "$dir" ]; then
            log_dry "Would ensure directory: $dir"
        fi
        return 0
    fi
    mkdir -p "$dir"
}

# ------------------------------------------------------------------------------
# Sudo & Proxy Preservation
# ------------------------------------------------------------------------------
init_sudo() {
    if [ "$(id -u)" -eq 0 ]; then
        SUDO=""
    elif command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    else
        log_warn "Neither running as root nor sudo available."
        SUDO=""
    fi

    local proxy_url="${HTTPS_PROXY:-${https_proxy:-${HTTP_PROXY:-${http_proxy:-}}}}"
    SUDO_PRESERVE_ENV=""
    if [ -n "$proxy_url" ]; then
        export HTTP_PROXY="${HTTP_PROXY:-${http_proxy:-$proxy_url}}"
        export HTTPS_PROXY="${HTTPS_PROXY:-${https_proxy:-$proxy_url}}"
        export http_proxy="${http_proxy:-${HTTP_PROXY:-$proxy_url}}"
        export https_proxy="${https_proxy:-${HTTPS_PROXY:-$proxy_url}}"
        local no_proxy_val="${NO_PROXY:-${no_proxy:-}}"
        if [ -n "$no_proxy_val" ]; then
            export NO_PROXY="$no_proxy_val"
            export no_proxy="$no_proxy_val"
        fi
        SUDO_PRESERVE_ENV="HTTP_PROXY,HTTPS_PROXY,http_proxy,https_proxy,NO_PROXY,no_proxy"
    fi

    export SUDO SUDO_PRESERVE_ENV
}

run_sudo() {
    if is_dry_run; then
        log_dry "Would run (privileged): $*"
        return 0
    fi

    if [ -z "${SUDO+x}" ]; then
        init_sudo
    fi

    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    elif [ "${SUDO:-}" = "sudo" ] && [ -n "${SUDO_PRESERVE_ENV:-}" ]; then
        sudo --preserve-env="$SUDO_PRESERVE_ENV" "$@"
    elif [ "${SUDO:-}" = "sudo" ]; then
        sudo "$@"
    else
        log_error "Privileged execution required for ($*), but neither root nor sudo is available."
        return 1
    fi
}

# ------------------------------------------------------------------------------
# Networking, Checksums & Pinned Git Clones
# ------------------------------------------------------------------------------
download_file() {
    local url="$1"
    local dest="$2"
    if is_dry_run; then
        log_dry "Would download $url -> $dest"
        return 0
    fi

    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --connect-timeout 15 --retry 2 -o "$dest" "$url"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        log_error "Neither curl nor wget is available to download: $url"
        return 1
    fi
}

sha256_file() {
    local file="$1"
    if [ ! -f "$file" ]; then
        log_error "File not found for SHA256 calculation: $file"
        return 1
    fi

    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file" | awk '{print tolower($1)}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file" | awk '{print tolower($1)}'
    else
        log_error "Neither sha256sum nor shasum is available."
        return 1
    fi
}

verify_sha256() {
    local file="$1"
    local expected="$2"
    if is_dry_run; then
        log_dry "Would verify SHA256 of $file"
        return 0
    fi

    local expected_lower
    expected_lower="$(printf '%s' "$expected" | tr '[:upper:]' '[:lower:]')"
    if [ -z "$expected_lower" ]; then
        log_error "Empty expected SHA256 for $file"
        return 1
    fi

    local actual
    actual="$(sha256_file "$file")" || return 1
    if [ "$actual" != "$expected_lower" ]; then
        log_error "SHA256 mismatch for $file (expected: $expected_lower, actual: $actual)"
        return 1
    fi
    return 0
}

verify_checksum_from_file() {
    local file="$1"
    local checksums_file="$2"
    local asset_name="$3"
    if is_dry_run; then
        log_dry "Would verify SHA256 of $file against $checksums_file ($asset_name)"
        return 0
    fi

    if [ ! -f "$checksums_file" ]; then
        log_error "Checksums file not found: $checksums_file"
        return 1
    fi

    local expected
    expected="$(awk -v asset="$asset_name" '
        {
            gsub(/\r/, "", $2)
            if ($2 == asset || $2 == "*" asset || $2 == "./" asset) {
                print $1
                exit
            }
        }
    ' "$checksums_file")"

    if [ -z "$expected" ]; then
        log_error "Checksum entry not found for '$asset_name' in $checksums_file"
        return 1
    fi

    verify_sha256 "$file" "$expected"
}

clone_pinned() {
    local repo_url="$1"
    local ref_or_sha="$2"
    local dest_dir="$3"

    if is_dry_run; then
        log_dry "Would clone $repo_url @ $ref_or_sha -> $dest_dir"
        return 0
    fi

    if [ -e "$dest_dir" ]; then
        log_info "Already exists, skipping clone: $dest_dir"
        return 0
    fi

    local parent_dir
    parent_dir="$(dirname "$dest_dir")"
    mkdir -p "$parent_dir"

    local tmp_dir
    tmp_dir="$(mktemp -d "$parent_dir/.clone.XXXXXX")"
    local rc=0

    if [[ "$ref_or_sha" =~ ^[0-9a-fA-F]{40}$ ]]; then
        if git init -q "$tmp_dir" &&
            git -C "$tmp_dir" remote add origin "$repo_url" &&
            git -C "$tmp_dir" fetch -q --depth=1 origin "$ref_or_sha" &&
            git -C "$tmp_dir" checkout -q FETCH_HEAD; then
            mv "$tmp_dir" "$dest_dir" || rc=$?
        else
            rc=1
        fi
    else
        if git clone -q --depth=1 --branch "$ref_or_sha" "$repo_url" "$tmp_dir"; then
            mv "$tmp_dir" "$dest_dir" || rc=$?
        else
            rc=1
        fi
    fi

    if [ "$rc" -ne 0 ]; then
        rm -rf "$tmp_dir"
        log_error "Failed to clone $repo_url @ $ref_or_sha -> $dest_dir"
        return "$rc"
    fi
    return 0
}

# ------------------------------------------------------------------------------
# Idempotent File Deployment
# ------------------------------------------------------------------------------
files_identical() {
    local src="$1"
    local dest="$2"
    if command -v cmp >/dev/null 2>&1; then
        cmp -s "$src" "$dest"
    else
        local src_hash
        local dest_hash
        src_hash="$(sha256_file "$src")" || return 1
        dest_hash="$(sha256_file "$dest")" || return 1
        [ "$src_hash" = "$dest_hash" ]
    fi
}

deploy_file() {
    local src="$1"
    local dest="$2"
    local timestamp
    timestamp="${3:-$(date +%Y%m%d_%H%M%S)}"

    if [ ! -f "$src" ]; then
        log_error "Source file not found: $src"
        return 1
    fi

    if is_dry_run; then
        if [ -f "$dest" ] && files_identical "$src" "$dest"; then
            log_dry "Unchanged: $dest"
        elif [ -f "$dest" ]; then
            log_dry "Would backup $dest -> ${dest}.bak.${timestamp} and copy $src"
        else
            log_dry "Would copy $src -> $dest"
        fi
        return 0
    fi

    if [ -f "$dest" ] && files_identical "$src" "$dest"; then
        log_info "Unchanged: $dest"
        return 0
    fi

    mkdir -p "$(dirname "$dest")"
    if [ -f "$dest" ]; then
        cp "$dest" "${dest}.bak.${timestamp}"
        log_info "Backed up $dest -> ${dest}.bak.${timestamp}"
    fi
    cp "$src" "$dest"
    log_info "Deployed $dest"
}
