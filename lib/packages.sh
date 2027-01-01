#!/usr/bin/env bash
#
# packages.sh - Single source of truth for Homebrew packages
#
# This is the canonical list of formulae and casks that mac-setup installs.
# Both setup.sh (to install) and scripts/verify.sh (to verify) consume it,
# so the two stay in sync automatically.
#
# Each entry is "name|short description". Use pkg_name / pkg_desc to read them.
#

# shellcheck disable=SC2034 # arrays are read by files that source this one

# Prevent double-sourcing
if [[ -n "${MAC_SETUP_PACKAGES_LOADED:-}" ]]; then
  return 0
fi
MAC_SETUP_PACKAGES_LOADED=1

# Extract the package name (everything before the first "|")
pkg_name() {
  echo "${1%%|*}"
}

# Extract the human-readable description (everything after the first "|")
pkg_desc() {
  echo "${1#*|}"
}

# Homebrew taps (custom third-party formula and cask repositories)
BREW_TAPS=(
  "anomalyco/tap|tap for Hex local voice dictation and Anomaly tools"
)

# Homebrew formulae (CLI tools)
BREW_FORMULAE=(
  "awscli|AWS CLI for managing Amazon Web Services resources"
  "azure-cli|Azure CLI for managing Microsoft Azure resources"
  "gh|GitHub CLI for PRs, issues, repos, and Actions"
  "helm|package manager for installing Kubernetes applications"
  "htop|interactive process and resource monitor"
  "jq|query, filter, and transform JSON in shell pipelines"
  "kubectl|official CLI for controlling Kubernetes clusters"
  "kubectx|fast switching between Kubernetes contexts and namespaces"
  "kustomize|customize raw Kubernetes YAML configs without templating"
  "minikube|run a local single-node Kubernetes cluster for development"
  "node|Node.js runtime for JavaScript and TypeScript tooling"
  "nvm|manage and switch between multiple Node.js versions"
  "ollama|run local large language models from the command line and API"
  "opentofu|open-source Terraform fork (tofu) for infrastructure as code"
  "podman|daemonless container engine, drop-in replacement for the Docker CLI"
  "sf|Salesforce CLI for orgs, metadata, data, and SOQL queries"
  "shellcheck|static analysis and linting for shell scripts"
  "skopeo|inspect, copy, and sign container images across registries"
  "stern|tail logs from multiple Kubernetes pods at once"
  "uv|fast Python package and project manager"
  "watch|re-run a command on an interval to monitor output"
  "yq|query and edit YAML like jq does for JSON"
)

# Python packages installed into the Homebrew system Python via uv (for
# ad-hoc scripts, not project-scoped venvs). Each entry is "name|import name".
# Empty when no shared ad-hoc Python dependencies are needed.
PYTHON_PACKAGES=()

# Homebrew casks (GUI apps, fonts, etc.)
BREW_CASKS=(
  "bettercmdtab|Replacement for the built-in Cmd+Tab app switcher"
  "claude-code|Anthropic AI coding agent for the terminal"
  "claude|Anthropic's official Claude AI desktop app"
  "espanso|system-wide text expander for snippets and shortcuts"
  "font-hack-nerd-font|Hack font with icon glyphs for terminal prompts"
  "gcloud-cli|Google Cloud SDK for GCP auth, deploy, and storage"
  "hex|local voice dictation to speak your prompts into any app"
  "iterm2|feature-rich terminal emulator with splits and profiles"
  "lens|GUI for browsing and managing Kubernetes clusters"
  "logi-options+|configure Logitech mice and keyboards"
  "opencode-desktop|OpenCode AI coding agent for the terminal"
  "podman-desktop|Podman Desktop for running and managing containers"
  "raycast|launcher and productivity hub replacing Spotlight"
  "slack|chat and messaging app for team collaboration"
  "visual-studio-code|Microsoft Visual Studio Code"
)
