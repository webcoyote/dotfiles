This repository contains system configuration files -- "dotfiles" for *Linux*, *Mac OSX*, *Windows*, and *Windows Subsystem for Linux* (*WSL*).

There are many solutions to managing dotfiles, each with their own trade-offs. This solution clone this repository right into $HOME.

# Installation

```bash
curl -fsSL https://raw.githubusercontent.com/webcoyote/dotfiles/main/bin/install/dotfiles | bash
```

This will:
- Clone the repository over https (no SSH key needed) to a temporary directory, naming the remote `upstream` (pushes go over SSH)
- Move `.git` to your home directory
- Check out dotfiles missing from $HOME; existing files that differ are kept and listed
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

# Platform git settings

Diff/merge tools and `gpg.program` live in `.dotfiles/gitconfig-osx`,
`gitconfig-linux` and `gitconfig-windows`. Git cannot pick a file by OS, so the
setup script adds an include for its platform to the untracked
`~/.gitconfig.local` (included at the end of `.gitconfig`). The settings then
apply in every repository and outside any repository. On a machine set up
before this change, run once (replace `osx` with `linux` or `windows`):

```bash
git config --file ~/.gitconfig.local --replace-all include.path '~/.dotfiles/gitconfig-osx' '^~/\.dotfiles/gitconfig-'
```

Running it again, or with another OS name, replaces the existing platform
include rather than adding a second one. Because the include is added to the
end of `~/.gitconfig.local`, platform settings override earlier settings in that
file; put local overrides below it.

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
