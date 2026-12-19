#!/usr/bin/env bash
#
# Claude Code setup script
# Links global instructions (CLAUDE.md) and writes settings.json
#

set -euo pipefail

# Uses `log` from setup.sh when sourced; no-op if run standalone without it.
if ! declare -F log >/dev/null 2>&1; then
	log() { :; }
fi

if [[ -z "${MAC_SETUP_ROOT:-}" ]]; then
	MAC_SETUP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
# shellcheck source=../lib/common.sh
source "${MAC_SETUP_ROOT}/lib/common.sh"

CLAUDE_DIR="$HOME/.claude"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"
GLOBAL_CLAUDE_MD_SRC="${MAC_SETUP_ROOT}/bin/claude/CLAUDE.md"
GLOBAL_CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"

# Create .claude directory if it doesn't exist
mkdir -p "$CLAUDE_DIR"

# Symlink the repo-tracked global instructions file into place, backing up
# any pre-existing non-symlink file instead of clobbering it.
if [[ -L "$GLOBAL_CLAUDE_MD" ]]; then
	if [[ "$(readlink "$GLOBAL_CLAUDE_MD")" != "$GLOBAL_CLAUDE_MD_SRC" ]]; then
		rm "$GLOBAL_CLAUDE_MD"
		ln -s "$GLOBAL_CLAUDE_MD_SRC" "$GLOBAL_CLAUDE_MD"
	fi
elif [[ -e "$GLOBAL_CLAUDE_MD" ]]; then
	mv "$GLOBAL_CLAUDE_MD" "$GLOBAL_CLAUDE_MD.bak"
	log "Backed up existing $GLOBAL_CLAUDE_MD to $GLOBAL_CLAUDE_MD.bak"
	ln -s "$GLOBAL_CLAUDE_MD_SRC" "$GLOBAL_CLAUDE_MD"
else
	ln -s "$GLOBAL_CLAUDE_MD_SRC" "$GLOBAL_CLAUDE_MD"
fi

# Merge the settings mac-setup manages into settings.json, keeping every other
# key. The file is only rewritten (after a backup) when the merge changes it.
if command -v jq >/dev/null 2>&1; then
	SETTINGS_TMP="$(mktemp)"
	SETTINGS_BASE='{}'
	[[ -f "$SETTINGS_FILE" ]] && SETTINGS_BASE="$(cat "$SETTINGS_FILE")"
	if ! printf '%s' "$SETTINGS_BASE" | jq '. * {
		model: "haiku",
		env: {ANTHROPIC_MODEL: "haiku"},
		enabledPlugins: {"code-simplifier@claude-plugins-official": true}
	}' >"$SETTINGS_TMP"; then
		rm -f "$SETTINGS_TMP"
		echo "ERROR: $SETTINGS_FILE is not valid JSON; left unchanged." >&2
		# shellcheck disable=SC2317
		return 1 2>/dev/null || exit 1
	fi
	if [[ -f "$SETTINGS_FILE" ]] && cmp -s <(jq -S . "$SETTINGS_FILE") <(jq -S . "$SETTINGS_TMP"); then
		rm -f "$SETTINGS_TMP"
	else
		backup_existing "$SETTINGS_FILE"
		mv "$SETTINGS_TMP" "$SETTINGS_FILE"
	fi
else
	log "WARNING: jq is not installed. Skipping Claude Code settings.json."
fi

log "Claude Code configured:"
log "  - settings: $SETTINGS_FILE"
log "  - global instructions: $GLOBAL_CLAUDE_MD -> $GLOBAL_CLAUDE_MD_SRC"
