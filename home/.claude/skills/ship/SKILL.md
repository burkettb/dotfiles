---
name: ship
description: Push and open a PR/MR for work Brandon has already reviewed, branching and committing first when needed. Use when Brandon says ship, ship it, push this, push and open a PR, create the PR, or open the PRs. Never invoke this on your own after finishing changes.
---

# Ship

Only the coordinator runs this flow, after Brandon reviews the changes and explicitly asks to ship in the original conversation. Workers stop at local commits and return the absolute worktree path, branch, commit IDs and check results to the coordinator.

For delegated work, run every step in the worker's reported worktree. Verify the current branch and `HEAD` match the reported branch and tip commit before `git log`, again before pushing and again before opening the PR/MR. Stop on any mismatch.

1. Read `.devcenter/global-standards.yaml` and `.devcenter/standards.yaml` if present, plus any repo contributing docs. Repo conventions beat everything below.
2. `git fetch`. If the work already sits on a branch made for this task, stay on it. Otherwise branch from `origin/main` (or the repo's default branch), never from the current HEAD, which may sit on another fix branch. Default naming: `feature/`, `fix/`, `chore/`, or `experiment/` plus a short kebab-case slug. Never `bugfix/`.
3. Commit. Split by concern: if the work mixes a fix and a refactor, or touches two unrelated areas, make separate commits rather than one mixed one. Conventional Commits without scope (`type: summary`), imperative, lowercase, under 72 characters, no trailing period, no body unless truly needed. The message describes the change, never the tooling or process that produced it. No attribution trailers.
4. Check what will ship: `git log --oneline origin/main..HEAD` (swap in the repo's default branch). Every listed commit must belong to this work. Anything else, stop and ask before pushing.
5. Push, as its own command, never chained onto anything else.
6. Open the PR/MR. Write the title and description through the write-like-me skill: look at the repo's recent PRs first and match their length and shape. Say what changed and why, anything the reviewer should know, and how it was tested if non-obvious. A real PR, not a draft, unless Brandon or the repo says otherwise.
7. Stop. Report the branch name and the PR link, and offer the babysit skill to watch it through CI and review. Don't merge, don't tag, don't deploy, don't start follow-up work.

If blocked, report where you stopped and the current state in the original conversation. If you need another machine, hand off that conversation. Never ask Brandon to approve again in a worker. Don't loop on retries or improvise around the blocker.
