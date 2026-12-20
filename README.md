# mac-setup

Automated macOS development environment setup. Installs dev tools, configures shell, and sets up editors.

[![License](https://img.shields.io/badge/license-Apache--2.0-blue)]()

## Prerequisites

- macOS 12.0+
- [Homebrew](https://brew.sh) installed
- Xcode Command Line Tools (`xcode-select --install`)

## First Time Setup

```bash
git clone https://github.com/sachinfrayne/mac-setup.git ~/Source/mac-setup
cd ~/Source/mac-setup
./setup.sh
```

Restart your terminal when done.

## Usage

After first setup, use the `mac` alias:

```bash
mac                 # Run setup (safe to run multiple times)
mac --verbose       # Show detailed output
mac --dry-run       # Preview what would be installed
mac --upgrade       # Upgrade all Homebrew packages
mac --verify        # Check installation status
mac --help          # Show all options
```

### Expected output for `mac --verify`

A healthy machine ends like this (middle sections trimmed):

```
Checking Homebrew Formulas...
✓ Formula: awscli
...
✓ Python package: openpyxl

Checking Configuration Files...
✓ .zshrc exists
✓ Claude Code default model is haiku
⚠ .zsh/.zlocal is missing (optional local customizations)
...

======================================
Verification Summary
======================================
Passed:  70
Warnings: 1
Failed:  0

✓ All critical checks passed!
  Some optional items have warnings (see above)
```

A warning is optional and does not fail the run. Any `✗` line means something is missing; re-run `mac` to fix it.
