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

# Is this a virtual machine?
if [[ "$(sysctl -n kern.hv_vmm_present 2>/dev/null)" == "1" ]]; then
    # Is a virtual machine: install VM homebrew packages
    vm_brewfile="$HOME/.dotfiles/VM-Brewfile"
    if [[ -f "$vm_brewfile" ]] && command -v brew >/dev/null 2>&1; then
        if ! brew bundle check --no-upgrade --file="$vm_brewfile" >/dev/null 2>&1; then
            HOMEBREW_NO_ASK=1 brew bundle install --no-upgrade --file="$vm_brewfile" \
                || echo "WARNING: user Brewfile install failed" >&2
        fi
    fi
    unset vm_brewfile
elif [[ -z "${SV_SESSION_ID:-}" ]]; then
    # Not a virtual machine: auto rename cmux workspaces
    [[ -f "$HOME/.dotfiles/rename-workspace.zsh" ]] && source "$HOME/.dotfiles/rename-workspace.zsh"
fi

# aliases for bash/zsh
[[ -f "$HOME/.dotfiles/bash_aliases" ]] && source "$HOME/.dotfiles/bash_aliases"

# NPM completions: a local file, not in the repo; create it with
#   npm completion > ~/.dotfiles/npm_completions
[[ -f "$HOME/.dotfiles/npm_completions" ]] && source "$HOME/.dotfiles/npm_completions"

# Worktrunk completions
if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi
