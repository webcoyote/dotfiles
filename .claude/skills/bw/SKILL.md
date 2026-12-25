---
name: bw
description: Work Backlog To Do tasks by priority, each in its own worktrunk worktree, to their acceptance criteria, and merge finished branches into main through pull requests. "/bw do [ID]" builds one task on a branch from main, "/bw stack [ID]" builds one task on top of the stack, "/bw merge" merges finished branches and stops, "/bw autostack" keeps stacking tasks, "/bw automerge" merges finished branches then keeps implementing and merging tasks unattended. "/bw" alone prints help. Use when the user says "work the next task", "build a stack", "merge the finished branches", "work the backlog unattended", "/bw", or "/backlog-work".
---

# Backlog work

Do Backlog tasks end to end, each in its own git worktree, and merge finished branches into `main` through pull requests.

Use the `backlog` CLI for every Backlog change. Never edit files under `.backlog/` directly.

## Commands

| Command | Does | Pushes / merges |
|---|---|---|
| `/bw` | print this table and stop | — |
| `/bw do [<ID>]` | the next task, or `<ID>`, on a new branch from `main` | no |
| `/bw stack [<ID>]` | the next task, or `<ID>`, on a new branch on top of the stack | no |
| `/bw merge` | merge every ready branch in order (stack bottom first), then stop | yes |
| `/bw autostack` | keep running `stack` until no task qualifies or one needs input | no |
| `/bw automerge [--parallel N]` | `merge`, then keep implementing tasks (as `do`) and merging them until none qualifies; up to N implementers at once (default 2) | yes |

Typical flows: unattended, `automerge`. Review first, `autostack` (or `do` / `stack`), review the branches, then `merge`.

If the user gives no command, or one not in the table, print the table and stop. Map plain requests onto the table ("work the next task" is `do`, "merge what's finished" is `merge`).

Steps by command:

- `do`, `stack`: Setup, then steps 1–5 in this file. Nothing is pushed.
- `merge`: Setup, then `merge.md` (step 6).
- `autostack`, `automerge`: Setup, then `auto.md`. You coordinate implementer subagents, each running `do` or `stack`; `automerge` also merges (`merge.md`).

## Setup (once per run)

1. **Root**: the main checkout, where `.backlog` is (`git rev-parse --path-format=absolute --git-common-dir`, minus the trailing `/.git`). Call it `<root>`.
2. **Backlog config.** Read `backlog config get checkActiveBranches` in `<root>`. If it is `true`, run `backlog config set checkActiveBranches false` and tell the user you did. When it is on, Backlog also reads records from other branches and linked worktrees, and several agents creating tasks, drafts, or decisions at once can get the same ID. Then run `backlog doctor` (read-only). If it reports duplicate IDs, stop and show the user; never run `backlog doctor --fix` without their approval.
3. **Remote access.** The sandbox may not be able to use `origin`'s own credentials, so reach GitHub through `gh`. Shell state does not carry between Bash calls, so put these two lines at the start of every command that uses them:

   ```bash
   URL="https://github.com/$(gh repo view --json nameWithOwner -q .nameWithOwner).git"
   GH_GIT=(git -C <root> -c credential.helper= -c 'credential.helper=!gh auth git-credential')
   ```

4. **Sync main** (referred to by the steps below):

   ```bash
   "${GH_GIT[@]}" fetch "$URL" '+refs/heads/main:refs/remotes/origin/main'
   ```

   Then, only if `<root>` has `main` checked out and a clean working tree, run `git -C <root> merge --ff-only origin/main`. Otherwise leave `<root>` alone; every step works from `origin/main`.

## Where things live

- **Backlog state** stays in `<root>`. Run every `backlog` command there, so the next pick sees this task as taken at once. Do not run `backlog` inside a worktree.
- **Code** changes happen only in the task's worktree.
- **Stack bookkeeping** lives in git config, not in your memory, so it survives context summaries and other sessions can read it:
  - `branch.<b>.backlogParent`: `main`, or the task branch this one is built on.
  - `branch.<b>.backlogBase`: the commit this branch's own work starts from (the parent's tip when the branch was last rebased).
- Shell state does not carry between Bash calls: use absolute paths and `git -C "$WT"`, or start each command with `cd "$WT" &&`.

## 1. Pick the task

If the user named a task, use it. Otherwise:

```bash
backlog task list --status "To Do" --sort priority --json
```

Take the first task that:

- has no label `needs-input` and `needsFeedback` is false (no unanswered questions),
- has every dependency satisfied:
  - **do**: Done in `backlog task view <id> --plain` (`Dependency Graph` section) **and merged**, meaning no unmerged branch is left for it (`git branch --list '<dep-id-lowercase>-*' --no-merged origin/main` prints nothing). A Done dependency still waiting to land is not on main yet, so its code would be missing from the new branch.
  - **stack**: Done, and either merged or on a branch in the current stack (the chain from the stack top down through `backlogParent`).
- has no branch yet: `git branch --list '<id-lowercase>-*'` prints nothing (e.g. `k-0042-*` for `K-0042`).

If none qualifies, say so and stop.

## 2. Read and claim

1. Read `backlog agent-instructions task-execution` if you have not read it in this conversation, and follow it.
2. Run `backlog task view <id> --plain`. Read the description, criteria, questions and answers, notes, references, and comments.
3. If the task cannot be done without a decision from the user, do not start. Record each question on the task and mark it:
   `backlog task ask <id> "<question>" --author @claude` (once per question), then `backlog task edit <id> --add-label needs-input`.
   If you or the coordinator already claimed the task, hand it back: `backlog task edit <id> -s "To Do" --clear-assignees`. Report the questions and stop. If the user is present, ask with AskUserQuestion instead, record the answers with `backlog task answer`, and go on.
4. Claim it: `backlog task edit <id> -s "In Progress" -a @claude`. If it is already In Progress and assigned to `@claude` because the coordinator claimed it for you, skip this. If someone else holds it, stop and report; never use `--take-over` unless the user tells you to.

## 3. Create the worktree

Branch name: the lowercase task ID plus a short kebab slug of the title, e.g. `k-0042-policy-show-expanded`.

**Sync main**, then choose the parent:

- **do**: parent `main`, base ref `origin/main`.
- **stack**: parent is the **stack top**: the unmerged branch that has `backlogParent` set and is no other unmerged branch's `backlogParent`. List candidates with `git config --get-regexp '^branch\..*\.backlogparent$'`, then drop branches that are merged into `origin/main` or no longer exist. Base ref is that branch. If there is no stack yet, use parent `main` and base ref `origin/main`. If there are two tops, stop and ask which stack to extend. If the top is not ready (step 5), stop: do not build on unfinished work.

```bash
wt switch --create <branch> --base <base-ref> --no-cd --yes
WT=$(git worktree list --porcelain | awk -v b="refs/heads/<branch>" '$1=="worktree"{p=$2} $1=="branch"&&$2==b{print p}')
git -C <root> config branch.<branch>.backlogParent <parent>
git -C <root> config branch.<branch>.backlogBase "$(git -C <root> rev-parse <base-ref>)"
```

Worktrees live under `.git/trees_/` (see `~/.config/worktrunk/config.toml`). If `wt switch` fails, report its error and stop; do not fall back to plain `git worktree`.

## 4. Do the work

- Research the current code; do not trust an approach proposed when the task was written.
- Record the plan before coding: `backlog task edit <id> --plan "1. ..."`. If it contains a material product or architecture decision the task did not settle, ask the user (or, unattended, follow step 2.3).
- Work in short loops: change, test, `backlog task edit <id> --append-notes "..." --add-modified-file <path>`.
- Follow the repository's CLAUDE.md / AGENTS.md and the docs they point to (review guidelines, error-message style, user docs to update when behavior or flags change).
- If the work goes beyond the acceptance criteria, stop and ask whether to widen the task or make a follow-up. Do not create tasks, drafts, or decisions without approval.

## 5. Finish

1. Read `backlog agent-instructions task-finalization` and follow it: check only criteria you proved with tests or runs, write `--final-summary`, then `-s Done`.
2. Commit in the worktree on the task branch (never on `main`), following the repository's commit conventions (`git log` on main shows them; messages start with the task ID, e.g. `K-0042: ...`). Leave the worktree clean.
3. Run the repository's full check locally (e.g. `scripts/build`, or whatever CLAUDE.md names) and fix what fails. CI runs the same check, and a red PR blocks the queue.
4. Report: task ID, branch, parent, worktree path, what changed, what was verified and what was not.

The branch is now **ready**: task Done, worktree clean, not merged into `origin/main`, and (in a stack) its parent is ready or merged.

If the work stalls (tests you cannot fix, a missing decision), leave the task In Progress, add `--comment` describing what blocks it, add `--add-label needs-input`, commit what you have on the branch, and report. Such a branch is not ready and is never merged.

## Cleanup

Delete as little as possible. Another agent or session may have just created a worktree or branch and not committed yet. To git it looks merged (its tip is on main), but it is in use.

- Remove only the branch you just landed, after `gh pr view <b> --json state,headRefOid` shows `MERGED` and `headRefOid` equals `git rev-parse <b>`. Run it in `<root>`:
  `wt remove <b> --foreground --yes`, then `git -C <root> config --remove-section branch.<b>` if the section is still there.
  If `wt remove` refuses (dirty worktree, branch not merged), leave everything and report it.
- Never run `wt step prune` (and never with `--min-age 0s`), `git worktree prune`, `git branch -D`, `wt remove -D` / `--force`, `git clean`, or `git reset --hard` in a worktree you did not create in this run.
- Leave the worktrees of stalled or failed tasks, empty or not, for the user. List them in the report.
