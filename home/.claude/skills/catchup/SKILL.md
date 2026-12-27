---
name: catchup
description: Work out where a thread or project stands after time away, checking both Macs, related threads, DevCenter, git, CI and open PRs, then say whether to settle the thread, keep going here or continue in another one. Use when Brandon asks to catch up, where something stands, what's left, what he needs to do, whether he can settle a thread, or says it's been a while.
---

# Catch up

Brandon is coming back to a thread or project and wants to know in 15 seconds whether he's done here and what's his to do. Gather state from every place it lives, check the sources against each other, and give a verdict. Leave his work alone apart from `git fetch`. The one thing you write without asking is DevCenter memory, so nothing is lost when a thread is settled (step 4).

## 1. Pick the scope

In a thread that already did work, the scope is that thread: its original ask, what came of it and what's left. In a fresh thread, it's the repo in the current directory, or the one Brandon names. From a parent folder (`~/dev`, `~/dev-icfcorp`), ask which project unless the question names one or covers all of them; for "all", give each repo a short block. When an action item points into another repo (an ops repo pinning this app's image, a server holding its files), name that repo in the item; `devcenter list` shows related projects. Don't search the disk for other clones.

## 2. Gather

Run independent reads in parallel. Any source can be stale; step 3 deals with that.

- Freshness: `git fetch` as a standalone command, so remote branches and upstream drift are current. If it fails (VPN, auth), say how old the remote data is (`stat -f %Sm .git/FETCH_HEAD`) and carry on.
- Both Macs: always check iris and argo, whichever one you're on. Reach the other with T3 (`t3_environment_links`, then pass its `environmentId` to the thread tools) and with read-only git over `ssh`, for branches, worktrees, uncommitted and unpushed work in the same repo. If it can't be reached, say so in the report instead of skipping it quietly.
- DevCenter: `devcenter task list` gives only ID, status, and title, so also read `.devcenter/tasks.yaml` for branches and notes. Read `.devcenter/context.md`, the 3 most recent dates in `.devcenter/agent-log.md` (the file isn't always in order), and the headings of `.devcenter/decisions.md`. Not attached: say so and continue with the rest.
- Local git: `git status -sb`, `git worktree list`, `git log --oneline -15` on the default branch, and every local branch with its last commit and upstream drift: `git for-each-ref --sort=-committerdate refs/heads --format='%(refname:short) %(committerdate:short) %(upstream:track)'`. Take the default branch from `git symbolic-ref refs/remotes/origin/HEAD`; if that points at a deleted branch, ask the host (`gh repo view -R <owner/repo> --json defaultBranchRef`). For each stash, list its files with `git stash show --include-untracked --name-only stash@{N}`. A stash is often the only copy of work that "vanished".
- CI: what's live comes from the last deploys, not the task list. `gh run list -R <owner/repo> --limit 10`; when a run on the default branch or a tag failed overall, `gh run view <id> -R <owner/repo> --json jobs` shows whether the deploy job itself passed. On GitLab, `glab ci list`.
- PRs/MRs: on GitHub, `gh pr list -R <owner/repo> --author @me` and `gh pr list -R <owner/repo> --search review-requested:@me`; on GitLab, `glab mr list --author=@me` and `glab mr list --reviewer=@me`. Run every `gh`, `glab`, and `git fetch` as a standalone command, not chained after `cd`, so it falls under the sandbox exclusions. GitLab unreachable or 403: run `vpncheck`, report it, and continue without MR data. If `gh` can't see the repo, name the active account from `gh auth status` and continue. Don't switch accounts.
- Past threads. Load the thread tools through ToolSearch and use whichever set the host has; skip this source, and say so in the report, only when neither loads. In both, search on distinctive terms (task IDs, branch and tag names, file names), not the repo name, which also matches the project list in every system prompt, and stop paging once you reach a thread's last real conclusion and anything it left for Brandon; a tail of wordsmithing or chatter isn't it.
  - T3 Code (`t3_thread_*`, Brandon's usual host): `t3_thread_list` for this repo's project on each Mac, once as is and once with `settled: true`, since settled threads drop out of the default list. `t3_thread_search` covers only active threads. For the 2 or 3 most relevant threads, `t3_thread_read` with a limit of about 20 messages, paging back with `beforePosition`.
  - Claude desktop app (`list_sessions` and friends): `list_sessions` with `include_archived: true` (inactive threads auto-archive after 14 days), filtered to sessions whose cwd is this repo or its parent folder, then `search_session_transcripts` with `include_archived: true`. For the 2 or 3 most relevant threads, `list_events` with a limit of about 20, paging back with `before_uuid`.

## 3. Reconcile

The useful findings are where sources disagree:

- Tasks `in_progress` or `next` with no matching branch or recent commits.
- Branches, stashes, or uncommitted work that no task mentions.
- PRs merged or closed while their task is still open; tasks marked done whose branch never merged.
- Deploys or releases that no log entry or task records.
- Action items a past thread handed Brandon that nothing shows as done.
- Lines in context.md that the git history or CI contradicts.

For each open PR or live branch, decide CONTINUE, REWORK or DROP from evidence: already merged or closed, the problem fixed or the code removed on the default branch, someone else's PR further along, or base changes that break its design (a changed API, moved files). A clean rebase doesn't prove it still fits. DROP needs clear evidence; borderline is CONTINUE.

## 4. Decide

Pick one verdict for this thread:

- **Settle this thread.** Its goal is met, dropped or tracked somewhere else, and nothing here still needs Brandon.
- **Keep going here.** This thread is the best place for what's left. An answer or approval only Brandon can give in this thread also counts.
- **Continue in another thread.** Another thread already owns the work, or the rest is better started fresh. Link the thread, or give the opening message for a new one.

If you can't tell whether something was finished, that's not a settle. Name the gap.

Before saying settle or continue elsewhere, save what this thread knows that DevCenter doesn't: mark tasks done only when you've proved it, add a task for real leftovers, record decisions with their reason, correct context lines that are now wrong, and add one `devcenter log` line. Check for an existing entry first so nothing is saved twice. Then run `devcenter sync` and confirm it worked. If it didn't, say so and don't recommend settling yet.

Never settle the thread yourself unless Brandon asks.

## 5. Report

Lead with the verdict. Keep the whole thing under 120 words. Write as if Brandon has never seen the tickets or the code: plain words, no task IDs, link a ticket or PR by what it's about. Leave out any part with nothing in it.

```
**<Settle this thread | Keep going here | Continue in [thread](link)>.** <why, one sentence>

<what this was about and where it ended up, 1-2 sentences>

**Needs you:** <only what Brandon must do or decide, recommendation first, or "nothing">
**Next (optional):** <at most 2 things, and where to do them>
```

For a whole-project catch-up, give each open thread its own verdict line, then one combined "Needs you" list ranked by importance.

Offer loose ends (stale branches, stashes, drift) in one closing line and expand only if he asks. When he picks one:
- Drop: close only PRs this work opened, with a one-line reason, and never a teammate's. Stop processes only by a recorded PID or task id, never by port or name.
- Modernize: rebase in a separate worktree if the checkout is dirty, compare with `git range-diff`, run the touched area's checks, and hand Brandon the force-push command instead of running it.
