# ~/.zprofile: read by zsh login shells (before .zshrc).
# zsh does not read ~/.profile, so load the shared login environment from it.
# Run it in sh emulation: .profile and the files it sources are sh/bash files.
[[ -f "$HOME/.profile" ]] && emulate sh -c '. "$HOME/.profile"'
