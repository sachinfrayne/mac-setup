#!/usr/bin/env bash

set -euo pipefail

if [[ -z "${MAC_SETUP_ROOT:-}" ]]; then
	MAC_SETUP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
# shellcheck source=../lib/common.sh
source "${MAC_SETUP_ROOT}/lib/common.sh"

ZSHRC_DIR="${MAC_SETUP_ROOT}/bin/zshrc"
ALIASES_AND_FUNCTIONS_FILE="${ZSHRC_DIR}/aliases_and_functions.sh"

# shellcheck source=../lib/packages.sh
source "${MAC_SETUP_ROOT}/lib/packages.sh"
# shellcheck source=zshrc/ensure_command_descriptions.sh
source "${ZSHRC_DIR}/ensure_command_descriptions.sh"
ensure_command_descriptions "${ALIASES_AND_FUNCTIONS_FILE}"

mkdir -p "${HOME}/.zsh/custom"
backup_existing "${HOME}/.zsh/custom/commands.zsh"
backup_existing "${HOME}/.zshrc"
sed \
	-e "s|__MAC_SETUP_ROOT__|${MAC_SETUP_ROOT}|g" \
	-e "s|__DETECTED_PYTHON_PATH__|$(get_python3_path)|g" \
	"${ALIASES_AND_FUNCTIONS_FILE}" >"${HOME}/.zsh/custom/commands.zsh"

# Package lists printed by `alias` (shell-help), one file per section.
# Generated from lib/packages.sh so they always match what mac-setup installs.
{
	for pkg in "${BREW_FORMULAE[@]}"; do
		printf '  %-28s %s\n' "$(pkg_name "$pkg")" "$(pkg_desc "$pkg")"
	done
} >"${HOME}/.zsh/custom/tools.txt"

{
	for pkg in "${BREW_CASKS[@]}"; do
		printf '  %-28s %s\n' "$(pkg_name "$pkg")" "$(pkg_desc "$pkg")"
	done
} >"${HOME}/.zsh/custom/apps.txt"

# Python packages (may be empty).
if (( ${#PYTHON_PACKAGES[@]} > 0 )); then
	{
		for pkg in "${PYTHON_PACKAGES[@]}"; do
			printf '  %-28s %s\n' "$(pkg_name "$pkg")" "Python package"
		done
	} >"${HOME}/.zsh/custom/python-packages.txt"
else
	rm -f "${HOME}/.zsh/custom/python-packages.txt"
fi

# Generate .zshrc with dynamic paths
# Note: Using non-quoted EOF to allow variable expansion
cat >"${HOME}/.zshrc" <<EOF
ZSH_THEME=""

HISTFILE=\${HOME}/.zsh_history
HISTSIZE=9999999
SAVEHIST=9999999

eval "\$(${BREW_PREFIX}/bin/brew shellenv)"

setopt EXTENDED_HISTORY
setopt HIST_REDUCE_BLANKS
setopt INC_APPEND_HISTORY
setopt SHARE_HISTORY

# NODE
export NODE_OPTIONS="--no-deprecation"

# CLAUDE CODE (default model for every terminal session)
export ANTHROPIC_MODEL="haiku"

# NVM
export NVM_DIR="\$HOME/.nvm"
[ -s "${BREW_PREFIX}/opt/nvm/nvm.sh" ] && \\. "${BREW_PREFIX}/opt/nvm/nvm.sh"
[ -s "${BREW_PREFIX}/opt/nvm/etc/bash_completion.d/nvm" ] && \\. "${BREW_PREFIX}/opt/nvm/etc/bash_completion.d/nvm"

source \${HOME}/.zsh/custom/plugins/powerlevel10k/powerlevel10k.zsh-theme
source \${HOME}/.zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source \${HOME}/.zsh/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

autoload -U +X compinit && compinit
source <(kubectl completion zsh)

POWERLEVEL9K_MODE=nerdfont-complete
POWERLEVEL9K_CUSTOM_PROMPT_BACKGROUND="black"
POWERLEVEL9K_CUSTOM_PROMPT_FOREGROUND="white"
POWERLEVEL9K_CUSTOM_PROMPT="echo $"
POWERLEVEL9K_DIR_FOREGROUND="white"
POWERLEVEL9K_DISABLE_RPROMPT=true
POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(custom_prompt)
POWERLEVEL9K_OS_ICON_FOREGROUND="green"
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets)
ZSH_HIGHLIGHT_STYLES[bracket-level-1]=fg=green,green
ZSH_HIGHLIGHT_STYLES[bracket-level-2]=fg=green,green
ZSH_HIGHLIGHT_STYLES[bracket-level-3]=fg=green,green
ZSH_HIGHLIGHT_STYLES[bracket-level-4]=fg=green,green
ZSH_HIGHLIGHT_STYLES[bracket-level-5]=fg=green,green
ZSH_HIGHLIGHT_STYLES[globbing]=fg=red,bold
ZSH_HIGHLIGHT_STYLES[history-expansion]=fg=red,bold
ZSH_HIGHLIGHT_STYLES[reserved-word]=fg=red,bold

unalias -a

[[ -f \${HOME}/.zsh/custom/commands.zsh ]] && source \${HOME}/.zsh/custom/commands.zsh

__shell_help_section() {
  local label="\$1" file="\${HOME}/.zsh/custom/\$2"
  [[ -s "\$file" ]] || return 0
  printf '\n# %s\n' "\$label"
  sort "\$file"
}

shell-help() {
  local name desc_key
  echo "# aliases"
  {
    for name in \${(k)aliases}; do
      [[ \$name == *:desc ]] && continue
      desc_key="\${name}:desc"
      if (( \$+aliases[\$desc_key] )); then
        printf '  %-28s %s\n' "\$name" "\${aliases[\$desc_key]}"
      else
        printf '  %-28s %s\n' "\$name" "(no description)"
      fi
    done
  } | sort

  __shell_help_section "CLI tools" "tools.txt"
  __shell_help_section "Apps and fonts" "apps.txt"
  __shell_help_section "Python packages" "python-packages.txt"
}

alias() {
  if (( \$# == 0 )); then
    shell-help
  else
    builtin alias "\$@"
  fi
}

[[ -f \${HOME}/.zsh/.zlocal ]] && source \${HOME}/.zsh/.zlocal

EOF
