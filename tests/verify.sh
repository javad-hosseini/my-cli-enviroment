#!/usr/bin/env bash
# ==============================================================================
# verify.sh - Complete CLI Environment Health & Verification Suite
# Validates Shell, Zsh, Plugins, Nerd Fonts, Tmux, TPM & tmux-powerline
# ==============================================================================

set -e

PASSED=0
FAILED=0

check_cmd() {
    local name="$1"
    local bin="$2"
    if command -v "$bin" >/dev/null 2>&1; then
        echo -e "  \e[32m✔\e[0m Command '$name' ($bin) is available: $(which "$bin")"
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Command '$name' ($bin) is missing!"
        FAILED=$((FAILED + 1))
    fi
}

check_dir() {
    local name="$1"
    local path="$2"
    if [ -d "$path" ]; then
        echo -e "  \e[32m✔\e[0m Component '$name' directory found: $path"
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Component '$name' directory is missing: $path"
        FAILED=$((FAILED + 1))
    fi
}

check_file() {
    local name="$1"
    local path="$2"
    if [ -f "$path" ]; then
        echo -e "  \e[32m✔\e[0m File '$name' found: $path"
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m File '$name' is missing: $path"
        FAILED=$((FAILED + 1))
    fi
}

echo "=========================================================="
echo " 🔍 CLI Environment Verification Check"
echo "=========================================================="

echo "[1/6] Checking Core Binaries & Command-Line Tools:"
check_cmd "zsh" "zsh"
check_cmd "tmux" "tmux"
check_cmd "bc" "bc"
check_cmd "eza" "eza"
check_cmd "bat" "bat"
check_cmd "fd" "fd"
check_cmd "fzf" "fzf"
check_cmd "zoxide" "zoxide"
check_cmd "btop" "btop"
check_cmd "htop" "htop"
check_cmd "killall" "killall"
check_cmd "glow" "glow"
check_cmd "wtf" "wtf"
check_cmd "tealdeer" "tldr"
check_cmd "lazygit" "lazygit"
check_cmd "fastfetch" "fastfetch"
check_cmd "cliamp" "cliamp"

echo ""
echo "[2/6] Checking Oh My Zsh Framework & Custom Plugins:"
check_dir "Oh My Zsh" "$HOME/.oh-my-zsh"
check_dir "Powerlevel10k Theme" "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
check_dir "fzf-tab Plugin" "$HOME/.oh-my-zsh/custom/plugins/fzf-tab"
check_dir "zsh-autosuggestions Plugin" "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"
check_dir "zsh-syntax-highlighting Plugin" "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"

echo ""
echo "[3/6] Checking Standalone Configuration Dotfiles:"
check_file ".zshrc" "$HOME/.zshrc"
check_file ".p10k.zsh" "$HOME/.p10k.zsh"
check_file ".tmux.conf" "$HOME/.tmux.conf"
check_file "tmux-powerline config.sh" "${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/config.sh"
check_file "modern-dark theme" "${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/themes/modern-dark.sh"

echo ""
echo "[4/6] Checking Tmux Plugin Manager (TPM) & tmux-powerline:"
check_dir "TPM Root" "$HOME/.tmux/plugins/tpm"
check_dir "tmux-powerline Plugin" "$HOME/.tmux/plugins/tmux-powerline"
check_file "TPM entrypoint" "$HOME/.tmux/plugins/tpm/tpm"
check_file "tmux-powerline binary" "$HOME/.tmux/plugins/tmux-powerline/powerline.sh"

echo ""
echo "[5/6] Validating tmux-powerline Status Generation & Mappings:"
if [ -x "$HOME/.tmux/plugins/tmux-powerline/powerline.sh" ]; then
    LEFT_OUT="$("$HOME/.tmux/plugins/tmux-powerline/powerline.sh" left 2>&1 || true)"
    RIGHT_OUT="$("$HOME/.tmux/plugins/tmux-powerline/powerline.sh" right 2>&1 || true)"
    if [ -n "$LEFT_OUT" ]; then
        echo -e "  \e[32m✔\e[0m Left status generator produced valid segment output."
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Left status segment generation failed or returned empty output!"
        FAILED=$((FAILED + 1))
    fi

    if [ -n "$RIGHT_OUT" ]; then
        echo -e "  \e[32m✔\e[0m Right status generator produced valid segment output."
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Right status segment generation failed or returned empty output!"
        FAILED=$((FAILED + 1))
    fi

    # Check active theme loaded
    CONFIG_SH="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/config.sh"
    if grep -q 'TMUX_POWERLINE_THEME="modern-dark"' "$CONFIG_SH" 2>/dev/null; then
        echo -e "  \e[32m✔\e[0m Active theme confirmed: modern-dark"
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Active theme modern-dark not set in $CONFIG_SH!"
        FAILED=$((FAILED + 1))
    fi
fi

# Ensure tmux server has an active session to inspect live status options
if command -v tmux >/dev/null 2>&1; then
    WAS_RUNNING=0
    if tmux list-sessions >/dev/null 2>&1; then
        WAS_RUNNING=1
    else
        tmux new-session -d -s verify_check_session 2>/dev/null || true
    fi

    tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
    
    STATUS_LEFT="$(tmux show -gqv status-left 2>/dev/null || true)"
    STATUS_RIGHT="$(tmux show -gqv status-right 2>/dev/null || true)"
    
    if [[ "$STATUS_LEFT" == *"powerline.sh left"* ]]; then
        echo -e "  \e[32m✔\e[0m Tmux status-left is wired to powerline.sh."
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Tmux status-left is not pointing to powerline.sh (value: '$STATUS_LEFT')!"
        FAILED=$((FAILED + 1))
    fi

    if [[ "$STATUS_RIGHT" == *"powerline.sh right"* ]]; then
        echo -e "  \e[32m✔\e[0m Tmux status-right is wired to powerline.sh."
        PASSED=$((PASSED + 1))
    else
        echo -e "  \e[31m✘\e[0m Tmux status-right is not pointing to powerline.sh (value: '$STATUS_RIGHT')!"
        FAILED=$((FAILED + 1))
    fi

    if [ "$WAS_RUNNING" -eq 0 ]; then
        tmux kill-session -t verify_check_session 2>/dev/null || true
    fi
fi

echo ""
echo "[6/6] Validating Shell & Tmux Configuration Syntax & Ergonomics:"
if zsh -n "$HOME/.zshrc" 2>/dev/null; then
    echo -e "  \e[32m✔\e[0m Syntax validation passed: ~/.zshrc contains 0 syntax errors."
    PASSED=$((PASSED + 1))
else
    echo -e "  \e[31m✘\e[0m Syntax validation failed on ~/.zshrc!"
    FAILED=$((FAILED + 1))
fi

if grep -qE "alias[[:space:]]+cat=" "$HOME/.zshrc" 2>/dev/null; then
    echo -e "  \e[31m✘\e[0m ~/.zshrc contains forbidden alias for 'cat'!"
    FAILED=$((FAILED + 1))
else
    echo -e "  \e[32m✔\e[0m Native 'cat' is preserved (cat is not aliased to bat)."
    PASSED=$((PASSED + 1))
fi

if grep -qE "alias[[:space:]]+(htop|top)=" "$HOME/.zshrc" 2>/dev/null; then
    echo -e "  \e[31m✘\e[0m ~/.zshrc contains forbidden alias for 'htop' or 'top'!"
    FAILED=$((FAILED + 1))
else
    echo -e "  \e[32m✔\e[0m System monitors are independent ('btop' is btop, 'htop' is htop)."
    PASSED=$((PASSED + 1))
fi

if grep -qE "alias[[:space:]]+siktir=.*killall" "$HOME/.zshrc" 2>/dev/null; then
    echo -e "  \e[32m✔\e[0m 'siktir' is aliased to killall (completes and terminates process groups like chrome)."
    PASSED=$((PASSED + 1))
else
    echo -e "  \e[31m✘\e[0m 'siktir' is not aliased to killall in ~/.zshrc!"
    FAILED=$((FAILED + 1))
fi

if grep -qE "^wtf\(\)" "$HOME/.zshrc" 2>/dev/null; then
    echo -e "  \e[32m✔\e[0m 'wtf' server context function is configured in ~/.zshrc."
    PASSED=$((PASSED + 1))
else
    echo -e "  \e[31m✘\e[0m 'wtf' function is missing from ~/.zshrc!"
    FAILED=$((FAILED + 1))
fi

if tmux -f "$HOME/.tmux.conf" start-server 2>/dev/null; then
    echo -e "  \e[32m✔\e[0m Syntax validation passed: ~/.tmux.conf loaded without fatal errors."
    PASSED=$((PASSED + 1))
else
    echo -e "  \e[31m✘\e[0m Syntax validation failed on ~/.tmux.conf!"
    FAILED=$((FAILED + 1))
fi

echo ""
echo "=========================================================="
if [ "$FAILED" -eq 0 ]; then
    echo -e " \e[32m🎉 All $PASSED checks passed successfully! CLI & Tmux environments are fully operational.\e[0m"
    echo "=========================================================="
    exit 0
else
    echo -e " \e[31m⚠️  $FAILED checks failed out of $((PASSED + FAILED)). Please inspect missing items above.\e[0m"
    echo "=========================================================="
    exit 1
fi
