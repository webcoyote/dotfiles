#!/bin/bash
# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# DISABLE lesspipe: on Linux, 'less' can probably get you owned
# https://seclists.org/fulldisclosure/2014/Nov/74
### make less more friendly for non-text input files, see lesspipe(1)
### [ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# Fallback prompt; starship (bash_aliases) replaces it when installed
PS1='\u@\h:\w\$ '

# History: keep as much as zsh does (.zshrc), and append instead of
# overwriting so concurrent shells don't lose each other's commands
HISTSIZE=100000
HISTFILESIZE=100000
shopt -s histappend

# HOSTNAME is not an environment variable, it is a bash internal variable,
# and so programs like docker-compose cannot use it during environment
# variable interpolation! Let's fix this here:
export HOSTNAME

# Do not leave the shell when pressing Ctrl-D once (must press twice)
export IGNOREEOF=1

# Prevent curl from whining about certificates:
# https://stackoverflow.com/questions/3160909/how-do-i-deal-with-certificates-using-curl-while-trying-to-access-an-https-url#comment59801161_3160909
CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
if [[ -f "$CURL_CA_BUNDLE" ]]; then
  export CURL_CA_BUNDLE
else
  unset CURL_CA_BUNDLE
fi

# Readline settings live in ~/.inputrc. Git-Bash has been known not to read
# it at startup, so load it explicitly there (re-reading it is harmless).
case "$OSTYPE" in
  msys*|cygwin*) bind -f "${INPUTRC:-$HOME/.inputrc}" ;;
  *) ;;
esac

# Even without accessibility enabled many Gnome components try to connect to the AT-SPI bus and display:
# WARNING **: Could not register with accessibility bus: Did not receive a
# reply. Possible causes include: the remote application did not send a
# reply, the message bus security policy blocked the reply, the reply
# timeout expired, or the network connection was broken.
# To get these messages no longer displayed, the following entry is /etc/environmentrequired in the.
export NO_AT_BRIDGE=1

# Fix for Windows git-bash
export USER="${USER:-$USERNAME}"

case "$OSTYPE" in
  linux*)
    # Simulate OSX's pbcopy/pbpaste on other platforms
    alias pbcopy='xsel --clipboard --input'
    alias pbpaste='xsel --clipboard --output'

    # Common alias across all platforms to open something
    alias ']'=xdg-open

    # Tools
    export DIFFTOOL="meld"
    export MERGETOOL="meld"
  ;;

  darwin*)
    # Common alias across all platforms to open something
    alias ']'=open
  ;;

  msys*|cygwin*)
    # Common alias across all platforms to open something
    alias ']'=start

    # Tools
    export DIFFTOOL="meld"
    export MERGETOOL="meld"
  ;;

  *) ;;
esac

# WSL terminals can start in a Windows directory (C:\Windows\System32 or the
# Windows profile); move those to $HOME. Every other shell stays where it started.
if [[ -n "${WSL_DISTRO_NAME:-}${WSL_INTEROP:-}" ]]; then
    case "$PWD" in
        /mnt/[a-z]|/mnt/[a-z]/|/mnt/[a-z]/[Ww]indows/[Ss]ystem32|/mnt/[a-z]/[Uu]sers/*)
            [[ "$PWD" == /mnt/[a-z]/[Uu]sers/*/* ]] || \cd "$HOME" || true
        ;;
        *) ;;
    esac
fi

# cd command should only tab-complete directories
complete -d cd

# aliases for bash/zsh (linted on its own)
# shellcheck source=/dev/null
[[ -f "$HOME/.dotfiles/bash_aliases" ]] && source "$HOME/.dotfiles/bash_aliases"

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init bash)"; fi
