# Claude Code sandbox

- Run tools listed in `sandbox.excludedCommands` alone in the session directory. Chains, pipes and substitutions can keep them sandboxed.
- Cross-repo Git commands may stay sandboxed too. After a sandbox failure, retry only the affected command with `dangerouslyDisableSandbox`. Use `git -C <repo> <verb>` and explain why in the Bash description.
- Never combine a sandbox exception with other commands. Run status and log separately.
- Use `git switch --no-track -c <branch> origin/main` to avoid writing upstream settings until the approved push.
