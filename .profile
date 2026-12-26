# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists. zsh does not read it either; ~/.zprofile sources it so that zsh
# login shells get the same environment. Keep login-environment settings
# here (not in .bashrc/.zshrc/bash_aliases). /bin/sh (dash on Debian/Ubuntu)
# also reads this file, so keep it POSIX sh: no [[ ]], source, ${var/...},
# arrays, or $OSTYPE.
# see /usr/share/doc/bash/examples/startup-files for examples.
# the files are located in the bash-doc package.

# the default umask is set in /etc/profile; for setting the umask
# for ssh logins, install and configure the libpam-umask package.
#umask 022

# Fix PATH for Windows bash implementations.
# Detect the platform with uname: $OSTYPE is a bash/zsh variable that dash and
# other POSIX shells do not set.

# Remove each argument from PATH (exact entries only). Plain POSIX: no
# ${PATH/...} substitution, which dash does not have.
_profile_path_remove() {
  _rest="$PATH:"
  _new=
  _sep=
  while [ -n "$_rest" ]; do
    _entry=${_rest%%:*}
    _rest=${_rest#*:}
    _keep=1
    for _dir in "$@"; do
      if [ "$_entry" = "$_dir" ]; then _keep=; fi
    done
    if [ -n "$_keep" ]; then
      _new="$_new$_sep$_entry"
      _sep=:
    fi
  done
  PATH=$_new
  unset _rest _new _sep _entry _keep _dir
}

case "$(uname -s 2>/dev/null)" in
  MINGW*|MSYS*)
    # Add git-bash bin to the head of the path so that git-bash utilities are
    # found before any Windows utilities of the same name
    [ -d "/bin" ] && export PATH="/bin:$PATH"
  ;;

  CYGWIN*)
    # Remove git-bash utilities since we're running cygwin.
    _profile_path_remove \
      "/cygdrive/c/Program Files (x86)/Git/bin" \
      "/cygdrive/c/Program Files/Git/usr/bin" \
      "/cygdrive/c/Program Files/Git/bin"
  ;;

  Linux)
    # Remove git-bash utilities since we're running linux, and in WSL
    # "Gow" (Gnu-on-Windows) utilities as they conflict with Linux
    _profile_path_remove \
      "/mnt/c/Program Files/Git/cmd" \
      "/mnt/c/Program Files/Git LFS" \
      "/mnt/c/Program Files/Git/usr/bin" \
      "/mnt/c/Program Files/Git/bin" \
      "/mnt/c/Program Files (x86)/Gow/bin"
  ;;
esac
unset -f _profile_path_remove

# The Nix installer will add a line similar to this one to the end of this file,
# but we need to source it before .bashrc in order for direnv to work properly,
# since we install direnv with Nix. Note that if Nix does add a similar line at
# the end, you can leave it or delete it.
if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
fi

# Start cron on WSL with the help of "/etc/sudoers.d/wsl-start-cron".
# Cron is used to run apt-cron, which performs background OS updates.
#if [[ $(uname -r) =~ icrosoft ]]; then
#    if [[ -f /etc/sudoers.d/wsl-start-cron ]]; then
#        sudo /etc/init.d/cron start &
#    else
#        echo >&2 "ERROR: run '$HOME/bin/install/setup-linux' to setup cron"
#    fi
#fi

# Homebrew: set HOMEBREW_PREFIX (bash_aliases uses it). If brew is already on
# PATH (macOS: /etc/paths.d), only export the prefix: no fork and no PATH
# reordering. Otherwise (e.g. Linuxbrew) let `brew shellenv` add it to PATH.
if [ -z "${HOMEBREW_PREFIX:-}" ]; then
  for _brew_prefix in /opt/homebrew /usr/local /home/linuxbrew/.linuxbrew "$HOME/.linuxbrew"; do
    [ -x "$_brew_prefix/bin/brew" ] || continue
    case ":$PATH:" in
      *":$_brew_prefix/bin:"*) export HOMEBREW_PREFIX="$_brew_prefix" ;;
      *) eval "$("$_brew_prefix/bin/brew" shellenv sh)" ;;
    esac
    break
  done
  unset _brew_prefix
fi

# Add my bin directory (once: nested login shells source this again)
case ":$PATH:" in
  *":$HOME/bin:"*) ;;
  *) [ -d "$HOME/bin" ] && export PATH="$HOME/bin:$PATH" ;;
esac

# Disable dotnet telemetry
export DOTNET_CLI_TELEMETRY_OPTOUT=1

# One More Game
export OMG_CONFIG_PATH="$HOME/.config/omg"

if [ -f "$OMG_CONFIG_PATH/env" ]; then
  # shellcheck source=/dev/null
  . "$OMG_CONFIG_PATH/env"
fi

# if running bash, include .bashrc if it exists
if [ -n "$BASH_VERSION" ]; then
  if [ -f "$HOME/.bashrc" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.bashrc"
  fi
fi
