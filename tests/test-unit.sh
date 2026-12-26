#!/usr/bin/env bash
# ==============================================================================
# test-unit.sh - Self-Contained Black-Box Unit & Contract Tests
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLI_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

PASSED=0
FAILED=0

TMP_ROOT="$(mktemp -d)"
# shellcheck disable=SC2329
cleanup() {
    rm -rf "$TMP_ROOT"
}
trap cleanup EXIT

pass_test() {
    printf '  \033[32m✔\033[0m %s\n' "$1"
    PASSED=$((PASSED + 1))
}

fail_test() {
    printf '  \033[31m✘\033[0m %s\n' "$1"
    if [ -n "${2:-}" ]; then
        printf '      %s\n' "$2"
    fi
    FAILED=$((FAILED + 1))
}

make_isolated_home() {
    local d
    d="$(mktemp -d "$TMP_ROOT/home.XXXXXX")"
    printf '%s\n' "$d"
}

create_mock_uname() {
    local bin_dir="$1"
    local mock_arch="$2"
    local mock_sys="${3:-}"
    local real_uname
    real_uname="$(command -v uname)"

    cat >"$bin_dir/uname" <<EOF
#!/usr/bin/env bash
case "\${1:-}" in
    -m)
        printf '%s\n' "$mock_arch"
        ;;
    -s)
        if [ -n "$mock_sys" ]; then
            printf '%s\n' "$mock_sys"
        else
            "$real_uname" -s
        fi
        ;;
    *)
        "$real_uname" "\$@"
        ;;
esac
EOF
    chmod +x "$bin_dir/uname"
}

# ==============================================================================
# 1. --dry-run across install*.sh and minimal|server|full
# ==============================================================================
test_dry_run_entrypoints() {
    printf '[1/9] Testing --dry-run across entrypoints and profiles...\n'
    local entry profile tmp_home out rc created
    for entry in install.sh install-debian.sh install-redhat.sh; do
        for profile in minimal server full; do
            tmp_home="$(make_isolated_home)"
            out="$(
                env -u CLI_PROFILE -u DRY_RUN \
                    HOME="$tmp_home" \
                    XDG_CONFIG_HOME="$tmp_home/.config" \
                    XDG_CACHE_HOME="$tmp_home/.cache" \
                    XDG_DATA_HOME="$tmp_home/.local/share" \
                    bash "$CLI_ROOT/$entry" --dry-run --profile "$profile" 2>&1
            )"
            rc=$?
            created="$(find "$tmp_home" -mindepth 1 2>/dev/null || true)"
            if [ "$rc" -eq 0 ] && [ -z "$created" ]; then
                pass_test "$entry --dry-run --profile $profile (exit 0, isolated HOME untouched)"
            else
                fail_test "$entry --dry-run --profile $profile" "rc=$rc created='$created' out=$(printf '%s' "$out" | tail -n 3)"
            fi
        done
    done
}

# ==============================================================================
# 2. Invalid CLI flags and --profile validation (exit 2)
# ==============================================================================
test_cli_argument_validation() {
    printf '[2/9] Testing CLI flag and profile validation...\n'
    local script rc tmp_home
    tmp_home="$(make_isolated_home)"

    for script in install.sh install-debian.sh install-redhat.sh scripts/07-rust-dufs.sh tests/verify.sh; do
        rc=0
        HOME="$tmp_home" bash "$CLI_ROOT/$script" --profile foo >/dev/null 2>&1 || rc=$?
        if [ "$rc" -eq 2 ]; then
            pass_test "$script --profile foo exits 2"
        else
            fail_test "$script --profile foo exits 2" "got rc=$rc"
        fi

        rc=0
        HOME="$tmp_home" bash "$CLI_ROOT/$script" --bogus >/dev/null 2>&1 || rc=$?
        if [ "$rc" -eq 2 ]; then
            pass_test "$script --bogus exits 2"
        else
            fail_test "$script --bogus exits 2" "got rc=$rc"
        fi

        rc=0
        HOME="$tmp_home" bash "$CLI_ROOT/$script" --help >/dev/null 2>&1 || rc=$?
        if [ "$rc" -eq 0 ]; then
            pass_test "$script --help exits 0"
        else
            fail_test "$script --help exits 0" "got rc=$rc"
        fi
    done
}

# ==============================================================================
# 3. 03-tools-fallback.sh unsupported architecture guard
# ==============================================================================
test_fallback_unsupported_arch() {
    printf '[3/9] Testing 03-tools-fallback.sh unsupported architecture rejection...\n'
    local arch mock_bin tmp_home out rc
    for arch in armv7l s390x; do
        mock_bin="$(mktemp -d "$TMP_ROOT/mock-arch.XXXXXX")"
        tmp_home="$(make_isolated_home)"
        create_mock_uname "$mock_bin" "$arch" "Linux"

        rc=0
        out="$(
            HOME="$tmp_home" \
                PATH="$mock_bin:$PATH" \
                bash "$CLI_ROOT/scripts/03-tools-fallback.sh" --profile server 2>&1
        )" || rc=$?

        if [ "$rc" -ne 0 ] && grep -qi "unsupported architecture" <<<"$out"; then
            pass_test "03-tools-fallback.sh rejects $arch (rc=$rc)"
        else
            fail_test "03-tools-fallback.sh rejects $arch" "rc=$rc out=$out"
        fi
    done
}

# ==============================================================================
# 4. 05-deploy-dotfiles.sh & 06-tmux-powerline.sh idempotency & backups
# ==============================================================================
test_dotfiles_and_tmux_idempotency() {
    printf '[4/9] Testing 05-deploy-dotfiles.sh & 06-tmux-powerline.sh idempotency...\n'
    local tmp_home mock_bin xdg_cfg rc bak_count bak_files

    tmp_home="$(make_isolated_home)"
    xdg_cfg="$tmp_home/.config"
    mock_bin="$(mktemp -d "$TMP_ROOT/mock-dotfiles.XXXXXX")"

    cat >"$mock_bin/chsh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
    cat >"$mock_bin/tmux" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
    chmod +x "$mock_bin/chsh" "$mock_bin/tmux"

    # Run 05 first time
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/05-deploy-dotfiles.sh" --profile server >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] &&
        [ -f "$tmp_home/.zshrc" ] &&
        [ -f "$tmp_home/.p10k.zsh" ] &&
        [ -f "$tmp_home/.tmux.conf" ] &&
        [ "$(cat "$xdg_cfg/my-cli-env/profile" 2>/dev/null)" = "server" ] &&
        [ "$bak_count" -eq 0 ]; then
        pass_test "05-deploy-dotfiles.sh 1st run deploys dotfiles & profile with 0 backups"
    else
        fail_test "05-deploy-dotfiles.sh 1st run" "rc=$rc bak_count=$bak_count"
    fi

    # Run 05 second time (unchanged files -> 0 backups)
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/05-deploy-dotfiles.sh" --profile server >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && [ "$bak_count" -eq 0 ]; then
        pass_test "05-deploy-dotfiles.sh 2nd run with unchanged files creates 0 backups"
    else
        fail_test "05-deploy-dotfiles.sh 2nd run" "rc=$rc bak_count=$bak_count"
    fi

    # Modify ~/.zshrc and run 05 again -> creates 1 backup before overwriting
    printf '\n# modified test marker\n' >>"$tmp_home/.zshrc"
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/05-deploy-dotfiles.sh" --profile server >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '.zshrc.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && [ "$bak_count" -eq 1 ] &&
        cmp -s "$CLI_ROOT/dotfiles/zshrc" "$tmp_home/.zshrc"; then
        pass_test "05-deploy-dotfiles.sh backs up modified ~/.zshrc and restores canonical content"
    else
        fail_test "05-deploy-dotfiles.sh modified backup" "rc=$rc bak_count=$bak_count"
    fi

    # Pre-seed dummy TPM & tmux-powerline for offline 06-tmux-powerline.sh testing
    rm -f "$tmp_home/.zshrc.bak."*
    mkdir -p "$tmp_home/.tmux/plugins/tpm/bin" "$tmp_home/.tmux/plugins/tmux-powerline"
    cat >"$tmp_home/.tmux/plugins/tpm/tpm" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
    cat >"$tmp_home/.tmux/plugins/tpm/bin/install_plugins" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
    cat >"$tmp_home/.tmux/plugins/tmux-powerline/powerline.sh" <<'EOF'
#!/usr/bin/env bash
printf 'status-%s\n' "${1:-ok}"
EOF
    cat >"$tmp_home/.tmux/plugins/tmux-powerline/generate_config.sh" <<'EOF'
#!/usr/bin/env bash
mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline"
touch "${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/config.sh.default"
EOF
    touch "$tmp_home/.tmux/plugins/tmux-powerline/main.tmux" \
        "$tmp_home/.tmux/plugins/tmux-powerline/doctor.sh"
    chmod +x \
        "$tmp_home/.tmux/plugins/tpm/tpm" \
        "$tmp_home/.tmux/plugins/tpm/bin/install_plugins" \
        "$tmp_home/.tmux/plugins/tmux-powerline/powerline.sh" \
        "$tmp_home/.tmux/plugins/tmux-powerline/generate_config.sh"

    # Run 06 first time
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/06-tmux-powerline.sh" --profile full >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] &&
        [ -f "$xdg_cfg/tmux-powerline/config.sh" ] &&
        [ -f "$xdg_cfg/tmux-powerline/themes/modern-dark.sh" ] &&
        [ "$bak_count" -eq 0 ]; then
        pass_test "06-tmux-powerline.sh 1st run deploys configs & modern-dark.sh with 0 backups"
    else
        fail_test "06-tmux-powerline.sh 1st run" "rc=$rc bak_count=$bak_count"
    fi

    # Run 06 second time (unchanged -> 0 backups)
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/06-tmux-powerline.sh" --profile full >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && [ "$bak_count" -eq 0 ]; then
        pass_test "06-tmux-powerline.sh 2nd run with unchanged files creates 0 backups"
    else
        fail_test "06-tmux-powerline.sh 2nd run" "rc=$rc bak_count=$bak_count"
    fi

    # Modify modern-dark.sh and re-run 06 -> creates modern-dark.sh.bak.* before overwriting
    printf '\n# custom theme edit\n' >>"$xdg_cfg/tmux-powerline/themes/modern-dark.sh"
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/06-tmux-powerline.sh" --profile full >/dev/null 2>&1 || rc=$?
    bak_files="$(find "$xdg_cfg/tmux-powerline/themes" -name 'modern-dark.sh.bak.*' 2>/dev/null || true)"
    if [ "$rc" -eq 0 ] &&
        [ -n "$bak_files" ] &&
        cmp -s "$CLI_ROOT/dotfiles/tmux-powerline/themes/modern-dark.sh" "$xdg_cfg/tmux-powerline/themes/modern-dark.sh"; then
        pass_test "06-tmux-powerline.sh backs up modified modern-dark.sh before overwriting"
    else
        fail_test "06-tmux-powerline.sh modern-dark.sh backup" "rc=$rc bak_files='$bak_files'"
    fi

    # Regression (AlmaLinux 9): deploy_file idempotency & backup when cmp is absent from PATH
    local no_cmp_bin no_cmp_dir bash_bin tool_name tool_path
    no_cmp_bin="$(mktemp -d "$TMP_ROOT/no-cmp-bin.XXXXXX")"
    no_cmp_dir="$(mktemp -d "$TMP_ROOT/no-cmp-dir.XXXXXX")"
    bash_bin="$(command -v bash)"
    for tool_name in cp mkdir dirname date awk sha256sum shasum; do
        if tool_path="$(command -v "$tool_name" 2>/dev/null)"; then
            ln -s "$tool_path" "$no_cmp_bin/$tool_name"
        fi
    done

    printf 'alpha\n' >"$no_cmp_dir/src.txt"
    printf 'alpha\n' >"$no_cmp_dir/dest.txt"

    rc=0
    env -i HOME="$no_cmp_dir" PATH="$no_cmp_bin" "$bash_bin" -euo pipefail -s -- \
        "$CLI_ROOT/scripts/lib.sh" "$no_cmp_dir/src.txt" "$no_cmp_dir/dest.txt" <<'EOF' >/dev/null 2>&1 || rc=$?
source "$1"
deploy_file "$2" "$3" "20260101_000000"
EOF
    bak_count="$(find "$no_cmp_dir" -name 'dest.txt.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && [ "$bak_count" -eq 0 ]; then
        pass_test "deploy_file skips backup on unchanged file when cmp is absent"
    else
        fail_test "deploy_file unchanged without cmp" "rc=$rc bak_count=$bak_count"
    fi

    printf 'beta\n' >"$no_cmp_dir/dest.txt"
    rc=0
    env -i HOME="$no_cmp_dir" PATH="$no_cmp_bin" "$bash_bin" -euo pipefail -s -- \
        "$CLI_ROOT/scripts/lib.sh" "$no_cmp_dir/src.txt" "$no_cmp_dir/dest.txt" <<'EOF' >/dev/null 2>&1 || rc=$?
source "$1"
deploy_file "$2" "$3" "20260101_000001"
EOF
    bak_count="$(find "$no_cmp_dir" -name 'dest.txt.bak.20260101_000001' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && [ "$bak_count" -eq 1 ] &&
        [ "$(cat "$no_cmp_dir/dest.txt" 2>/dev/null)" = "alpha" ]; then
        pass_test "deploy_file backs up and overwrites modified file when cmp is absent"
    else
        fail_test "deploy_file modified without cmp" "rc=$rc bak_count=$bak_count"
    fi
}

# ==============================================================================
# 5. bin/wtf offline & uptime fallback behavior
# ==============================================================================
test_bin_wtf() {
    printf '[5/9] Testing bin/wtf offline mode & uptime fallback...\n'
    local mock_bin out err_file rc

    err_file="$TMP_ROOT/wtf.err"
    rc=0
    out="$(WTF_OFFLINE=1 bash "$CLI_ROOT/bin/wtf" 2>"$err_file")" || rc=$?
    if [ "$rc" -eq 0 ] &&
        [ ! -s "$err_file" ] &&
        grep -q "=== Server Context ===" <<<"$out" &&
        grep -q "Public IP:[[:space:]]*N/A" <<<"$out"; then
        pass_test "bin/wtf WTF_OFFLINE=1 exits 0 with clean stderr and Public IP N/A"
    else
        fail_test "bin/wtf WTF_OFFLINE=1" "rc=$rc err=$(cat "$err_file")"
    fi

    # Mock uptime where `uptime -p` fails and `uptime` prints classic multi-day output
    mock_bin="$(mktemp -d "$TMP_ROOT/mock-wtf.XXXXXX")"
    cat >"$mock_bin/uptime" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = "-p" ]; then
    exit 1
fi
printf ' 12:34:56 up 2 days,  3:45,  1 user,  load average: 0.10, 0.05, 0.01\n'
EOF
    chmod +x "$mock_bin/uptime"

    rc=0
    out="$(WTF_OFFLINE=1 PATH="$mock_bin:$PATH" bash "$CLI_ROOT/bin/wtf" 2>"$err_file")" || rc=$?
    if [ "$rc" -eq 0 ] &&
        [ ! -s "$err_file" ] &&
        grep -q "Uptime:[[:space:]]*2 days" <<<"$out"; then
        pass_test "bin/wtf uptime fallback handles non-GNU uptime without awk/grep errors"
    else
        fail_test "bin/wtf uptime fallback" "rc=$rc err=$(cat "$err_file") out=$out"
    fi

    # Mock uptime failing completely -> N/A
    cat >"$mock_bin/uptime" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
    chmod +x "$mock_bin/uptime"

    rc=0
    out="$(WTF_OFFLINE=1 PATH="$mock_bin:$PATH" bash "$CLI_ROOT/bin/wtf" 2>"$err_file")" || rc=$?
    if [ "$rc" -eq 0 ] &&
        [ ! -s "$err_file" ] &&
        grep -q "Uptime:[[:space:]]*N/A" <<<"$out"; then
        pass_test "bin/wtf handles unavailable uptime gracefully (N/A)"
    else
        fail_test "bin/wtf unavailable uptime" "rc=$rc err=$(cat "$err_file")"
    fi
}

# ==============================================================================
# 6. dotfiles/zshrc siktir alias logic (stripped PATH, pkill, killall)
# ==============================================================================
test_zshrc_siktir_alias() {
    printf '[6/9] Testing dotfiles/zshrc siktir alias resolution...\n'
    if ! command -v zsh >/dev/null 2>&1; then
        fail_test "zsh is required to test dotfiles/zshrc siktir alias"
        return 0
    fi

    local zsh_bin tmp_home empty_bin pkill_bin killall_bin alias_out
    zsh_bin="$(command -v zsh)"
    tmp_home="$(make_isolated_home)"

    # Case A: neither killall nor pkill on PATH -> siktir must NOT be defined
    empty_bin="$(mktemp -d "$TMP_ROOT/empty-bin.XXXXXX")"
    alias_out="$(
        env -i HOME="$tmp_home" PATH="$empty_bin" "$zsh_bin" -s -- "$CLI_ROOT/dotfiles/zshrc" <<'EOF'
source "$1"
alias siktir 2>/dev/null || true
EOF
    )"
    if [ -z "$alias_out" ]; then
        pass_test "dotfiles/zshrc does not define siktir when neither killall nor pkill exists"
    else
        fail_test "dotfiles/zshrc stripped PATH defined siktir unexpectedly" "alias_out='$alias_out'"
    fi

    # Case B: only pkill on PATH -> siktir=pkill
    pkill_bin="$(mktemp -d "$TMP_ROOT/pkill-bin.XXXXXX")"
    printf '#!/usr/bin/env sh\nexit 0\n' >"$pkill_bin/pkill"
    chmod +x "$pkill_bin/pkill"
    alias_out="$(
        env -i HOME="$tmp_home" PATH="$pkill_bin" "$zsh_bin" -s -- "$CLI_ROOT/dotfiles/zshrc" <<'EOF'
source "$1"
alias siktir 2>/dev/null || true
EOF
    )"
    if grep -qE "^siktir='?pkill'?$" <<<"$alias_out"; then
        pass_test "dotfiles/zshrc aliases siktir=pkill when only pkill is available"
    else
        fail_test "dotfiles/zshrc pkill fallback" "alias_out='$alias_out'"
    fi

    # Case C: killall on PATH -> siktir=killall
    killall_bin="$(mktemp -d "$TMP_ROOT/killall-bin.XXXXXX")"
    printf '#!/usr/bin/env sh\nexit 0\n' >"$killall_bin/killall"
    chmod +x "$killall_bin/killall"
    alias_out="$(
        env -i HOME="$tmp_home" PATH="$killall_bin" "$zsh_bin" -s -- "$CLI_ROOT/dotfiles/zshrc" <<'EOF'
source "$1"
alias siktir 2>/dev/null || true
EOF
    )"
    if grep -qE "^siktir='?killall'?$" <<<"$alias_out"; then
        pass_test "dotfiles/zshrc aliases siktir=killall when killall is available"
    else
        fail_test "dotfiles/zshrc killall alias" "alias_out='$alias_out'"
    fi
}

# ==============================================================================
# 7. 00-detect-os.sh missing /etc/os-release, Darwin, and ARCH normalization
# ==============================================================================
test_detect_os() {
    printf '[7/9] Testing 00-detect-os.sh Darwin, missing os-release & ARCH normalization...\n'
    local mock_bin detect_tmp rc out

    # Direct host run under strict mode
    rc=0
    out="$(
        bash -euo pipefail -s -- "$CLI_ROOT/scripts/00-detect-os.sh" <<'EOF' 2>&1
source "$1"
printf '%s|%s|%s|%s|%s\n' "$OS_KERNEL" "$ARCH" "$ARCH_SUPPORTED" "$DISTRO_FAMILY" "$PKG_MANAGER"
EOF
    )" || rc=$?
    if [ "$rc" -eq 0 ]; then
        pass_test "00-detect-os.sh runs cleanly on host under set -euo pipefail"
    else
        fail_test "00-detect-os.sh host run" "rc=$rc out=$out"
    fi

    # Isolated copy pointing /etc/os-release at nonexistent path to test macOS/Darwin & missing file
    detect_tmp="$(mktemp -d "$TMP_ROOT/detect-os.XXXXXX")"
    ln -s "$CLI_ROOT/scripts/lib.sh" "$detect_tmp/lib.sh"
    sed "s|/etc/os-release|$detect_tmp/nonexistent-os-release|g" \
        "$CLI_ROOT/scripts/00-detect-os.sh" >"$detect_tmp/00-detect-os.sh"

    mock_bin="$(mktemp -d "$TMP_ROOT/mock-darwin.XXXXXX")"
    create_mock_uname "$mock_bin" "arm64" "Darwin"
    rc=0
    out="$(
        PATH="$mock_bin:$PATH" bash -euo pipefail -s -- "$detect_tmp/00-detect-os.sh" <<'EOF' 2>&1
source "$1" >/dev/null
printf '%s|%s|%s|%s|%s\n' "$OS_KERNEL" "$ARCH" "$ARCH_SUPPORTED" "$DISTRO" "$PKG_MANAGER"
EOF
    )" || rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "Darwin|aarch64|true|macos|brew" ]; then
        pass_test "00-detect-os.sh detects Darwin arm64 -> macos/brew/aarch64 when /etc/os-release is missing"
    else
        fail_test "00-detect-os.sh Darwin detection" "rc=$rc out='$out'"
    fi

    # Missing /etc/os-release on unknown Linux/arch
    create_mock_uname "$mock_bin" "armv7l" "Linux"
    rc=0
    out="$(
        PATH="$mock_bin:$PATH" bash -euo pipefail -s -- "$detect_tmp/00-detect-os.sh" <<'EOF' 2>&1
source "$1" >/dev/null 2>&1
printf '%s|%s|%s|%s\n' "$ARCH" "$ARCH_SUPPORTED" "$DISTRO" "$PKG_MANAGER"
EOF
    )" || rc=$?
    if [ "$rc" -eq 0 ] && [ "$out" = "armv7l|false|unknown|unknown" ]; then
        pass_test "00-detect-os.sh marks armv7l ARCH_SUPPORTED=false and missing os-release unknown"
    else
        fail_test "00-detect-os.sh armv7l/unknown detection" "rc=$rc out='$out'"
    fi
}

# ==============================================================================
# 8. manifests/pins.env & 01-packages-debian.sh security contracts
# ==============================================================================
test_pins_and_debian_https() {
    printf '[8/9] Testing manifests/pins.env integrity & https://deb.gierens.de...\n'
    local rc bad_pins

    bad_pins="$(
        bash -euo pipefail -s -- "$CLI_ROOT/manifests/pins.env" <<'EOF' 2>&1
source "$1"
while IFS="=" read -r var _; do
    val="${!var:-}"
    if [ -z "$val" ]; then
        printf "empty:%s\n" "$var"
    fi
    case "$var" in
        *_SHA256*)
            if ! [[ "$val" =~ ^[0-9a-f]{64}$ ]]; then
                printf "bad_sha256:%s=%s\n" "$var" "$val"
            fi
            ;;
        PIN_OMZ_REF|PIN_TPM_REF|PIN_P10K_MEDIA_REF)
            if ! [[ "$val" =~ ^[0-9a-f]{40}$ ]]; then
                printf "bad_commit:%s=%s\n" "$var" "$val"
            fi
            ;;
    esac
done < <(grep -E "^PIN_[A-Z0-9_]+=" "$1")
EOF
    )"
    rc=$?
    if [ "$rc" -eq 0 ] && [ -z "$bad_pins" ]; then
        pass_test "manifests/pins.env has non-empty pins, 40-char commit SHAs, and valid 64-char SHA256 hashes"
    else
        fail_test "manifests/pins.env validation" "rc=$rc issues='$bad_pins'"
    fi

    if grep -q "https://deb.gierens.de" "$CLI_ROOT/scripts/01-packages-debian.sh" &&
        ! grep -q "http://deb.gierens.de" "$CLI_ROOT/scripts/01-packages-debian.sh"; then
        pass_test "01-packages-debian.sh uses https://deb.gierens.de (no http://)"
    else
        fail_test "01-packages-debian.sh https://deb.gierens.de check"
    fi
}

# ==============================================================================
# 9. tests/verify.sh profile resolution precedence
# ==============================================================================
test_verify_profile_precedence() {
    printf '[9/9] Testing tests/verify.sh profile precedence...\n'
    local tmp_home xdg_cfg out

    tmp_home="$(make_isolated_home)"
    xdg_cfg="$tmp_home/.config"
    mkdir -p "$xdg_cfg/my-cli-env"

    # 1. Default -> full
    out="$(env -u CLI_PROFILE HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" \
        bash "$CLI_ROOT/tests/verify.sh" 2>&1 | head -n 3 || true)"
    if grep -q "(profile: full)" <<<"$out"; then
        pass_test "verify.sh defaults to profile: full"
    else
        fail_test "verify.sh default profile" "out=$out"
    fi

    # 2. Persisted profile -> minimal
    printf 'minimal\n' >"$xdg_cfg/my-cli-env/profile"
    out="$(env -u CLI_PROFILE HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" \
        bash "$CLI_ROOT/tests/verify.sh" 2>&1 | head -n 3 || true)"
    if grep -q "(profile: minimal)" <<<"$out"; then
        pass_test "verify.sh uses persisted profile (minimal) when CLI_PROFILE is unset"
    else
        fail_test "verify.sh persisted profile" "out=$out"
    fi

    # 3. Exported CLI_PROFILE overrides persisted profile
    out="$(CLI_PROFILE=server HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" \
        bash "$CLI_ROOT/tests/verify.sh" 2>&1 | head -n 3 || true)"
    if grep -q "(profile: server)" <<<"$out"; then
        pass_test "verify.sh exported CLI_PROFILE=server overrides persisted minimal"
    else
        fail_test "verify.sh env override" "out=$out"
    fi

    # 4. CLI --profile overrides exported CLI_PROFILE and persisted profile
    out="$(CLI_PROFILE=minimal HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" \
        bash "$CLI_ROOT/tests/verify.sh" --profile full 2>&1 | head -n 3 || true)"
    if grep -q "(profile: full)" <<<"$out"; then
        pass_test "verify.sh --profile full overrides env and persisted profile"
    else
        fail_test "verify.sh CLI override" "out=$out"
    fi
}

# ==============================================================================
# 10. 07-rust-dufs.sh profile gating, dry-run, arch check & UI idempotency
# ==============================================================================
test_rust_dufs() {
    printf '[10/10] Testing 07-rust-dufs.sh gating, --dry-run, arch rejection & UI idempotency...\n'
    local tmp_home xdg_cfg mock_bin out rc bak_count created profile

    # 1. minimal profile skips cleanly without modifying HOME
    tmp_home="$(make_isolated_home)"
    rc=0
    out="$(
        HOME="$tmp_home" XDG_CONFIG_HOME="$tmp_home/.config" \
            bash "$CLI_ROOT/scripts/07-rust-dufs.sh" --profile minimal 2>&1
    )" || rc=$?
    created="$(find "$tmp_home" -mindepth 1 2>/dev/null || true)"
    if [ "$rc" -eq 0 ] && [ -z "$created" ] && grep -qi "skipping" <<<"$out"; then
        pass_test "07-rust-dufs.sh --profile minimal skips cleanly"
    else
        fail_test "07-rust-dufs.sh --profile minimal skip" "rc=$rc created='$created' out='$out'"
    fi

    # 2. --dry-run on server and full touches nothing and plans rustup-init, cargo, index.html
    local clean_bin util util_path
    clean_bin="$(mktemp -d "$TMP_ROOT/clean-bin.XXXXXX")"
    for util in bash dirname mkdir uname id date cmp sha256sum find tr head wc cat grep sed awk env; do
        util_path="$(command -v "$util" 2>/dev/null || true)"
        if [ -n "$util_path" ]; then
            ln -sf "$util_path" "$clean_bin/$util"
        fi
    done

    for profile in server full; do
        tmp_home="$(make_isolated_home)"
        rc=0
        out="$(
            HOME="$tmp_home" XDG_CONFIG_HOME="$tmp_home/.config" \
                CARGO_HOME="$tmp_home/.cargo" RUSTUP_HOME="$tmp_home/.rustup" \
                PATH="$clean_bin" \
                bash "$CLI_ROOT/scripts/07-rust-dufs.sh" --dry-run --profile "$profile" 2>&1
        )" || rc=$?
        created="$(find "$tmp_home" -mindepth 1 2>/dev/null || true)"
        if [ "$rc" -eq 0 ] && [ -z "$created" ] &&
            grep -q "rustup-init" <<<"$out" &&
            grep -q "cargo install --locked" <<<"$out" &&
            grep -q "index.html" <<<"$out"; then
            pass_test "07-rust-dufs.sh --dry-run --profile $profile (exit 0, isolated HOME untouched)"
        else
            fail_test "07-rust-dufs.sh --dry-run --profile $profile" "rc=$rc created='$created' out='$out'"
        fi
    done

    # 3. Unsupported architecture rejected
    mock_bin="$(mktemp -d "$TMP_ROOT/mock-rust-arch.XXXXXX")"
    tmp_home="$(make_isolated_home)"
    create_mock_uname "$mock_bin" "armv7l" "Linux"
    rc=0
    out="$(
        HOME="$tmp_home" PATH="$mock_bin:$PATH" \
            bash "$CLI_ROOT/scripts/07-rust-dufs.sh" --profile server 2>&1
    )" || rc=$?
    if [ "$rc" -ne 0 ] && grep -qi "unsupported architecture" <<<"$out"; then
        pass_test "07-rust-dufs.sh rejects unsupported architecture armv7l (rc=$rc)"
    else
        fail_test "07-rust-dufs.sh unsupported architecture check" "rc=$rc out='$out'"
    fi

    # 4. Idempotent index.html deployment with mock rustc/cargo/dufs
    tmp_home="$(make_isolated_home)"
    xdg_cfg="$tmp_home/.config"
    mock_bin="$(mktemp -d "$TMP_ROOT/mock-dufs.XXXXXX")"
    for tool in rustc cargo dufs; do
        cat >"$mock_bin/$tool" <<EOF
#!/usr/bin/env bash
printf '%s mock 1.0.0\n' "$tool"
EOF
        chmod +x "$mock_bin/$tool"
    done

    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/07-rust-dufs.sh" --profile server >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && cmp -s "$CLI_ROOT/index.html" "$xdg_cfg/dufs/assets/index.html" && [ "$bak_count" -eq 0 ]; then
        pass_test "07-rust-dufs.sh 1st run deploys index.html with 0 backups"
    else
        fail_test "07-rust-dufs.sh 1st run" "rc=$rc bak_count=$bak_count"
    fi

    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/07-rust-dufs.sh" --profile server >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && [ "$bak_count" -eq 0 ]; then
        pass_test "07-rust-dufs.sh 2nd run with unchanged index.html creates 0 backups"
    else
        fail_test "07-rust-dufs.sh 2nd run idempotency" "rc=$rc bak_count=$bak_count"
    fi

    printf '<!-- modified -->\n' >"$xdg_cfg/dufs/assets/index.html"
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" PATH="$mock_bin:$PATH" \
        bash "$CLI_ROOT/scripts/07-rust-dufs.sh" --profile server >/dev/null 2>&1 || rc=$?
    bak_count="$(find "$xdg_cfg/dufs/assets" -name 'index.html.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    if [ "$rc" -eq 0 ] && cmp -s "$CLI_ROOT/index.html" "$xdg_cfg/dufs/assets/index.html" && [ "$bak_count" -eq 1 ]; then
        pass_test "07-rust-dufs.sh backs up modified index.html before overwrite"
    else
        fail_test "07-rust-dufs.sh modified backup check" "rc=$rc bak_count=$bak_count"
    fi
}

# ==============================================================================
# 11. pay-respects dry-run & dotfiles native command preservation
# ==============================================================================
test_pay_respects_and_native_commands() {
    printf '[11/11] Testing pay-respects dry-run & native command preservation...\n'
    local tmp_home clean_bin util util_path out rc created

    clean_bin="$(mktemp -d "$TMP_ROOT/clean-pr-bin.XXXXXX")"
    for util in bash dirname mkdir uname id date cmp sha256sum find tr head wc cat grep sed awk env; do
        util_path="$(command -v "$util" 2>/dev/null || true)"
        if [ -n "$util_path" ]; then
            ln -sf "$util_path" "$clean_bin/$util"
        fi
    done

    tmp_home="$(make_isolated_home)"
    rc=0
    out="$(
        HOME="$tmp_home" PATH="$clean_bin" \
            bash "$CLI_ROOT/scripts/03-tools-fallback.sh" --dry-run --profile server 2>&1
    )" || rc=$?
    created="$(find "$tmp_home" -mindepth 1 2>/dev/null || true)"
    if [ "$rc" -eq 0 ] && [ -z "$created" ] &&
        grep -q "pay-respects-" <<<"$out" &&
        grep -q "helper modules" <<<"$out"; then
        pass_test "03-tools-fallback.sh --dry-run --profile server plans pay-respects with untouched HOME"
    else
        fail_test "03-tools-fallback.sh pay-respects dry-run" "rc=$rc created='$created' out='$out'"
    fi

    if ! grep -qE "alias[[:space:]]+(cat|htop|btop|top)=" "$CLI_ROOT/dotfiles/zshrc"; then
        pass_test "dotfiles/zshrc keeps cat, htop, btop, and top unaliased"
    else
        fail_test "dotfiles/zshrc native command check" "found forbidden alias for cat/htop/btop/top"
    fi
}

# ==============================================================================
# 12. install-ghostty.sh CLI flags, dry-run, idempotency & p10k STATUS_OK patch
# ==============================================================================
test_ghostty_installer() {
    printf '[12/12] Testing install-ghostty.sh flags, --dry-run, idempotency & p10k fix...\n'
    local tmp_home xdg_cfg out rc bak_count created

    tmp_home="$(make_isolated_home)"
    rc=0
    HOME="$tmp_home" bash "$CLI_ROOT/install-ghostty.sh" --help >/dev/null 2>&1 || rc=$?
    if [ "$rc" -eq 0 ]; then
        pass_test "install-ghostty.sh --help exits 0"
    else
        fail_test "install-ghostty.sh --help exits 0" "got rc=$rc"
    fi

    rc=0
    HOME="$tmp_home" bash "$CLI_ROOT/install-ghostty.sh" --bogus >/dev/null 2>&1 || rc=$?
    if [ "$rc" -eq 2 ]; then
        pass_test "install-ghostty.sh --bogus exits 2"
    else
        fail_test "install-ghostty.sh --bogus exits 2" "got rc=$rc"
    fi

    # --dry-run leaves isolated HOME untouched
    tmp_home="$(make_isolated_home)"
    rc=0
    out="$(
        HOME="$tmp_home" XDG_CONFIG_HOME="$tmp_home/.config" \
            bash "$CLI_ROOT/install-ghostty.sh" --dry-run 2>&1
    )" || rc=$?
    created="$(find "$tmp_home" -mindepth 1 2>/dev/null || true)"
    if [ "$rc" -eq 0 ] && [ -z "$created" ] &&
        grep -q "config.ghostty" <<<"$out" &&
        grep -q "cursor_smear.glsl" <<<"$out"; then
        pass_test "install-ghostty.sh --dry-run (exit 0, isolated HOME untouched)"
    else
        fail_test "install-ghostty.sh --dry-run" "rc=$rc created='$created' out='$out'"
    fi

    # --skip-packages deploys config, shader, Niri rule, and patches ~/.p10k.zsh idempotently
    tmp_home="$(make_isolated_home)"
    xdg_cfg="$tmp_home/.config"
    mkdir -p "$xdg_cfg/niri"
    cp "$CLI_ROOT/dotfiles/p10k.zsh" "$tmp_home/.p10k.zsh"

    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" \
        bash "$CLI_ROOT/install-ghostty.sh" --skip-packages >/dev/null 2>&1 || rc=$?
    if [ "$rc" -eq 0 ] &&
        cmp -s "$CLI_ROOT/dotfiles/ghostty/config.ghostty" "$xdg_cfg/ghostty/config.ghostty" &&
        cmp -s "$CLI_ROOT/dotfiles/ghostty/shaders/cursor_smear.glsl" "$xdg_cfg/ghostty/shaders/cursor_smear.glsl" &&
        cmp -s "$CLI_ROOT/dotfiles/ghostty/niri/opacity-1-solid.kdl" "$xdg_cfg/niri/modes/opacity-1-solid.kdl" &&
        grep -q "POWERLEVEL9K_STATUS_OK_FOREGROUND='#9ece6a'" "$tmp_home/.p10k.zsh" &&
        grep -q "POWERLEVEL9K_STATUS_OK_BACKGROUND='#3b4261'" "$tmp_home/.p10k.zsh" &&
        grep -q "POWERLEVEL9K_STATUS_OK_PIPE_FOREGROUND='#9ece6a'" "$tmp_home/.p10k.zsh" &&
        grep -q "POWERLEVEL9K_STATUS_OK_PIPE_BACKGROUND='#3b4261'" "$tmp_home/.p10k.zsh"; then
        pass_test "install-ghostty.sh deploys Ghostty, shader, Niri rule & patches p10k STATUS_OK"
    else
        fail_test "install-ghostty.sh 1st run deploy" "rc=$rc"
    fi

    bak_count="$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')"
    rc=0
    HOME="$tmp_home" XDG_CONFIG_HOME="$xdg_cfg" \
        bash "$CLI_ROOT/install-ghostty.sh" --skip-packages >/dev/null 2>&1 || rc=$?
    if [ "$rc" -eq 0 ] && [ "$(find "$tmp_home" -name '*.bak.*' 2>/dev/null | wc -l | tr -d '[:space:]')" -eq "$bak_count" ]; then
        pass_test "install-ghostty.sh 2nd run creates 0 redundant backups"
    else
        fail_test "install-ghostty.sh 2nd run idempotency" "rc=$rc before=$bak_count"
    fi
}

printf '==========================================================\n'
printf ' Running Unit & Contract Tests\n'
printf '==========================================================\n'

test_dry_run_entrypoints
test_cli_argument_validation
test_fallback_unsupported_arch
test_dotfiles_and_tmux_idempotency
test_bin_wtf
test_zshrc_siktir_alias
test_detect_os
test_pins_and_debian_https
test_verify_profile_precedence
test_rust_dufs
test_pay_respects_and_native_commands
test_ghostty_installer

printf '\n==========================================================\n'
if [ "$FAILED" -eq 0 ]; then
    printf ' \033[32mAll %d unit tests passed!\033[0m\n' "$PASSED"
    printf '==========================================================\n'
    exit 0
else
    printf ' \033[31m%d unit test(s) failed (%d passed).\033[0m\n' "$FAILED" "$PASSED"
    printf '==========================================================\n'
    exit 1
fi
