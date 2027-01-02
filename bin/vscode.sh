#!/usr/bin/env bash
#
# VS Code CLI bootstrap: PATH, Node deprecation noise, extensions, user snippets,
# settings, and keybindings. Safe to source from zshrc (uses return on failure).
#

set -euo pipefail

if [[ -z "${MAC_SETUP_ROOT:-}" ]]; then
	SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	source "${SCRIPT_DIR}/../lib/common.sh"
fi

if [[ "${MAC_SETUP_VERBOSE:-0}" != "1" ]]; then
	if [[ -n "${NODE_OPTIONS:-}" ]]; then
		export NODE_OPTIONS="${NODE_OPTIONS} --no-deprecation"
	else
		export NODE_OPTIONS="--no-deprecation"
	fi
fi

export PATH="/Applications/Visual Studio Code.app/Contents/Resources/app/bin:$PATH"

if ! command -v code &>/dev/null; then
	echo "VS Code CLI not found. Install VS Code (brew install --cask visual-studio-code)."
	# shellcheck disable=SC2317
	return 1 2>/dev/null || exit 1
fi

# Read into an array with a while loop: mapfile/readarray do not exist in
# macOS's /bin/bash 3.2.
EXTENSIONS=()
while IFS= read -r ext; do
	[[ -n "$ext" ]] || continue
	EXTENSIONS+=("$ext")
done < <(
	if [[ "${MAC_SETUP_VERBOSE:-0}" == "1" ]]; then
		code --list-extensions
	else
		NODE_OPTIONS="--no-deprecation" code --list-extensions
	fi | tr '[:upper:]' '[:lower:]'
)

vscode_install_extension() {
	local ext="$1" installed
	# Guard against empty array expansion, which fails under macOS /bin/bash 3.2 with set -u.
	if (( ${#EXTENSIONS[@]} > 0 )); then
		for installed in "${EXTENSIONS[@]}"; do
			[[ "$installed" == "$ext" ]] && return 0
		done
	fi
	if [[ "${MAC_SETUP_VERBOSE:-0}" == "1" ]]; then
		code --install-extension "$ext" || true
	else
		NODE_OPTIONS="--no-deprecation" code --install-extension "$ext" || true
	fi
}

VSCODE_EXTENSIONS=(
	cweijan.vscode-office
	esbenp.prettier-vscode
	hediet.vscode-drawio
	formulahendry.code-runner
	hashicorp.terraform
	lucien-martijn.parquet-visualizer
	ms-kubernetes-tools.vscode-kubernetes-tools
	ms-python.black-formatter
	ms-python.python
	ms-vscode.makefile-tools
	redhat.java
	saoudrizwan.claude-dev
	streetsidesoftware.code-spell-checker
	yzhang.markdown-all-in-one
)
for ext in "${VSCODE_EXTENSIONS[@]}"; do
	vscode_install_extension "$ext"
done

VSCODE_USER="${HOME}/Library/Application Support/Code/User"
mkdir -p "${VSCODE_USER}/snippets"

WORDLIST="${VSCODE_USER}/cspell-user-words.txt"
touch "$WORDLIST"
if [[ ! -s "$WORDLIST" ]]; then
	printf '# One word per line; add entries here as needed.\n' >>"$WORDLIST"
fi

VSCODE_SEED_WORDS="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)/vscode/cspell-seed-words.txt"
if [[ ! -f "$VSCODE_SEED_WORDS" ]]; then
	echo "vscode.sh: seed words file not found: $VSCODE_SEED_WORDS" >&2
	# shellcheck disable=SC2317
	return 1 2>/dev/null || exit 1
fi
while IFS= read -r line || [[ -n "$line" ]]; do
	[[ -z "$line" || "$line" =~ ^# ]] && continue
	grep -qxF -- "$line" "$WORDLIST" 2>/dev/null || printf '%s\n' "$line" >>"$WORDLIST"
done <"$VSCODE_SEED_WORDS"

tee_out "${VSCODE_USER}/snippets/bash-file-header.code-snippets" <<'EOF'
{
  "Bash File Header": {
    "prefix": ["bash"],
    "body": ["#!/usr/bin/env bash"]
  }
}
EOF

tee_out "${VSCODE_USER}/settings.json" <<'EOF'
{
  "diffEditor.ignoreTrimWhitespace": false,
  "editor.formatOnSave": true,
  "editor.wordWrap": "on",
  "editor.rulers": [
    {
      "column": 80,
      "color": "#5a5a5a80"
    }
  ],
  "editor.tabSize": 2,
  "files.autoSave": "afterDelay",
  "terminal.integrated.fontFamily": "Hack Nerd Font",
  "workbench.colorTheme": "Dark+",
  "workbench.editorAssociations": {
    "*.csv": "default"
  },
  "cSpell.dictionaryDefinitions": [
    {
      "name": "vscode-user-words",
      "path": "${userHome}/Library/Application Support/Code/User/cspell-user-words.txt",
      "addWords": true
    }
  ],
  "cSpell.dictionaries": [
    "vscode-user-words"
  ],
  "python.defaultInterpreterPath": "/opt/homebrew/bin/python3",
  "workbench.iconTheme": "vscode-icons",
  "[json]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "[jsonc]": {
    "editor.defaultFormatter": "vscode.json-language-features"
  },
  "[python]": {
    "editor.defaultFormatter": "ms-python.black-formatter"
  },
  "[terraform]": {
    "editor.defaultFormatter": "hashicorp.terraform"
  },
  "[yaml]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "[makefile]": {
    "editor.insertSpaces": false,
    "editor.detectIndentation": false,
    "editor.tabSize": 4
  },
  "[markdown]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  }
}
EOF

tee_out "${VSCODE_USER}/keybindings.json" <<'EOF'
[
  {
    "key": "shift+cmd+c",
    "command": "-workbench.action.terminal.openNativeConsole",
    "when": "!terminalFocus"
  },
  {
    "key": "shift+cmd+c",
    "command": "editor.action.toggleColumnSelection"
  },
  {
    "key": "shift+cmd+d",
    "command": "-workbench.view.debug",
    "when": "viewContainer.workbench.view.debug.enabled"
  },
  {
    "key": "shift+cmd+d",
    "command": "editor.action.duplicateSelection"
  }
]
EOF
