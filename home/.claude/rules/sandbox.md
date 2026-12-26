# Claude Code sandbox

- Run these alone in the session directory: `git commit|tag|fetch|pull|push|cherry-pick|rebase|merge|revert|worktree`, `gh`, `glab`, `devcenter`, `docker`, `ssh`, `scp`, `rsync`. A chain, pipe or `$( )` keeps them sandboxed, where signing and SSH fail.
- Cross-repo Git commands may stay sandboxed too. After a sandbox failure, retry only the affected command with `dangerouslyDisableSandbox`. Use `git -C <repo> <verb>`.
- Put every approval explanation in the Bash `description` field, in one or two plain sentences.
- Never combine a sandbox exception with other commands. Run status and log separately.
- Use `git switch --no-track -c <branch> origin/main` to avoid writing upstream settings until the approved push.
