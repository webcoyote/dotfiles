##############
# Zsh
##############

# Only allow unique entries in path/fpath
typeset -U path PATH fpath FPATH

# History
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks extended_history

# General options
setopt interactive_comments auto_cd no_beep
# cd pushes onto the directory stack, silently and once per dir (`po` walks back)
setopt auto_pushd pushd_silent pushd_ignore_dups

# Homebrew completions. `brew shellenv` would add this dir, but ~/.profile
# skips shellenv when brew is already on PATH, and its sh output omits fpath.
if [[ -n "${HOMEBREW_PREFIX:-}" && -d "$HOMEBREW_PREFIX/share/zsh/site-functions" ]]; then
    fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)
fi

# Completion: full (audited) init at most once a day, otherwise use cached dump
autoload -Uz compinit
() {
    # In a sandvault sandbox, completion dirs belong to the host user, so
    # compaudit flags them as insecure and compinit would prompt on every
    # shell start. -i skips those dirs silently. Outside the sandbox, keep
    # the normal check so a genuinely insecure dir still gets reported.
    local opt_i="-i"
    if [[ -z "${SV_HOST_USER:-}" ]]; then
        opt_i=
    fi

    setopt local_options extended_glob
    if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
        compinit $opt_i
        # compinit only rewrites the dump when completions changed, so its
        # mtime would stay old and every later shell would run the full check
        touch ~/.zcompdump
    else
        compinit $opt_i -C
    fi
}

# Case insensitive tab completion
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'

# Navigable completion menu
zstyle ':completion:*' menu select
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.zsh/cache

# vi-editing on command line, with common emacs keys kept in insert mode
bindkey -v
KEYTIMEOUT=1
bindkey '^R' history-incremental-search-backward
bindkey '^A' beginning-of-line
bindkey '^E' end-of-line
bindkey '^W' backward-kill-word
bindkey '^?' backward-delete-char   # backspace past where insert mode started

# emit OSC 7 directory updates so rex can discover PWD
__rex_osc7() {
  emulate -L zsh
  local LC_ALL=C url= ch hex i
  for (( i = 1; i <= ${#PWD}; i++ )); do
    ch=${PWD[i]}
    if [[ $ch == [A-Za-z0-9/._~-] ]]; then
      url+=$ch
    else
      printf -v hex '%%%02X' "'$ch"
      url+=$hex
    fi
  done
  printf '\e]7;file://%s%s\a' "${HOST:-$(hostname)}" "$url"
}
autoload -Uz add-zsh-hook
add-zsh-hook chpwd __rex_osc7
__rex_osc7

# Not a virtual machine: auto rename cmux workspaces / Rex windows
# (VM packages are installed by bin/install/vm-brewfile-install, not here).
# rename-workspace.zsh only acts in those two terminals, so check for them
# first and fork sysctl only there.
if [[ -z "${SV_SESSION_ID:-}" ]] \
    && [[ "${TERM_PROGRAM:-}" == "rex" || "${CMUX_SHELL_INTEGRATION:-0}" == "1" ]] \
    && [[ "$(sysctl -n kern.hv_vmm_present 2>/dev/null)" != "1" ]]; then
    [[ -f "$HOME/.dotfiles/rename-workspace.zsh" ]] && source "$HOME/.dotfiles/rename-workspace.zsh"
fi

# aliases for bash/zsh
[[ -f "$HOME/.dotfiles/bash_aliases" ]] && source "$HOME/.dotfiles/bash_aliases"

# NPM completions: a local file, not in the repo; create it with
#   npm completion > ~/.dotfiles/npm_completions
[[ -f "$HOME/.dotfiles/npm_completions" ]] && source "$HOME/.dotfiles/npm_completions"

# Worktrunk completions
if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi
