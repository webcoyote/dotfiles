# autostack and automerge

Part of the `bw` skill (`SKILL.md` beside this file). As coordinator you need `SKILL.md` (Setup, step 1, step 2.4, Cleanup) and, for `automerge`, `merge.md`.

You coordinate. You do not implement or resolve conflicts yourself.

- **`autostack`**: one implementer at a time runs `stack <ID>`, because each task builds on the previous branch. Nothing is pushed or merged. The run ends with the stack built and reported.
- **`automerge`**: first merge every ready branch already there (`merge.md`, stack bottom first). Then two lines of work run at once:
  - **Implement**: up to `--parallel N` implementers (default 2) each run `do <ID>` in their own worktree.
  - **Merge**: you merge ready branches yourself, one at a time (`merge.md`), while implementers work.

Loop:

1. While fewer implementers than allowed are running, find the next task with the step 1 rules (`do` rules for `automerge`, `stack` rules for `autostack`). Skip tasks an implementer is already working on: they are In Progress. Claim the task yourself before starting anything (`backlog task edit <id> -s "In Progress" -a @claude`), so no other implementer can pick it. Then start one subagent for it (Agent tool, `general-purpose`, in the background), so each task gets a fresh context:

   > Invoke the `bw` skill with argument `do <TASK-ID>` (`stack <TASK-ID>` for autostack) in the repository at `<root>`. The task is already claimed for you. The user is not watching: do not ask questions. When a decision is needed, record it as step 2.3 describes and stop. Do not create Backlog tasks, drafts, or decisions, and delete no worktree or branch. Reply with: task ID, outcome (done / needs-input / failed), branch, worktree path, a two-line summary, and checks you could not run.

2. `automerge` only: if no PR is in flight and a branch is ready, start merging it (`merge.md`, up to the background wait).
3. Wait for the next notification (an implementer reply, or the PR wait exiting), record it, and act on it (`merge.md` step 7 for PRs). A finished implementer makes its branch ready. A merged PR can make tasks that depended on it qualify.
4. Before going back to 1, re-read this file and, for `automerge`, `merge.md` (both in `~/.claude/skills/bw/`). After your context has been summarized, re-read `SKILL.md` too. A long run gets its context summarized, and the summary can lose these rules. Do not rely on memory of what is started, ready, or in flight; rebuild it from Git and Backlog. Started tasks have a branch or are In Progress. Ready branches follow step 5's definition. The stack comes from `backlogParent`. An open PR on a task branch with base `main` and auto-merge on (`gh pr list --state open --json headRefName,baseRefName,autoMergeRequest`) is the one in flight.

Stop when no task qualifies, no implementer is running, and (`automerge`) no ready branch is left, or every one left is blocked with `needs-input`.

Rules:

- Never start a task twice. A branch or In Progress status marks it as started. If an implementer died, report its task (branch exists or In Progress, but no reply) as failed. Do not restart it, and do not delete its worktree.
- If two tasks in a row fail for the same reason (broken build, missing tool), stop starting tasks and report rather than burning through the backlog. Keep merging what is ready.
- In `autostack`, a task that ends needs-input or failed ends the stack. Do not stack later tasks on an unfinished branch.
- Drafts are not touched; triage is `/bt`.

Report a table of every task touched: ID, title, outcome (merged with PR link / in stack, not merged / needs-input / failed), branch, parent, and what the user must do (answer questions, review the stack and run `/bw merge`, run suites the sandbox could not, look at a PR left open, remove a leftover worktree). Then list the tasks left in To Do and why each was skipped.
