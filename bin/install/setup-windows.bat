@echo off

net session >nul 2>&1
if "%ErrorLevel%" NEQ "0" (
    echo ERROR: Administrator permissions required
    exit /b 1
)

where choco.exe >nul 2>&1
if "%ErrorLevel%" NEQ "0" (
    echo ERROR: Chocolatey not installed
    echo https://chocolatey.org/install
    exit /b 1
)

choco.exe install -y ^
    7zip ^
    autohotkey ^
    dbeaver ^
    git ^
    irfanview ^
    jq ^
    make ^
    microsoft-windows-terminal ^
    notepad2 ^
    ripgrep ^
    shellcheck ^
    sublimetext3 ^
    sysinternals ^
    wget ^
    winmerge ^
    wiztree ^
#

:: Include the platform git settings from ~/.gitconfig.local so they apply everywhere
:: (git has no OS condition for includeIf). Git was just installed, so call it by path.
"%ProgramFiles%\Git\cmd\git.exe" config --file "%USERPROFILE%\.gitconfig.local" --replace-all include.path "~/.dotfiles/gitconfig-windows" "^~/\.dotfiles/gitconfig-"

# Atuin
bash <(curl --proto '=https' --tlsv1.2 -sSf https://setup.atuin.sh)
