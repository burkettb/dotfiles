---
name: babysit
description: Watch an open PR through CI and review bots, fix what's real, and stop when it's ready for Brandon to merge. Use when Brandon says babysit, watch this PR, or get it green.
---

# Babysit

Brandon saying babysit or get it green authorizes pushing fix commits to this PR's branch. If he only asked you to watch, stay read-only and report. Neither covers merging, force-pushing, pushing to the default branch, or replying to a human.

## Waiting

Handle what's already on the PR, then call `watch_pull_request` and end the turn. Call `unwatch_pull_request` before asking Brandon anything or handing back. A wake that needs nothing ends silently. Never write a sleep or polling loop.

Without T3's watch tools, check once with `gh pr checks <pr>`, `gh pr view <pr> --comments` and a `gh api graphql` query for the PR's `reviewThreads` (`isResolved` and comments, every page), since `gh pr view` leaves out inline threads. Handle what's there, report, and stop.

## Before the first fix

- `git fetch`, then work in a clean worktree at the PR's current head. The local branch may hold another thread's unpushed commits.
- Record `git diff --shortstat origin/<base>...HEAD`, where `<base>` is the PR's own base branch.

## Each wake

- Read checks for the current head only. Handle every comment that's still unresolved or unanswered, even if it's older than the last push.
- Verify every bot finding against the code. Fix real ones with the smallest change, prove it, commit under the repo's conventions, and push as its own command.
- Failing check: read its log (`ci_logs`) and tell a real break from a flake. Rerun a suspected flake once (`ci_rerun`); a second failure is real.
- False positive or low-value bot ask: reply with one line of evidence (`file:line` or command output), then resolve the thread.
- Human comment: draft the reply or the fix in chat and stop for Brandon. Never post to people.
- Before each push, check that the remote head hasn't moved, every outgoing commit is your fix, and the diff hasn't grown noticeably past the recorded size. Otherwise stop and ask.

## Ready

`git fetch` first. If the branch is BEHIND or DIRTY, a rebase needs a force push, so hand Brandon the exact command instead of running it.

Ready means required checks green on the head, every bot finding fixed or answered, and no unresolved threads. Unwatch and report: PR link, head SHA, what changed while babysitting, and anything answered instead of fixed.
