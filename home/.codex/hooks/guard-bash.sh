#!/usr/bin/env bash
# Codex PreToolUse adapter for ~/.claude/hooks/guard-bash.sh. Codex sends the
# same payload (tool_input.command, cwd) and accepts the same deny JSON, but not
# "ask": it marks the hook failed and runs the command. So for "ask" (and for a
# write through gh api, which the guard leaves to Claude's permission rules):
#   - if ~/.codex/rules/*.rules already prompt for the command, stay quiet and
#     let Codex prompt, passing the guard's reason along as context
#   - otherwise deny, so Codex reissues it in a form the rules catch or hands
#     Brandon the command
# Fails closed: if jq or the guard is missing, breaks, runs past 4 seconds (the hook
# timeout is 5) or gives no clear verdict, the command is denied.
# Dry run:
#   echo '{"tool_input":{"command":"git push origin main"},"cwd":"'"$PWD"'"}' | ~/.codex/hooks/guard-bash.sh
set -u
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
blocked() { # no jq here, it may be what is missing
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"The Bash guard could not check this command: %s. Tell Brandon."}}\n' "$1"
  exit 0
}
command -v jq >/dev/null 2>&1 || blocked "jq is not installed (brew install jq)"
guard="$HOME/.claude/hooks/guard-bash.sh"
[ -x "$guard" ] || blocked "the guard script is missing (run ~/.dotfiles/install.sh)"

# tool_input.command is a string today; join an argv array just in case
input=$(jq -c '.tool_input.command |= (if type == "array" then join(" ") else . end)' 2>/dev/null) && [ -n "$input" ] ||
  blocked "the hook input was empty or unreadable"
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""') || blocked "the hook input was unreadable"
# perl kills whatever the guard started, on timeout and after a normal exit, because a
# leftover child would hold the pipe open
out=$(printf '%s' "$input" | GUARD_ACK=1 perl -e '
  my $pid = fork // exit 1;
  if (!$pid) { setpgrp; exec @ARGV or exit 1 }
  $SIG{ALRM} = sub { kill "KILL", -$pid; exit 1 };
  alarm 4; waitpid $pid, 0; my $failed = $?; alarm 0;
  kill "KILL", -$pid; exit($failed ? 1 : 0)' "$guard" 2>/dev/null) ||
  blocked "the guard script failed or took too long"
if [ "$out" = checked ]; then
  decision="" out=""
else
  decision=$(printf '%s' "$out" | jq -rs 'if length == 1 then .[0].hookSpecificOutput.permissionDecision // empty else empty end' 2>/dev/null) || decision=""
  case $decision in ask | deny) ;; *) blocked "the guard gave no clear verdict" ;; esac
fi
reason=$(printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null)

if [ -z "$decision" ] && printf '%s' "$cmd" | grep -Eq '\bgh +api\b.*(-X|--method)[ =]*(POST|PUT|PATCH|DELETE)\b'; then
  decision=ask reason="gh api write."
fi
case $decision in
  ask) ;;
  "") exit 0 ;;
  *) printf '%s\n' "$out"; exit 0 ;;
esac

# Does Codex's own policy prompt for this exact argv?
rules=()
for f in "$HOME"/.codex/rules/*.rules; do [ -f "$f" ] && rules+=(--rules "$f"); done
policy=""
if [ ${#rules[@]} -gt 0 ] && command -v codex >/dev/null 2>&1; then
  set -f; argv=($cmd); set +f
  policy=$(codex execpolicy check "${rules[@]}" -- "${argv[@]}" 2>/dev/null | jq -r '.decision // empty' 2>/dev/null)
fi
if [ "$policy" = prompt ] || [ "$policy" = forbidden ]; then
  jq -cn --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:("Guard: " + $r)}}'
else
  jq -cn --arg r "Needs Brandon: $reason Codex hooks can't prompt. Reissue it alone with the flag or target right after the subcommand (git push -f origin x, git push origin main, gh api -X POST <path>) so the rules prompt, or give Brandon the exact command." \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
