---
name: bash-programming
description: Bash style and error-handling rules (bash 3.2 + 5 compatible). Use when writing, editing, fixing or reviewing any bash/shell script (.sh, or files with a bash shebang).
---

# Required preamble for EVERY script

```bash
#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo >&2 "❌ [${BASH_SOURCE[0]}:$LINENO]: $BASH_COMMAND: exit $?"' ERR
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Work goes in main, called from the last line: bash reads a script as it runs,
# so editing this file mid-run would otherwise break it.
main() {
    echo "$@"
}

{ main "$@"; exit $?; }
```

Bash parses a function or `{ …; }` group whole before running it, so once `main`
starts, edits to the file can't affect the run. Keep the `exit` (otherwise bash
resumes reading the file after `main`) and put nothing after that line. Above
`main`, only definitions and quick setup.

# Style Rules

## DO:
- Use inline code instead of small functions unless reused
- Show only errors and essential output (silent success)
- Use short error messages: `{ echo >&2 "Swift required"; exit 1; }`
- Use direct values instead of variables if only used once
- Prefer `command -v cmd` over '[[ -x cmd ]]' to handle ACLs properly
- Use terse messages and color output to help with readability

## DON'T:
- Announce obvious actions ("Building...", "Installing...")
- Add script version numbers unless requested
- Wrap single commands in functions

## Error handling (macOS bash 3.2 + bash 5, ShellCheck 0.12)

- Call functions as `x="$(set -e; fn)"`: `$(…)` disables `set -e` inside it (SC2311). No `inherit_errexit` (bash 4.4+).
- Bash 5 still ignores that `set -e` when the result is tested (`||`, `&&`, `if`, `[[ "$(…)" ]]`, or a caller in a condition): multi-step functions must check each step, `x=$(…) || return 1`.
- Where the caller handles the failure, also clear the trap: `$(set -e; trap - ERR; fn)`, or bash 3.2 prints spurious errors.
- Add `|| true` to expected failures inside functions (no-match grep, cleanup).
- In `{ a; b; } | …` whose result is tested, write `a && b`.
- Never pipe into `grep -q` under pipefail (SIGPIPE): use `<<< "$var"` or `< <(cmd)`.
- ShellCheck sourced files with `-a`/`--check-sourced`; .shellcheckrc has no key for it.

## Cross-platform (macOS BSD + Linux GNU)

- Use commands that behave the same on both, not `uname` branches. Homebrew GNU tools may shadow BSD ones in PATH.
- Edit in place with `perl -pi -e`, not `sed -i` (BSD needs `-i ''`). Pass values via env: `V="$x" perl -pi -e 's/^K=.*/K=$ENV{V}/' f`. That avoids escaping and keeps secrets out of `ps`.
- In-place edits replace a symlink with a copy: edit the target.
- Avoid GNU-only `grep -P`, `find -printf`, `xargs -r`, `sed` `\+ \| \s`, and gawk extensions. Avoid `stat -c/-f`, `date -d/-v`, `readlink -f`, `mktemp -t`, `echo -e/-n`, `md5sum`/`sha256sum`, `pbpaste`/`open`.
