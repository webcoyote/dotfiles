# Merge (step 6)

Part of the `bw` skill (`SKILL.md` beside this file): its Setup (`<root>`, `URL`, `GH_GIT`, **Sync main**), stack bookkeeping, step 5 (full check) and **Cleanup** apply here. "Step 6.x" below means the numbered items of this file.

GitHub's `main` accepts changes only through pull requests whose required checks passed on a branch that is up to date with `main`, merged with a merge commit. There is no merge queue, so branches land **one at a time**: only one PR is in flight, and the next branch is rebased after the previous one merges.

**Ready branches**, in landing order: every local branch matching a task ID (`git branch --list '<prefix>-*' --no-merged origin/main`) whose task is Done, has no `needs-input` label, and has a clean worktree. A branch whose `backlogParent` is not `main` lands only after its parent has merged. Order by stack position (bottom first), then by dependencies, then by the commit date of the branch tip (oldest first).

For each ready branch `<b>` (task `<id>`, worktree `$WT`):

1. **Sync main.** If `backlogParent` names a branch that is now merged into `origin/main`, set `backlogParent` to `main`. If that branch had an open PR whose base was the parent, retarget it: `gh pr edit <b> --base main`.
2. **Check nobody else changed the branch.** `"${GH_GIT[@]}" ls-remote "$URL" refs/heads/<b>` gives the remote tip (empty if never pushed). If it is not empty and not an ancestor of the local branch (`git merge-base --is-ancestor <remote-sha> <b>`), someone else pushed. Stop landing this branch, add a task comment, report it, and go to the next.
3. **Rebase** only this branch's own commits onto main:
   `git -C "$WT" rebase --onto origin/main "$(git -C <root> config branch.<b>.backlogBase)"`, then on success
   `git -C <root> config branch.<b>.backlogBase "$(git -C <root> rev-parse origin/main)"`.
   (If `backlogBase` is unset, as on branches from older runs, use `git -C "$WT" rebase origin/main`.)
   - Clean rebase: go on.
   - Conflicts: `git -C "$WT" rebase --abort`, then resolve them in a fresh context. Start a subagent (Agent tool, `general-purpose`): "In worktree `<WT>`, run `git rebase --onto origin/main <backlogBase>` for branch `<b>` and resolve the conflicts, keeping the intent of both sides (read `backlog task view <id> --plain` in `<root>` for this branch's intent and `git log` on main for the other side). Then run the full check (step 5.3). Do not push. Reply: resolved / failed, what you changed, check results." If it resolves them, update `backlogBase` as above. If it fails, add `--comment` and `--add-label needs-input` to the task, report, and go to the next branch.
   - After any conflict resolution, the full check must pass locally before pushing.
4. **Push.** `"${GH_GIT[@]}" push --force-with-lease=refs/heads/<b>:<remote-sha from 2.> "$URL" <b>:refs/heads/<b>` (for a branch never pushed, drop `--force-with-lease`). Only task branches are ever force-pushed; never push to `main`.
5. **Pull request.** If `gh pr view <b> --json number,state,baseRefName` finds none open, create one:
   `gh pr create --base main --head <b> --title "<ID>: <task title>" --body "<final summary, what was verified, what was not>"`.
   Then `gh pr merge <b> --auto --merge`. If the PR is already mergeable, this merges it at once. If the repository does not allow auto-merge, skip `--auto`: wait (step 6 below) until checks pass, then run `gh pr merge <b> --merge`.
6. **Wait** with a background Bash command (`run_in_background`), not a foreground sleep:

   ```bash
   b=<branch>; end=$((SECONDS+3600))
   while ((SECONDS < end)); do
     pr=$(gh pr view "$b" --json state,mergeStateStatus -q '"\(.state) \(.mergeStateStatus)"')
     case "$pr" in MERGED*|CLOSED*) echo "${pr%% *}"; exit 0;; esac
     case "$pr" in *BEHIND|*DIRTY) echo "${pr##* }"; exit 0;; esac
     failed=$(gh pr checks "$b" --json name,bucket \
              -q '[.[] | select(.bucket=="fail" or .bucket=="cancel") | .name] | join(",")' 2>/dev/null)
     [[ -n "$failed" ]] && { echo "CI_FAILED $failed"; exit 0; }
     sleep 30
   done
   echo TIMEOUT
   ```

   In `automerge`, keep coordinating while it runs; you are notified when it exits.
7. **Act on the result.**
   - `MERGED`: sync main, then `backlog task edit <id> --append-notes "Merged: <PR URL>"`, then clean up this one branch (see **Cleanup** in `SKILL.md`). Children of `<b>` in a stack now land next, starting at 1. Then go to the next branch.
   - `BEHIND` (main moved, e.g. the user merged something) or `DIRTY`: go back to 1 for this branch.
   - `CI_FAILED`: get the failure with `gh run list --branch <b>` and `gh run view <run-id> --log-failed`. Have a subagent fix it in `$WT` (commit, full check, no push), then go back to 1. On a second failure for the same branch, add a task comment with the failure and `--add-label needs-input`, leave the PR open, report, and go to the next branch that does not depend on it.
   - `CLOSED` (closed without merging) or `TIMEOUT`: do not reopen or retry. Comment on the task, report, and go to the next branch that does not depend on it.

Rules:

- Never merge into, commit on, or push to `main` yourself; GitHub merges the PR.
- Never use `--admin`, never disable checks, never edit the ruleset or workflows to get a branch through.
- If `push` or `gh pr create` is refused for permissions, stop landing and report: the sandbox's token needs Contents and Pull requests write access to this repository.
