#!/usr/bin/env bash
#
# test-backups.sh - Check that existing config files are backed up, never lost
#
# Runs the config writers against a throwaway HOME, so your real dotfiles
# are never touched. Exits non-zero on the first failure.
#

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_HOME="$(mktemp -d)"
trap 'rm -rf "${TMP_HOME}"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "PASS: $*"; }
run_in_tmp_home() { env HOME="${TMP_HOME}" MAC_SETUP_ROOT="${ROOT}" "$@"; }

mkdir -p "${TMP_HOME}/.claude"
echo "ORIGINAL-ZSHRC" > "${TMP_HOME}/.zshrc"
echo '{"mine": true}' > "${TMP_HOME}/.claude/settings.json"

# 1. Two writes to the same file in one second must keep both backups and the original.
# shellcheck disable=SC2016 # variables expand in the child shell
run_in_tmp_home bash -c '
  source "$MAC_SETUP_ROOT/lib/common.sh"
  printf "first\n" | tee_out "$HOME/.zshrc" >/dev/null
  printf "second\n" | tee_out "$HOME/.zshrc" >/dev/null
'
grep -q "^ORIGINAL-ZSHRC$" "${TMP_HOME}"/.zshrc.bak.* || fail "original ~/.zshrc was not backed up"
[[ "$(find "${TMP_HOME}" -maxdepth 1 -name '.zshrc.bak.*' | wc -l | tr -d ' ')" == "2" ]] || fail "expected two backups from two writes"
pass "tee_out keeps the original and every earlier version"

# 2. zshrc.sh and claude.sh back up the files they rewrite.
run_in_tmp_home bash "${ROOT}/bin/zshrc.sh" >/dev/null 2>&1 || fail "zshrc.sh failed"
grep -q "^ORIGINAL-ZSHRC$" "${TMP_HOME}"/.zshrc.bak.* || fail "original survived zshrc.sh"
pass "zshrc.sh backs up ~/.zshrc before rewriting it"

run_in_tmp_home bash "${ROOT}/bin/claude.sh" >/dev/null 2>&1 || fail "claude.sh failed"
grep -l '"mine": true' "${TMP_HOME}"/.claude/settings.json.bak.* >/dev/null 2>&1 || fail "original settings.json was not backed up"
pass "claude.sh backs up settings.json before rewriting it"

SETTINGS="${TMP_HOME}/.claude/settings.json"
jq -e '.mine == true and .model == "haiku" and .env.ANTHROPIC_MODEL == "haiku"' "${SETTINGS}" >/dev/null || fail "settings.json was not merged (existing keys lost or haiku missing)"
run_in_tmp_home bash "${ROOT}/bin/claude.sh" >/dev/null 2>&1 || fail "claude.sh second run failed"
[[ "$(find "${TMP_HOME}/.claude" -name 'settings.json.bak.*' | wc -l | tr -d ' ')" == "1" ]] || fail "second claude.sh run should not create another backup"
pass "claude.sh merges settings and a repeat run changes nothing"

# 3. The alias description check must work under macOS's /bin/bash 3.2 (no mapfile).
ALIAS_FILE="${TMP_HOME}/aliases.sh"
printf 'alias bar="pwd"\n' > "${ALIAS_FILE}"
/bin/bash -c 'source "$1/bin/zshrc/ensure_command_descriptions.sh"; ensure_command_descriptions "$2"' _ "${ROOT}" "${ALIAS_FILE}" || fail "ensure_command_descriptions failed under /bin/bash"
grep -q "^alias bar:desc=" "${ALIAS_FILE}" || fail "ensure_command_descriptions did not add bar:desc under /bin/bash"
pass "alias descriptions are added under /bin/bash 3.2"

echo "All backup checks passed."
