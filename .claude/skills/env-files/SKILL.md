---
name: env-files
description: Standard layout for a project's .env settings file (secrets, API tokens, local config). Use when adding, moving or documenting a .env file, an example env file (.env.example, .env.sample, example.env), the .gitignore or .envrc lines for them, or a setup script that creates or fills in .env — in any language, not only bash.
---

# .env files

Every project keeps local settings the same way:

| Piece | Rule |
|---|---|
| Example | `example.env`, committed, next to where `.env` goes. Every setting, with empty values for secrets and real defaults for the rest, and a comment saying what each is for and where to get it. |
| Real file | `<git common dir>/secrets_/<dir in repo>/.env`, mode 600. `git clean -fxd` can't delete it and every worktree shares it. |
| `./.env` | A relative symlink to the real file, made by the setup script. Never committed. |
| `.gitignore` | `.env*` then `!.envrc`. No exception for the example: `example.env` doesn't match. |
| `.envrc` | Loads `.env` (below). |
| Setup script | Creates, migrates and updates `.env` with `setup_env_file`, then lists empty settings with `report_empty_settings`. |

## Setup script

Copy both functions from `env-file.sh` (in this skill's directory) into the
project's setup script, or into its shared bash library if it has one,
unchanged. Bash style follows the bash-programming skill. Then in `main`:

```bash
    cd "$ROOT"                      # the directory that holds .env
    setup_env_file example.env      # sets ENV_FILE to the real file
    # ...generate or fill settings here...
    report_empty_settings .env '^(OPTIONAL_A|OPTIONAL_B)$'
```

- Run it from the directory holding `.env`; for a subdirectory (e.g.
  `website/`) the real file goes in `secrets_/website/.env`, so two `.env`
  files in one repo never share a file.
- To write a value, edit `"$ENV_FILE"`, never `.env`: `sed -i` on the link
  replaces it with a plain copy. Example, generating a token once:

  ```bash
  if grep -q '^API_TOKEN=$' "$ENV_FILE"; then
      sed -i '' "s/^API_TOKEN=\$/API_TOKEN=$(openssl rand -hex 32)/" "$ENV_FILE"
  fi
  ```
- To read a setting in a script, source the file in a subshell:
  `value="$(set -e; source "$ENV_FILE"; echo "$NAME")"`.
- The second argument of `report_empty_settings` names settings that may be
  left empty. It prints names, never values.
- New settings: add them to `example.env`; the next setup run appends them to
  existing `.env` files. Removing a setting from `example.env` doesn't remove
  it from `.env`.

## .envrc

```bash
# Load settings that are not in source control (scripts/setup creates .env)
watch_file .env
if [[ -f .env ]]; then set -a; source .env; set +a; fi
```

`set -a` exports every setting; `watch_file` reloads when it changes.

## .gitignore

```gitignore
.env*
!.envrc
```

Remove old exceptions such as `!.env.example` or `!.env.sample`.

## Converting an existing project

1. `git mv .env.example example.env` (likewise `.env.sample`, `env.example`,
   `.env.template`). Fix every reference: grep for the old name in docs,
   scripts, CI and `.gitignore`.
2. Add the functions and calls to the setup script (create `scripts/setup` if
   there is none).
3. Fix `.gitignore` and `.envrc` as above.
4. Run the setup step. It moves an existing plain `.env` into `secrets_` and
   links it; if a stored copy already exists and differs, it stops and asks
   for a merge. Never overwrite or print a real `.env`: it holds secrets.
   Check the result with `readlink .env`, not by reading the file.
5. Update the docs (README/SETUP): run the setup script, fill in the settings
   it lists in `.env`, which links to `.git/secrets_/…/.env`.
