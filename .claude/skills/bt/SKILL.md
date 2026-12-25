---
name: bt
description: Triage the highest-priority Backlog draft with the user. Settle every question the work needs, then promote it to a task ("work on it now"), defer it, or archive it. Use when the user says "triage", "triage the backlog", "/bt", or "/backlog-triage".
---

# Backlog triage

Take one draft at a time, highest priority first, and leave it in a state an agent can work from without this conversation.

Use the `backlog` CLI for every Backlog change. Never edit files under `.backlog/` directly.

Triage decides what the work is; it does not do the work. Do not edit, add, or build code or tests, not even a temporary probe. Read code, docs, and git history instead. If settling a question needs something run (reproducing a bug, measuring behavior), make that an acceptance criterion or a note in the draft. You run inside a sandbox, so many reports cannot be reproduced here anyway; not reproducing one proves nothing.

## 0. Check the Backlog config

Once per conversation, in the repository root (where `.backlog` is):

- Run `backlog config get checkActiveBranches`. If it is `true`, run `backlog config set checkActiveBranches false` and tell the user you did. When it is on, Backlog also reads records from other branches and linked worktrees. Then promoting drafts, splitting drafts, or creating decisions while `/backlog-work` or another agent is busy can produce duplicate IDs.
- Run `backlog doctor` (read-only). If it reports duplicate IDs, show the user and stop. Never run `backlog doctor --fix` without their approval.

Run every `backlog` command in the repository root, never inside a worktree under `.git/trees_/`.

## 1. Pick the draft

If the user named a draft (`/bt DRAFT-0021`), use that one. Otherwise:

```bash
backlog draft list --sort priority --json
```

Take the first draft whose `labels` does not contain `deferred`. Skip deferred drafts every time; only the user lifts a deferral (by removing the label or naming the draft). If none is left, say so and stop.

## 2. Understand it

- `backlog draft view <id> --plain`
- Read its references and the code it touches, enough to know what implementing it would take. Do not plan from the draft's wording alone; check the current code.
- `backlog search "<key words>" --plain` for tasks or drafts that duplicate or overlap it.

## 3. Settle the questions

List what an agent would need to know to do the work without asking: scope and what is out of scope, expected behavior, error and edge cases, which approach when there is a real choice, how to verify, and whether docs or the website change (see AGENTS.md).

- Answer what you can from the code, docs, and git history yourself; ask only what is the user's to decide.
- Ask with AskUserQuestion, up to 4 questions per call, each standing on its own. Put your recommendation first. Repeat until nothing is open.
- Check the acceptance criteria: each must be testable. Propose rewrites where they are vague.

Record the answers in the draft so the task stands alone:

- `backlog draft edit <id> --description "..."` for settled scope and decisions
- `backlog draft edit <id> --acceptance-criteria "..." --acceptance-criteria "..."` to replace the criteria
- `backlog draft edit <id> --append-notes "..."` for context that does not belong in the description

If the draft is really several pieces of work, read `backlog agent-instructions task-creation` and propose a split before going on.

## 4. Decide

Show a short summary of the draft as it now stands, then ask with AskUserQuestion:

- **Work on it now** — `backlog draft promote <id>`. Report the new task ID that the command prints; `/bw do` picks it up.
- **Defer** — `backlog draft edit <id> --add-label deferred`. Triage will not offer it again.
- **Archive** — not worth doing: `backlog draft archive <id>`.

## 5. Next

Start again at step 1 with the next draft; do not ask whether to go on. Keep going until no draft is left or the user stops you, and ask only the questions step 3 and step 4 need.
