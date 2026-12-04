---
name: bash-programming
description: Bash scripting guidance. Use when writing shell scripts.
---

# Required preamble for EVERY script

```bash
#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo >&2 "❌ [${BASH_SOURCE[0]}:$LINENO]: $BASH_COMMAND: exit $?"' ERR
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
```

# Style Rules

## DO:
- Use inline code instead of functions unless reused
- Show only errors and essential output (silent success)
- Use short error messages: `{ echo >&2 "Swift required"; exit 1; }`
- Use direct values instead of variables if only used once
- Use `|| true` to ignore acceptable failures
- Prefer `command -v cmd` over '[[ -x cmd ]]' to handle ACLs properly
- Test with `shellcheck --check-sourced` before considering complete

## DON'T:
- Create print_status(), print_error() wrapper functions
- Announce obvious actions ("Building...", "Installing...")
- Add colors unless specifically requested
- Add script version numbers unless requested
- Wrap single commands in functions

## Good Style Examples

```bash
# Compact prerequisite check
command -v swift &>/dev/null || { echo >&2 "Swift required"; exit 1; }

# Direct conditional action
[[ "$(uname)" == "Darwin" ]] && xattr -d com.apple.quarantine file 2>/dev/null || true
```

## Error handling (must work on macOS /bin/bash 3.2 and bash 5, and pass ShellCheck 0.12)

- **`$(fn)` turns off `set -e` inside `fn`** (SC2311, enabled by `enable=check-set-e-suppressed` in .shellcheckrc): a failing step doesn't stop it; it keeps running and only its last status is returned. Checking for empty output doesn't catch this, because the function may still print a fallback value or partial output.
  - Write `x="$(set -e; fn)"`, with `set -e;` right after the enclosing `$(`.
  - Don't use `shopt -s inherit_errexit`: it needs bash 4.4+.
- **Bash 5 ignores that inner `set -e` when the result is tested** (bash 3.2 honors it): `x=$(…) || …`, `x=$(…) && st=0 || st=$?`, `if`, `if !`, `[[ "$(…)" ]]`, and anywhere inside a function that was called from a condition.
  - So a multi-step function whose result is tested must check its own steps: `x=$(…) || return 1`. One-command functions are fine.
  - `set -E` carries the ERR trap into `$(…)`, so where the caller handles the failure, clear it: `$(set -e; trap - ERR; fn)`. Otherwise bash 3.2 prints error messages for failures that are expected.
- **Expected failures inside a function** (grep/pgrep with no match, a cleanup command) need an explicit `|| true`; otherwise `set -e` now aborts there.
- **Join steps with `&&` inside `{ a; b; } | …`:** when the pipeline's result is tested, a failure of `a` is otherwise masked by `b`.
- **Never pipe into `grep -q` under pipefail** (SC2337): grep exits on the first match and the producer's SIGPIPE turns a match into a failure.
  - Write `grep -q … <<< "$var"` or `grep -q … < <(cmd)`.
- **.shellcheckrc has no key for checking sourced files** (`check-sources`, `check-sourced` → SC1107): use the CLI flag `-a`/`--check-sourced`.
