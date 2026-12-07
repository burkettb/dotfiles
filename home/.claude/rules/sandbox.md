# Claude Code sandbox

- These tools run outside the sandbox by policy (`sandbox.excludedCommands`), but only when the tool is the entire Bash call and runs in the session's working directory: `git commit|tag|fetch|pull|push|cherry-pick|rebase|merge|revert|worktree`, `gh`, `glab`, `devcenter`, `docker`, `ssh`, `scp`, `rsync`. Inside the sandbox they fail on `~/.gnupg` (signing), `~/.ssh` keys (fetch/push) and `.git/config` or `.git/worktrees` writes (worktree add/remove).
- Issue each as its own call: no `&&`/`;` chain, pipe or `$( )`. A leading `cd` into the session's own working directory is fine. Put `git log`, `git status`, or `tail` in the next call.
- Another repo is different: `git -C <repo> commit` and `cd <repo> && git fetch` stay sandboxed whatever `excludedCommands` says, so signing and ssh fail. Run that one git command on its own with `dangerouslyDisableSandbox` (prefer `git -C <repo> <verb> ...`) and say in the description why. Same for `devcenter`, `gh` and friends pointed at another repo.
- Never set `dangerouslyDisableSandbox` on a chained call that includes these tools; the PreToolUse hook denies it.
- `git switch -c <branch> origin/main` writes upstream tracking to `.git/config`, which the sandbox blocks; add `--no-track` and let `git push -u` set it.
- The approval explanation goes in the Bash `description` field: one or two plain sentences, not a 5-word label.
