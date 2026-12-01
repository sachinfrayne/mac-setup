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

mkdir -p "${TMP_HOME}/.claude"
echo "ORIGINAL-ZSHRC" > "${TMP_HOME}/.zshrc"
echo '{"mine": true}' > "${TMP_HOME}/.claude/settings.json"

# 1. Two writes to the same file in one second must keep both backups and the original.
(
  export HOME="${TMP_HOME}" MAC_SETUP_ROOT="${ROOT}"
  # shellcheck source=../lib/common.sh
  source "${ROOT}/lib/common.sh"
  printf 'first\n' | tee_out "${HOME}/.zshrc" >/dev/null
  printf 'second\n' | tee_out "${HOME}/.zshrc" >/dev/null
)
grep -q "^ORIGINAL-ZSHRC$" "${TMP_HOME}"/.zshrc.bak.* || fail "original ~/.zshrc was not backed up"
[[ "$(ls "${TMP_HOME}"/.zshrc.bak.* | wc -l | tr -d ' ')" == "2" ]] || fail "expected two backups from two writes"
pass "tee_out keeps the original and every earlier version"

# 2. zshrc.sh and claude.sh back up the files they rewrite.
(export HOME="${TMP_HOME}" MAC_SETUP_ROOT="${ROOT}"; bash "${ROOT}/bin/zshrc.sh" >/dev/null 2>&1) || fail "zshrc.sh failed"
grep -q "^ORIGINAL-ZSHRC$" "${TMP_HOME}"/.zshrc.bak.* || fail "original survived zshrc.sh"
pass "zshrc.sh backs up ~/.zshrc before rewriting it"

(export HOME="${TMP_HOME}" MAC_SETUP_ROOT="${ROOT}"; bash "${ROOT}/bin/claude.sh" >/dev/null 2>&1) || fail "claude.sh failed"
grep -l '"mine": true' "${TMP_HOME}"/.claude/settings.json.bak.* >/dev/null 2>&1 || fail "original settings.json was not backed up"
pass "claude.sh backs up settings.json before rewriting it"

SETTINGS="${TMP_HOME}/.claude/settings.json"
jq -e '.mine == true and .model == "haiku" and .env.ANTHROPIC_MODEL == "haiku"' "${SETTINGS}" >/dev/null || fail "settings.json was not merged (existing keys lost or haiku missing)"
(export HOME="${TMP_HOME}" MAC_SETUP_ROOT="${ROOT}"; bash "${ROOT}/bin/claude.sh" >/dev/null 2>&1) || fail "claude.sh second run failed"
[[ "$(find "${TMP_HOME}/.claude" -name 'settings.json.bak.*' | wc -l | tr -d ' ')" == "1" ]] || fail "second claude.sh run should not create another backup"
pass "claude.sh merges settings and a repeat run changes nothing"

echo "All backup checks passed."
