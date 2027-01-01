#!/usr/bin/env bash
#
# verify.sh - Verify mac-setup installations and configurations
#
# This script checks that all packages, configurations, and customizations
# are properly installed and configured.
#

set -euo pipefail

# Source the shared package manifest (single source of truth, shared with setup.sh)
VERIFY_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/packages.sh
source "${VERIFY_SCRIPT_DIR}/../lib/packages.sh"

# Colors for output
if [[ -t 1 ]]; then
    GREEN='\033[0;32m'
    RED='\033[0;31m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    NC='\033[0m' # No Color
else
    GREEN=''
    RED=''
    YELLOW=''
    BLUE=''
    NC=''
fi

# Counters
PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

# Check functions
check_pass() {
    echo -e "${GREEN}✓${NC} $1"
    (( ++PASS_COUNT ))
}

check_fail() {
    echo -e "${RED}✗${NC} $1"
    (( ++FAIL_COUNT ))
}

check_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
    (( ++WARN_COUNT ))
}

check_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

echo "mac-setup Verification"
echo "======================"
echo ""

# Check Homebrew
echo "Checking Homebrew..."
if command -v brew &>/dev/null; then
    check_pass "Homebrew is installed ($(brew --version | head -1))"
else
    check_fail "Homebrew is not installed"
fi
echo ""

# Check Homebrew Taps
if (( ${#BREW_TAPS[@]} > 0 )); then
    echo "Checking Homebrew Taps..."
    for pkg in "${BREW_TAPS[@]}"; do
        tap="$(pkg_name "$pkg")"
        if brew tap | grep -qx "$tap"; then
            check_pass "Tap: $tap"
        else
            check_fail "Tap missing: $tap"
        fi
    done
    echo ""
fi

# Check Homebrew Formulas
echo "Checking Homebrew Formulas..."
for pkg in "${BREW_FORMULAE[@]}"; do
    formula="$(pkg_name "$pkg")"
    if brew list --formula "$formula" &>/dev/null; then
        check_pass "Formula: $formula"
    else
        check_fail "Formula missing: $formula"
    fi
done
echo ""

# Check Homebrew Casks
echo "Checking Homebrew Casks..."
for pkg in "${BREW_CASKS[@]}"; do
    cask="$(pkg_name "$pkg")"
    if brew list --cask "$cask" &>/dev/null; then
        check_pass "Cask: $cask"
    else
        check_fail "Cask missing: $cask"
    fi
done
echo ""

# Check Python Packages (installed into the Homebrew system Python via uv)
echo "Checking Python Packages..."
# shellcheck source=../lib/common.sh
source "${VERIFY_SCRIPT_DIR}/../lib/common.sh"
PYTHON_BIN="$(get_python3_path)"
# Guard against empty array expansion, which fails under macOS /bin/bash 3.2 with set -u.
if (( ${#PYTHON_PACKAGES[@]} > 0 )); then
    for pkg in "${PYTHON_PACKAGES[@]}"; do
        name="$(pkg_name "$pkg")"
        import_name="$(pkg_desc "$pkg")"
        if [[ -n "${PYTHON_BIN}" ]] && "${PYTHON_BIN}" -c "import ${import_name}" &>/dev/null; then
            check_pass "Python package: $name"
        else
            check_fail "Python package missing: $name"
        fi
    done
fi
echo ""

# Check Configuration Files
echo "Checking Configuration Files..."

if [[ -f "${HOME}/.zshrc" ]]; then
    check_pass ".zshrc exists"
else
    check_fail ".zshrc is missing"
fi

if jq -e '.model == "haiku"' "${HOME}/.claude/settings.json" &>/dev/null; then
    check_pass "Claude Code default model is haiku"
else
    check_warn "Claude Code default model is not haiku (~/.claude/settings.json)"
fi

if [[ -f "${HOME}/.zsh/.zlocal" ]]; then
    check_pass ".zsh/.zlocal exists"
else
    check_warn ".zsh/.zlocal is missing (optional local customizations)"
fi

if [[ -d "${HOME}/.config/zed" ]]; then
    check_pass "Zed config directory exists"
else
    check_warn "Zed config directory missing"
fi

if [[ -d "${HOME}/Library/Application Support/espanso" ]]; then
    check_pass "Espanso config directory exists"
else
    check_warn "Espanso config directory missing"
fi

echo ""

# Check Git Configuration
echo "Checking Git Configuration..."

if git config --global user.name &>/dev/null; then
    check_pass "Git user.name configured: $(git config --global user.name)"
else
    check_fail "Git user.name not configured"
fi

if git config --global user.email &>/dev/null; then
    check_pass "Git user.email configured: $(git config --global user.email)"
else
    check_fail "Git user.email not configured"
fi

if git config --global credential.helper &>/dev/null; then
    check_pass "Git credential helper configured: $(git config --global credential.helper)"
else
    check_warn "Git credential helper not configured"
fi

if [[ "$(git config --global pull.rebase)" == "true" ]]; then
    check_pass "Git pull.rebase is enabled"
else
    check_warn "Git pull.rebase not enabled"
fi

echo ""

# Check ZSH Plugins
echo "Checking ZSH Plugins..."

if [[ -d "${HOME}/.zsh/custom/plugins/powerlevel10k" ]]; then
    check_pass "Powerlevel10k theme installed"
else
    check_fail "Powerlevel10k theme missing"
fi

if [[ -d "${HOME}/.zsh/custom/plugins/zsh-autosuggestions" ]]; then
    check_pass "ZSH autosuggestions installed"
else
    check_fail "ZSH autosuggestions missing"
fi

if [[ -d "${HOME}/.zsh/custom/plugins/zsh-syntax-highlighting" ]]; then
    check_pass "ZSH syntax highlighting installed"
else
    check_fail "ZSH syntax highlighting missing"
fi

echo ""

# Check PATH modifications
echo "Checking PATH and Environment..."

if [[ -f "${HOME}/.zshrc" ]]; then
    if grep -q "brew shellenv" "${HOME}/.zshrc"; then
        check_pass ".zshrc sources Homebrew environment"
    else
        check_warn ".zshrc doesn't source Homebrew environment"
    fi

    if grep -q "NVM_DIR" "${HOME}/.zshrc"; then
        check_pass ".zshrc configures NVM"
    else
        check_warn ".zshrc doesn't configure NVM"
    fi

fi

echo ""

# Check Aliases
echo "Checking Aliases..."

COMMANDS_FILE="${HOME}/.zsh/custom/commands.zsh"
if [[ -f "${COMMANDS_FILE}" ]]; then
    if grep -q "alias mac=" "${COMMANDS_FILE}"; then
        check_pass "commands.zsh defines 'mac' alias"
    else
        check_fail "commands.zsh doesn't define 'mac' alias"
    fi

    if grep -q "alias k=" "${COMMANDS_FILE}"; then
        check_pass "commands.zsh defines 'k' (kubectl) alias"
    else
        check_warn "commands.zsh doesn't define 'k' alias"
    fi
elif [[ -f "${HOME}/.zshrc" ]]; then
    check_warn "commands.zsh is missing (run mac to install)"
fi

if [[ -f "${HOME}/.zshrc" ]]; then
    if grep -q "commands.zsh" "${HOME}/.zshrc"; then
        check_pass ".zshrc sources commands.zsh"
    else
        check_warn ".zshrc doesn't source commands.zsh"
    fi
fi

echo ""

# Summary
echo "======================================"
echo "Verification Summary"
echo "======================================"
echo -e "${GREEN}Passed:  ${PASS_COUNT}${NC}"
echo -e "${YELLOW}Warnings: ${WARN_COUNT}${NC}"
echo -e "${RED}Failed:  ${FAIL_COUNT}${NC}"
echo ""

if [[ $FAIL_COUNT -eq 0 ]]; then
    echo -e "${GREEN}✓ All critical checks passed!${NC}"
    if [[ $WARN_COUNT -gt 0 ]]; then
        echo -e "${YELLOW}  Some optional items have warnings (see above)${NC}"
    fi
    exit 0
else
    echo -e "${RED}✗ Some checks failed. Review the output above.${NC}"
    echo "  Run './setup.sh' to fix missing installations."
    exit 1
fi
