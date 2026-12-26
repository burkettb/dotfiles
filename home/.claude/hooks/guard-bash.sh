#!/usr/bin/env bash
# PreToolUse guard for Claude Code Bash calls. Reads the hook JSON on stdin and
# prints one decision JSON line on stdout. Five rules:
#   1. deny any command that touches a credential store or runs a key or token
#      dump, sandboxed or not
#   2. deny dangerouslyDisableSandbox on an excluded tool used in a compound call
#      (sandbox.excludedCommands only matches a standalone call, so the bypass is
#      the wrong fix; the right fix is to re-issue the tool alone)
#   3. force a prompt ("ask") for remote-server, cloud-account and history writes
#   4. force a prompt for GitHub writes that can land on main or change a repo
#      without a PR (agents act as Brandon's GitHub identity)
#   5. force a prompt for risky git pushes (default branch, force, delete, tags);
#      feature-branch pushes fall through
# Anything else falls through (exit 0, no output) to the normal permission flow.
# Without jq, or on input it can't parse, the hook asks instead of allowing.
# settings.json sets "onFailure": "block", so a crash or timeout blocks the call.
# Must run on macOS /bin/bash 3.2.
# Tests: tests/guard-bash.test.sh
# Dry run:
#   echo '{"tool_input":{"command":"git push origin main"}}' | ~/.claude/hooks/guard-bash.sh
set -uf
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

ask_raw() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$1"
  exit 0
}
command -v jq >/dev/null 2>&1 || ask_raw "guard-bash.sh can't find jq, so none of its rules ran on this command. Check it by hand; fix with brew install jq."

input=$(cat)
[ -n "$input" ] || ask_raw "guard-bash.sh got no hook input, so none of its rules ran. Check this command by hand."
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""' 2>/dev/null) ||
  ask_raw "guard-bash.sh couldn't parse the hook input, so none of its rules ran. Check this command by hand."
off=$(printf '%s' "$input" | jq -r '.tool_input.dangerouslyDisableSandbox // false' 2>/dev/null) || off=false
cwd=$(printf '%s' "$input" | jq -r '.cwd // ""' 2>/dev/null) || cwd=""
[ -n "$cmd" ] || { [ -z "${GUARD_ACK:-}" ] || echo checked; exit 0; }

decide() { # if jq can't encode the verdict, exit 2 blocks the call instead of allowing it
  jq -cn --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:$d,permissionDecisionReason:$r}}' ||
    { printf 'guard-bash.sh (%s): %s\n' "$1" "$2" >&2; exit 2; }
  exit 0
}

# Matching copies of the command. Newlines become " ; " so each line is its own
# command. flat drops quotes, backslashes and braces, so "$HOME"/.aws, ${HOME}/.aws
# and ~/".aws" all read as $HOME/.aws. cmdpos also unwraps sh -c / eval bodies and
# blanks quoted strings that contain spaces or separators (commit messages, search
# patterns like 'a|b'), so a tool named in prose doesn't count as running it. acts is
# the same, but blanks strings only in the arguments of tools that search or record
# text, because any other program might run the string. Where quoting gets hard to
# follow ($( ) or backticks inside double quotes, a heredoc, $'..', an unclosed
# quote), the rest of the command stays visible in both.
# awk does the work because ${cmd//x/y} takes about 10 seconds on a 17 KB command in
# Bash 3.2, past the hook's timeout.
nl=$'\n'
one=$(printf '%s' "$cmd" | awk 'NR > 1 { printf " ; " } { printf "%s", $0 }')
flat=$(printf '%s' "$one" | tr -d "\"'\\\\{}")
unquote() { # unquote <1 to blank strings only for text tools, else 0>
  printf '%s' "$cmd" | LC_ALL=C awk -v picky="$1" '
  BEGIN {
    RS = "\001"
    text = "^[[:space:]]*(rg|grep|egrep|fgrep|git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+(commit|log)|devcenter[[:space:]]+(task|log)|(gh|glab)[[:space:]]+(pr|mr|issue|search))[[:space:]]"
  }
  function emit(t) { # tail: what precedes the next quote. here: the current simple command
    gsub(/\n/, " ; ", t); printf "%s", t
    tail = tail t; gsub(/[[:space:]]+/, " ", tail)
    if (length(tail) > 40) tail = substr(tail, length(tail) - 39)
    here = here t
    if (here ~ /[$<>]\(|`/) picky = 2 # the output of $( ) or <( ) can be run, so hide nothing more
    if (match(here, /.*[;&|]/)) here = substr(here, RLENGTH + 1)
    if (length(here) > 400) here = substr(here, 1, 400)
  }
  { s = s $0 }
  END {
    while (match(s, /["\047\\#<]/)) {
      p = RSTART; q = substr(s, p, 1); rest = substr(s, p + 1) # emit() resets RSTART
      emit(substr(s, 1, p - 1))
      if (q == "\\") { # an escaped character is never a quote
        if (substr(rest, 1, 1) != "\n") emit(substr(rest, 1, 1))
        s = substr(rest, 2); continue
      }
      if (q == "#") { # a comment stays visible, but an apostrophe in it is not a quote
        n = 0
        if (tail == "" || tail ~ /[[:space:];&|()]$/) { n = index(rest, "\n"); n = n ? n - 1 : length(rest) }
        emit(q substr(rest, 1, n)); s = substr(rest, n + 1); continue
      }
      if (q == "<") {
        if (substr(rest, 1, 1) == "<") { s = q rest; break }
        emit(q); s = rest; continue
      }
      closed = 0
      if (q == "\047") {
        n = index(rest, q)
        if (n && tail !~ /\$$/) { body = substr(rest, 1, n - 1); after = substr(rest, n + 1); closed = 1 }
      } else {
        body = ""; t = rest
        while (match(t, /["\\]/)) {
          if (substr(t, RSTART, 1) == q) {
            body = body substr(t, 1, RSTART - 1); after = substr(t, RSTART + 1); closed = 1; break
          }
          body = body substr(t, 1, RSTART + 1); t = substr(t, RSTART + 2)
        }
        if (body ~ /\$\(|`/) closed = 0
      }
      if (!closed) { s = q rest; break }
      s = after
      if (tail ~ /(^|[^[:alnum:]_-])(-[A-Za-z]*c|eval)[[:space:]]+(--[[:space:]]+)?$/) emit(" ; " body " ;")
      else if (body ~ /[[:space:];&|()<>]/ && (!picky || (picky == 1 && here ~ text))) emit("_")
      else emit(body)
    }
    emit(s)
  }' | sed -E "s/(^|[^[:alnum:]_-])(-[A-Za-z]*c|eval)[[:space:]]+(--[[:space:]]+)?[\"']/\1\2 ; /g" | tr -d "\"'\\\\{}"
}
cmdpos=$(unquote 0)
acts=$(unquote 1)

# 1. credential stores and key operations.
#    Paths: every spelling of a home directory ($HOME, ~, ~user, /Users/x) becomes
#    ~, then each word is checked as a home path, or, when the call runs in or cds
#    into a home directory, as a path relative to it. ~/.ssh/config, known_hosts and
#    ~/.aws/config stay readable on purpose. A glob is denied when it could expand
#    to a protected path. Public keys (~/.ssh/*.pub) are readable only when the whole
#    command has no $, (, { or backtick besides $HOME: the shell could use those to
#    turn a .pub name into the private key.
plain=1
printf '%s' "$one" | sed -E 's/\$(HOME|\{HOME\})([^A-Za-z0-9_]|$)/\2/g' | grep -q '[$({`]' && plain=""
protected=".aws/credentials .aws/sso .aws/cli .ssh/id_ .gnupg .docker/config.json .netrc .git-credentials .npmrc .pypirc Library/Keychains .codex/auth.json .config/gh/hosts.yml .t3/userdata/secrets .local/share/atuin .kube .config/gcloud"
canon() { # canon <home-relative path>: sets c to the path with . and .. resolved
  local IFS=/ seg
  c=""
  for seg in $1; do
    case $seg in
      '' | .) ;;
      ..) case $c in */*) c=${c%/*} ;; *) c="" ;; esac ;;
      *) c=${c:+$c/}$seg ;;
    esac
  done
}
is_secret() { # is_secret <canonical home-relative path>
  local p=$1 pre q IFS=' '
  case $p in
    .aws/config | .ssh/config | .ssh/known_hosts | .ssh/known_hosts.old) return 1 ;;
    .ssh/*[!A-Za-z0-9._*@+-]*.pub) ;; # id_x$IFS.pub could expand to the private key
    .ssh/*.pub) [ -n "$plain" ] && return 1 ;;
  esac
  case $p in
    .aws | .aws/* | .ssh | .ssh/* | .gnupg | .gnupg/* | .kube | .kube/* | .config/gcloud | .config/gcloud/* | \
      Library/Keychains | Library/Keychains/* | .t3/userdata/secrets | .t3/userdata/secrets/* | \
      .local/share/atuin | .local/share/atuin/* | .docker/config.json | .netrc | .git-credentials | \
      .npmrc | .pypirc | .codex/auth.json | .config/gh/hosts.yml) return 0 ;;
  esac
  case $p in *[*?[]*) ;; *) return 1 ;; esac
  pre=${p%%[*?[]*}
  is_secret "$pre" && return 0
  for q in $protected; do case $q in "$pre"*) return 0 ;; esac; done
  return 1
}
home_rel() { # home_rel <absolute path>: prints the path relative to $HOME, or fails
  case $1 in "$HOME") printf '/' ;; "$HOME"/*) printf '/%s' "${1#"$HOME"/}" ;; *) return 1 ;; esac
}
cred_path() { # prints the first word that names a protected path
  local h toks t prev="" b bases="" r IFS
  add() { case "$nl$bases$nl" in *"$nl$1$nl"*) ;; *) bases="$bases$nl$1" ;; esac; } # once each: every word is checked against every base
  h=$(printf '%s' "$flat" | sed -E \
    -e 's#\$HOME([^A-Za-z0-9_]|$)#~\1#g' \
    -e 's#(^|[[:space:]=:(<>|;&`])(~[A-Za-z0-9._-]*|/Users/[^/[:space:]:]+|/var/root)(/|[[:space:]:;&|)]|$)#\1~\3#g')
  toks=$(printf '%s' "$h" | tr -s ' \t;&|()<>=:,`' '\n')
  r=$(home_rel "$cwd") && bases=$r
  printf '%s' "$h" | grep -Eq '(^|[;&|(])[[:space:]]*cd[[:space:]]*($|[;&|)])' && bases="$bases$nl/"
  IFS=$nl
  set -- $toks
  for t in $toks; do
    case $prev in cd | pushd | -C | --directory)
      case $t in
        "~") add / ;;
        "~/"*) add "${t#\~}" ;;
        /* | -* | \$* | .) ;;
        *) [ -n "$r" ] && add "$r/$t" ;;
      esac ;;
    esac
    prev=$t
  done
  set -- $# $bases # every word is checked against every folder, which has to fit in the hook timeout
  [ $(($1 * $#)) -gt 50000 ] && { printf 'too many'; return; }
  for t in $toks; do
    case $t in
      "~" | "~/"*) canon "${t#\~}"; is_secret "$c" && { printf '%s' "$t"; return; } ;;
      /* | -* | \$* | "~"*) ;;
      *) for b in $bases; do canon "$b/$t"; is_secret "$c" && { printf '%s' "$t"; return; }; done ;;
    esac
  done
}
hit=$(cred_path)
[ "$hit" = "too many" ] && decide ask "This command names too many folders to check for credential paths in time. Split it up."
case $hit in
  *.pub) [ -z "$plain" ] && decide deny "Public key path ($hit) in a command that uses \$, (, { or a backtick, which could turn it into the private key. Re-issue it as a plain command that only reads the public key." ;;
esac
[ -n "$hit" ] && decide deny "Credential store path ($hit). These are denied on purpose; ask Brandon for the non-secret part (profile name, host alias) or ask him to run the command himself."

#    Key and token dumps count only in command position, so a commit message or a
#    search pattern that names one passes.
at='(^|[;&|(`]|\$\()[[:space:]]*((([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*)|sudo|env|exec|command|builtin|nohup|time|xargs|if|elif|then|else|while|until|do|!)[[:space:]]+(-[^[:space:]]+[[:space:]]+)*)*([^[:space:];&|]*/)?'
keyop='(ssh-add([[:space:];&|)]|$)|ssh-keygen([[:space:]]+[^;&|]*)?[[:space:]]+-[A-Za-z]*y|security[[:space:]]+((find|dump)-|export)|aws[[:space:]]+configure[[:space:]]+(export-credentials|get[[:space:]]+[^;&|]*(secret|token|key))|gh[[:space:]]+auth[[:space:]]+(token|status[^;&|]*(-t|--show-token)))'
if printf '%s' "$cmdpos" | grep -Eq "$at$keyop"; then
  decide deny "Key or token operation (ssh-add, ssh-keygen -y, security find/dump/export, aws configure export-credentials/get, gh auth token). These are denied on purpose; ask Brandon to run it himself."
fi

# 2. excluded tools must be standalone calls. A single excluded command carrying
#    only a leading "cd <dir> &&" or a "git -C <dir>" is tolerated: the harness
#    resets cwd after every call, so cross-repo work has no other way to target
#    the repo, and nothing else rides along under the flag.
excl='(^|[;&|(]|\$\() *(ssh|scp|rsync|gh|glab|devcenter|docker)\b|\bgit +(-C +[^ ;&|]+ +)?(commit|tag|fetch|pull|push|cherry-pick|rebase|merge|revert|worktree)\b'
compound='&&|\|\||;|\||\$\(|`'
rest=$(printf '%s' "$cmd" | sed -E 's/^[[:space:]]*cd[[:space:]]+[^;&|]+&&[[:space:]]*//')
if [ "$off" = "true" ] && printf '%s' "$rest" | grep -Eq "$excl" && printf '%s' "$rest" | grep -Eq "$compound"; then
  decide deny "This tool is in sandbox.excludedCommands and already runs outside the sandbox when it is the whole call. Re-issue it alone: no && or ; chain, no pipe, no \$( ). For another repo, run 'git -C <repo> <verb>' alone with dangerouslyDisableSandbox; a leading 'cd <other dir> &&' keeps the call sandboxed. Put git log/status/tail in the next call."
fi

# 3. outward or destructive actions get a prompt with context
outward='\bssh\b.*\b(sudo|rsync|rm |mv |cp |chown|chmod|systemctl|nohup|tee )'
outward="$outward"'|\baws +(ec2 +(start|stop|reboot|terminate|modify|create|delete)|ecs +(update|run-task|stop-task|create|delete|register|deregister)|rds +(modify|delete|reboot|restore|create|start|stop)|iam +(create|put|attach|detach|delete|update|add|remove)|s3 +(rm|sync|cp|mv|rb)|s3api +(put|delete|create)|secretsmanager +(put|update|create|delete|rotate)|ssm +(put|delete|send-command|start-automation)|lambda +(invoke|update|create|delete)|wafv2 +(update|associate|disassociate|create|delete|put)|elbv2 +(create|modify|delete|register|deregister|set)|scheduler +(create|update|delete)|cloudformation +(create|update|delete|deploy)|eks +(update|create|delete)|route53 +change)'
outward="$outward"'|\b(terraform|tofu)( +-chdir=[^ ]+)? +(apply|destroy|import)|\bgh +pr +(close|reopen|merge)|\bglab +mr +(close|merge|reopen)|\bglab +api +.*(--method|-X) +(PUT|DELETE)'
outward="$outward"'|\bgit +(branch +-D|stash +drop|reset +--hard|rebase +--root|filter-repo|filter-branch)'
# a pipe or >( ) into a shell can run text that a search tool printed
printf '%s' "$cmdpos" | grep -Eq '(\||>\()[^;&|]*\b(ba|z|da|k)?sh\b' && acts=$flat
if printf '%s' "$acts" | grep -Eq "$outward"; then
  decide ask "Outward or destructive action. Name the approved plan step it belongs to before Brandon confirms."
fi

# 4. GitHub writes that skip the PR flow. gh api sends POST whenever it has
#    fields (-f/-F/--input) unless the call says GET; GraphQL asks on mutations
#    or a query it can't see (--input, @file, $( )).
ghask() { decide ask "GitHub write as Brandon that can land on main or change the repo without a PR ($1). Name the approved plan step it belongs to before Brandon confirms."; }
if printf '%s' "$cmdpos" | grep -Eq '\bgh[[:space:]]+(repo[[:space:]]+(delete|edit|rename|archive|unarchive|sync)|secret[[:space:]]+(set|delete|remove)|variable[[:space:]]+(set|delete)|release[[:space:]]+(create|delete|edit|upload))\b'; then
  ghask "gh repo/secret/variable/release change"
fi
if printf '%s' "$cmdpos" | grep -Eq '\bgh[[:space:]]+api\b'; then
  printf '%s' "$flat" | grep -Eiq '(-X|--method)[[:space:]=]*(PUT|POST|PATCH|DELETE)' && ghask "gh api write"
  # endpoints: the first positional word after each "gh api", skipping flag values
  eps="" gh=false api=false skipv=false
  for w in $flat; do
    if $api; then
      if $skipv; then skipv=false; continue; fi
      case $w in
        -X | --method | -H | --header | -f | -F | --field | --raw-field | --input | -q | --jq | -t | --template | --hostname | -p | --preview | --cache) skipv=true ;;
        -*) ;;
        *) eps="$eps $w"; api=false ;;
      esac
      continue
    fi
    case $w in gh) gh=true ;; api) $gh && api=true; gh=false ;; *) gh=false ;; esac
  done
  case $eps in
    " graphql") printf '%s' "$flat" | grep -Eiq 'mutation|--input|=@|\$\(' && ghask "gh api graphql mutation" ;;
    *) printf '%s' "$flat" | grep -Eq '(^|[[:space:]])(-[fF]|--field|--raw-field|--input)' &&
      ! printf '%s' "$flat" | grep -Eiq '(-X|--method)[[:space:]=]*GET' &&
      ghask "gh api with fields defaults to POST" ;;
  esac
fi

# 5. risky pushes ask; a push to a feature branch falls through. Covers every
#    spelling (git push, git -C <dir> push, cd <dir> && git push, quoted refs).
#    Risky means: main/master or the default branch of the named remote or origin,
#    force, delete, tags (--tags, --follow-tags, push.followTags), --all or
#    --mirror, a bare push while on a default branch, a remote with
#    remote.<name>.push set or no known default branch, or a push the hook can't read.
if printf '%s' "$flat" | grep -Eq '\bgit( +(-[Cc] +[^ ]+|--[a-z-]+(=[^ ]+)?))* +push\b'; then
  risky() { decide ask "Risky push: $1. Brandon approves pushes to the default branch, force pushes, deletes and tag pushes himself; quote where he said to."; }
  printf '%s' "$rest" | grep -Eq "$compound" && risky "push inside a compound command"
  dir=$cwd
  resolve() { local d=${1//[\"\']/}; d=${d/#\~/$HOME}; case $d in /*) printf '%s' "$d" ;; *) printf '%s/%s' "$dir" "$d" ;; esac; }
  lead=$(printf '%s' "$cmd" | head -1 | sed -nE 's/^[[:space:]]*cd[[:space:]]+([^;&|]*[^;&|[:space:]])[[:space:]]*&&.*/\1/p')
  [ -n "$lead" ] && dir=$(resolve "$lead")
  words=($(printf '%s' "$rest" | tr -d "\"'\\\\"))
  in_push=false skip=false remote="" refs=()
  for ((i = 0; i < ${#words[@]}; i++)); do
    w=${words[i]}
    if ! $in_push; then
      case $w in
        -C) dir=$(resolve "${words[i+1]-}"); i=$((i + 1)) ;;
        -c)
          kv=$(printf '%s' "${words[i+1]-}" | tr '[:upper:]' '[:lower:]')
          case $kv in push.followtags=false | push.followtags=no | push.followtags=off | push.followtags=0) ;;
            push.followtags*) risky "-c $kv" ;; esac
          i=$((i + 1)) ;;
        push) in_push=true ;;
      esac
      continue
    fi
    if $skip; then skip=false; continue; fi
    case $w in
      --force* | --delete | --mirror | --all | --tags | --follow-tags | --prune) risky "$w" ;;
      -o | --push-option | --repo | --receive-pack | --exec) skip=true ;;
      --*) ;;
      -*) [[ $w =~ [fd] ]] && risky "$w" ;;
      *) if [ -z "$remote" ]; then remote=$w; else refs+=("$w"); fi ;;
    esac
  done
  g() { git -C "$dir" "$@" 2>/dev/null; }
  [ "$(g config --bool push.followTags)" = true ] && risky "push.followTags is on"
  cur=$(g symbolic-ref --short HEAD)
  [ -n "$remote" ] || remote=$(g config "branch.$cur.pushRemote" || g config remote.pushDefault || g config "branch.$cur.remote" || echo origin)
  defs=""
  for rm in "$remote" origin; do
    d=$(g symbolic-ref --short "refs/remotes/$rm/HEAD") && defs="$defs ${d#"$rm"/}"
  done
  g symbolic-ref -q "refs/remotes/$remote/HEAD" >/dev/null ||
    risky "default branch of $remote unknown here (git remote set-head $remote -a fixes that)"
  is_main() { case $1 in main | master) return 0 ;; esac; for d in $defs; do [ "$1" = "$d" ] && return 0; done; return 1; }
  # remote.<name>.push can map a bare push or a refspec without :dst anywhere
  conf=$(g config --get-all "remote.$remote.push") &&
    risky "remote.$remote.push is set ($(printf '%s' "$conf" | tr '\n' ' ' | sed 's/ $//'))"
  if [ ${#refs[@]} -eq 0 ]; then
    [ -n "$cur" ] || risky "bare push with no branch checked out in ${dir:-the working directory}"
    is_main "$cur" && risky "bare push from $cur"
  fi
  for r in ${refs[@]+"${refs[@]}"}; do
    case $r in +*) risky "force refspec $r" ;; :*) risky "delete refspec $r" ;; esac
    dst=${r#*:}; dst=${dst#refs/heads/}
    [ "$dst" = HEAD ] && dst=$cur
    [ -n "$dst" ] || risky "unreadable push target $r"
    case $dst in refs/tags/*) risky "tag $dst" ;; esac
    g show-ref --verify --quiet "refs/tags/$dst" && risky "tag $dst"
    is_main "$dst" && risky "push to $dst"
  done
fi
# the Codex adapter asks for this, so silence from a broken guard can't pass for approval
[ -z "${GUARD_ACK:-}" ] || echo checked
exit 0
