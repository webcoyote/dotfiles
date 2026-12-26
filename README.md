This repository contains system configuration files -- "dotfiles" for *Linux*, *Mac OSX*, *Windows*, and *Windows Subsystem for Linux* (*WSL*).

There are many solutions to managing dotfiles, each with their own trade-offs. This solution clone this repository right into $HOME.

# Installation

```bash
curl -fsSL https://raw.githubusercontent.com/webcoyote/dotfiles/main/bin/install/dotfiles | bash
```

This will:
- Clone the repository to a temporary directory
- Move `.git` to your home directory
- Non-destructively checkout dotfiles (preserves any local changes)
- Configure git to ignore untracked files in your home directory

# Post-installation setup

After installing dotfiles, run the platform-specific setup script:

```bash
# macOS
./bin/install/setup-osx

# Linux / WSL
./bin/install/setup-linux

# Windows (run as administrator)
./bin/install/setup-windows.bat
```

# Per-machine settings

Settings that only make sense on one machine (absolute paths, per-project
build settings) are kept out of the repo. `.dotfiles/bash_aliases` sources
`~/.config/shell/local.sh` at the end, if it exists, in both bash and zsh, so
it can add aliases and override anything set earlier. The file is untracked
(the root `.gitignore` ignores everything not explicitly added). Example:

```bash
# ~/.config/shell/local.sh -- sourced by ~/.dotfiles/bash_aliases (bash and zsh)
alias clod="/Users/sandvault/pat/default/code/sandbox/clodpod/clod --no-graphics"

# For my iOS app build scripts
export DEVICE_NAME=P13

# bin/backlog snapshots backlogs to $BACKLOGS_DIR/backlogs/<repo>.
# In a sandvault sandbox this defaults to $SV_WORKSPACE/backlogs.
export BACKLOGS_DIR="/Users/sandvault/${SV_HOST_USER:-$USER}/default/backlogs"
```
