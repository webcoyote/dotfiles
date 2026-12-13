# Source this from ~/.zshrc:  source /path/to/cmux-rename-workspace.zsh
#
# cmux: name the workspace "<repo> <branch>" for the enclosing git repo
# Checked before each prompt (so branch switches are picked up) with
# no forks; cmux is only called when the repo or branch changes.
if [[ "${CMUX_SHELL_INTEGRATION:-0}" == "1" ]]; then
    _cmux_rename_workspace() {
        local dir=$PWD gitdir head branch name
        while [[ ! -e $dir/.git ]]; do
            [[ $dir == / ]] && return
            dir=${dir:h}
        done
        # $HOME is the dotfiles repo, not a project
        [[ $dir == "$HOME" ]] && return

        # In a worktree .git is a file pointing at the real git dir
        gitdir=$dir/.git
        if [[ -f $gitdir ]]; then
            gitdir=${"$(<$gitdir)"#gitdir: }
            [[ $gitdir == /* ]] || gitdir=$dir/$gitdir
        fi
        [[ -r $gitdir/HEAD ]] && head=$(<$gitdir/HEAD)
        [[ $head == "ref: refs/heads/"* ]] && branch=${head#ref: refs/heads/}

        [[ "$dir $branch" == "$_cmux_workspace_key" ]] && return
        _cmux_workspace_key="$dir $branch"

        # Worktree directory named after its branch: use the repo name instead
        name=${dir:t}
        if [[ $name == "$branch" ]]; then
            name=${${"$(git -C $dir remote get-url origin 2>/dev/null)":t}%.git}
            [[ -z $name || $name == "$branch" ]] && name=$branch branch=
        fi
        CMUX_QUIET=1 cmux rename-workspace -- "$name${branch:+ $branch}" &>/dev/null &!
    }
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd _cmux_rename_workspace
fi
