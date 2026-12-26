#!/usr/bin/env bash
# Feeds synthetic Bash tool calls to the guard hook and checks each decision.
# Builds throwaway remotes and a clone under $TMPDIR; touches nothing else.
#   tests/guard-bash.test.sh
set -u
hook="$(cd "$(dirname "$0")/.." && pwd)/home/.claude/hooks/guard-bash.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/guard-test.XXXX")
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

git init -q --bare -b main "$tmp/remote.git"
git init -q --bare -b trunk "$tmp/upstream.git"
git clone -q "$tmp/remote.git" "$tmp/repo" 2>/dev/null
git -C "$tmp/repo" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
git -C "$tmp/repo" push -q origin main
git -C "$tmp/repo" remote set-head origin main
git -C "$tmp/repo" remote add upstream "$tmp/upstream.git"
git -C "$tmp/repo" push -q upstream main:trunk
git -C "$tmp/repo" fetch -q upstream
git -C "$tmp/repo" remote set-head upstream trunk
git -C "$tmp/repo" tag v1.0
repo="$tmp/repo"

fail=0
verdict() { # verdict <hook input> <hook command...>: ask, deny, none, or broken if the hook failed
  local input=$1 out; shift
  out=$(printf '%s' "$input" | "$@" 2>/dev/null) || { echo broken; return; }
  [ -n "$out" ] || { echo none; return; }
  printf '%s' "$out" | jq -er '.hookSpecificOutput.permissionDecision' 2>/dev/null || echo broken
}
check() { # check <expect: ask|deny|none> <branch> <command>
  git -C "$repo" checkout -q -B "$2"
  got=$(verdict "$(jq -cn --arg c "$3" --arg d "$repo" '{tool_input:{command:$c},cwd:$d}')" "$hook")
  if [ "$got" = "$1" ]; then echo "ok    $1  [$2] $3"; else echo "FAIL  want $1 got $got  [$2] $3"; fail=1; fi
}

# pushes
check none fix/x "git push origin fix/x"
check none fix/x "git push -u origin HEAD"
check none fix/x "git push"
check none fix/x "git -C $repo push -u origin fix/x"
check none fix/x "git log --grep push"
check none fix/x "git push upstream fix/x"
check ask  fix/x "git push origin main"
check ask  fix/x "git push origin \"main\""
check ask  fix/x "git push origin 'main'"
check ask  fix/x "git push origin \"HEAD:main\""
check ask  fix/x "git push origin HEAD:main"
check ask  fix/x "git push origin refs/heads/master"
check ask  fix/x "git -C $repo push origin main"
check ask  fix/x "git -C $repo push --force origin fix/x"
check ask  fix/x "git push --force-with-lease origin fix/x"
check ask  fix/x "git push -uf origin fix/x"
check ask  fix/x "git push origin +fix/x"
check ask  fix/x "git push origin :fix/x"
check ask  fix/x "git push origin --delete fix/x"
check ask  fix/x "git push --tags"
check ask  fix/x "git push --follow-tags origin fix/x"
check ask  fix/x "git -c push.followTags=true push origin fix/x"
check ask  fix/x "git push origin v1.0"
check ask  fix/x "git push upstream trunk"
check ask  fix/x "git push upstream HEAD:trunk"
git -C "$repo" config remote.upstream.push HEAD:trunk
check ask  fix/x "git push upstream"
check ask  fix/x "git push upstream fix/x"
git -C "$repo" config --unset remote.upstream.push
git -C "$repo" remote add nohead "$tmp/upstream.git"
check ask  fix/x "git push nohead trunk"
check ask  fix/x "git push nohead fix/x"
git -C "$repo" remote remove nohead
check ask  fix/x "git add . && git push"
check ask  main  "git push"
check ask  main  "git push -u origin HEAD"
check ask  main  "cd $repo && git push"

# credential paths
check deny fix/x 'cat ~/.aws/credentials'
check deny fix/x 'cat "$HOME"/.aws/credentials'
check deny fix/x 'cat ${HOME}/.aws/credentials'
check deny fix/x 'cat "${HOME}/.aws/credentials"'
check deny fix/x 'cat ~/".aws"/credentials'
check deny fix/x 'cd ~/.aws && cat credentials'
check deny fix/x 'cat ~/.aws/cred*'
check deny fix/x 'cat ~/.a?s/credentials'
check deny fix/x 'cat ~/.*/credentials'
check deny fix/x 'cat ~/dev/../.aws/credentials'
check deny fix/x 'cd ~ && cat .aws/credentials'
check deny fix/x 'cd && cat .aws/credentials'
check deny fix/x 'cd ~/.codex && cat auth.json'
check deny fix/x 'tar -C ~ -cf - .gnupg'
check deny fix/x 'docker run -v ~/.aws:/a alpine cat /a/credentials'
check deny fix/x 'cat /Users/someone/.ssh/id_ed25519'
check deny fix/x 'cat ~/.ssh/*'
check deny fix/x 'cat ~/.codex/auth.json'
check deny fix/x 'cat ~/.config/gh/hosts.yml'
check deny fix/x 'ls ~/.t3/userdata/secrets'
check deny fix/x 'sqlite3 ~/.local/share/atuin/history.db .dump'
check deny fix/x 'cat ~/.netrc ~/.npmrc'
# key and token operations
check deny fix/x 'ssh-add -l'
check deny fix/x 'ssh-add'
check deny fix/x 'ssh-keygen -y -f key'
check deny fix/x 'ssh-keygen -f key -y'
check deny fix/x 'security find-generic-password -s x -w'
check deny fix/x 'security dump-keychain'
check deny fix/x 'bash -c "ssh-add -L"'
check deny fix/x 'true && /usr/bin/ssh-add -L'
check deny fix/x 'if ssh-add -l; then echo y; fi'
check deny fix/x 'while ssh-keygen -y -f key; do break; done'
check deny fix/x 'aws configure export-credentials'
check deny fix/x 'aws configure get aws_secret_access_key'
check deny fix/x 'gh auth token'
check deny fix/x 'gh auth status --show-token'
# readable on purpose, and prose that names a key tool
check none fix/x 'cat ~/.ssh/config'
check none fix/x 'cat ~/.ssh/known_hosts'
check none fix/x 'cat ~/.ssh/id_ed25519.pub'
check none fix/x 'ls ~/.ssh/*.pub'
check deny fix/x 'cat ~/.ssh/id_ed25519.pub ~/.ssh/id_ed25519'
check deny fix/x 'cat ~/.ssh/id_ed25519${IFS}.pub'
check deny fix/x 'cat ~/.ssh/{id_ed25519,x.pub}'
check deny fix/x 'cat ~/.ssh/id_ed25519\ x.pub'
check deny fix/x 'cat ~/.ssh/x.pub/../id_ed25519'
check none fix/x 'cat "$HOME/.ssh/id_ed25519.pub"'
check none fix/x 'cat ${HOME}/.ssh/id_ed25519.pub | pbcopy'
check deny fix/x 'cat ~/.ssh/id_ed25519{.pub,}'
check deny fix/x 'cat ~/.ssh/id_ed25519.pub(:r)'
check deny fix/x 'f=~/.ssh/id_ed25519.pub; cat ${f%.pub}'
check deny fix/x 'cd ~/.ssh && cat `basename id_ed25519.pub .pub`'
check deny fix/x 'cat ~/.ssh/id_ed25519$HOME.pub'
check deny fix/x 'cat ~/.ssh/id_ed25519$HOMEX.pub'
check none fix/x 'cat ~/.aws/config'
check none fix/x 'ls ~/dev/*'
check none fix/x 'rg -n "ssh-add" README.md'
check none fix/x "rg 'ssh-keygen|ssh-add' README.md"
check none fix/x 'grep -E "x;ssh-add" notes.txt'
check none fix/x 'git commit -m "docs: explain ssh-add"'
check none fix/x 'git commit -m "docs: never run ssh-keygen -y; use the agent"'
check none fix/x 'ssh-keygen -Y sign -n git -f key.pub msg'
check none fix/x 'aws configure get region'
check none fix/x 'gh auth status'

# GitHub writes that skip the PR flow
check ask  fix/x 'gh pr merge 12 --squash'
check ask  fix/x 'gh api -X PUT repos/o/r/pulls/1/merge'
check ask  fix/x 'gh api --method=POST repos/o/r/git/refs -f ref=refs/heads/x -f sha=abc'
check ask  fix/x 'gh api -X patch repos/o/r/git/refs/heads/main -f sha=abc -F force=true'
check ask  fix/x 'gh api repos/o/r/merges -f base=main -f head=fix/x'
check ask  fix/x 'gh api -X DELETE repos/o/r/branches/main/protection'
check ask  fix/x 'gh api -X PUT repos/o/r/rulesets/1 --input rules.json'
check ask  fix/x "gh api graphql -f query='mutation { mergePullRequest(input: {pullRequestId: \"x\"}) { clientMutationId } }'"
check ask  fix/x 'gh repo delete o/r --yes'
check ask  fix/x 'gh repo edit --default-branch x'
check ask  fix/x 'gh repo rename r2'
check ask  fix/x 'gh repo archive o/r'
check ask  fix/x 'gh secret set FOO'
check ask  fix/x 'gh release create v1.0'
check ask  fix/x 'gh release delete v1.0'
check ask  fix/x 'gh api -H X-Note:graphql repos/o/r/merges -f base=main -f head=fix/x'
check ask  fix/x 'gh api repos/o/r/merges -f base=main -f note=graphql'
check ask  fix/x 'gh api -H Accept:x graphql -X POST -f query=x'
check none fix/x 'gh api repos/o/r/pulls'
check none fix/x 'gh api -H Accept:application/json graphql -f query=viewer'
check none fix/x 'gh api -X GET search/issues -f q=repo:o/r'
check none fix/x "gh api graphql -f query='query { viewer { login } }'"
check none fix/x 'gh pr view 12'
check none fix/x 'gh pr create --fill'

# no jq, or input it can't parse: ask instead of silently allowing
mkdir "$tmp/nojq"
sed '/^export PATH=/d' "$hook" > "$tmp/nojq/hook"
got=$(printf '%s' '{"tool_input":{"command":"git push origin main"}}' | PATH="$tmp/nojq" /bin/bash "$tmp/nojq/hook" | jq -r '.hookSpecificOutput.permissionDecision')
if [ "$got" = ask ]; then echo "ok    ask  no jq on PATH"; else echo "FAIL  want ask got ${got:-none}  no jq on PATH"; fail=1; fi
got=$(printf 'not json' | "$hook" | jq -r '.hookSpecificOutput.permissionDecision')
if [ "$got" = ask ]; then echo "ok    ask  unparseable input"; else echo "FAIL  want ask got ${got:-none}  unparseable input"; fail=1; fi
got=$(printf '' | "$hook" | jq -r '.hookSpecificOutput.permissionDecision')
if [ "$got" = ask ]; then echo "ok    ask  empty input"; else echo "FAIL  want ask got ${got:-none}  empty input"; fail=1; fi
# rule 2: dangerouslyDisableSandbox on an excluded tool only when it is the whole call
unsb() { # unsb <expect> <command>
  got=$(verdict "$(jq -cn --arg c "$2" --arg d "$repo" '{tool_input:{command:$c,dangerouslyDisableSandbox:true},cwd:$d}')" "$hook")
  if [ "$got" = "$1" ]; then echo "ok    $1  [unsandboxed] $2"; else echo "FAIL  want $1 got $got  [unsandboxed] $2"; fail=1; fi
}
unsb deny "git add -A && git commit -m x"
unsb deny "git -C $repo commit -m x && git log -1"
unsb deny "git -C $repo worktree add ../wt fix/x && cd ../wt"
unsb deny "git merge fix/x; git status"
unsb none "git -C $repo commit -m x"
unsb none "cd $repo && git revert HEAD"
unsb none "git worktree add ../wt fix/x"

# a jq that parses input but can't encode the verdict: the hook must block (exit 2)
mkdir "$tmp/badjq"
printf '#!/bin/sh\ncase "$*" in *-cn*) exit 5 ;; esac\nexec %s "$@"\n' "$(command -v jq)" > "$tmp/badjq/jq"
chmod +x "$tmp/badjq/jq"
sed "s|^export PATH=.*|export PATH=\"$tmp/badjq:\$PATH\"|" "$hook" > "$tmp/badjq/hook"
jq -cn '{tool_input:{command:"git push origin main"},cwd:"/"}' | /bin/bash "$tmp/badjq/hook" >/dev/null 2>&1
rc=$?
if [ "$rc" = 2 ]; then echo "ok    exit 2  verdict encoding fails"; else echo "FAIL  want exit 2 got $rc  verdict encoding fails"; fail=1; fi

# outward actions: running one asks, naming one in quoted text does not
check ask  fix/x 'terraform apply'
check ask  fix/x '"terraform" apply'
check ask  fix/x 'cd infra && tofu -chdir=prod apply'
check ask  fix/x 'git reset --hard HEAD~1'
check ask  fix/x 'bash -c "terraform apply"'
check ask  fix/x "bash -lc 'terraform apply'"
check ask  fix/x 'eval "terraform destroy"'
check ask  fix/x 'echo "$(terraform apply)"'
check ask  fix/x 'echo "`terraform apply`"'
check ask  fix/x 'echo "terraform apply" | sh'
check ask  fix/x 'bash <<< "terraform apply"'
check ask  fix/x "bash -c \$'terraform apply'"
check ask  fix/x 'ssh argo "sudo reboot"'
check ask  fix/x "ssh argo 'terraform apply'"
check ask  fix/x 'tmux send-keys -t 1 "terraform apply" Enter'
check ask  fix/x "bash -c -- 'terraform apply'"
check ask  fix/x "env -S 'terraform apply'"
check ask  fix/x "x='terraform apply'; eval \"\$x\""
check ask  fix/x "printf '%s' 'terraform apply' | sudo sh"
check ask  fix/x "node -e \"require('child_process').execSync('terraform apply')\""
check ask  fix/x "git submodule foreach 'terraform apply'"
check ask  fix/x "git grep --open-files-in-pager='terraform apply; :' foo"
check ask  fix/x "bash <(git log -1 --format='terraform apply')"
check ask  fix/x "git log -1 --format='terraform apply' > >(bash)"
check ask  fix/x "eval \$(git log -1 --format='terraform apply')"
check ask  fix/x "rg 'x y' notes && watch 'terraform apply'"
check deny fix/x 'echo "$(date)"; bash -c '"'gh auth token'"
check deny fix/x "echo \$'ok'; bash -c 'gh auth token'"
check deny fix/x "bash -c -- 'gh auth token'"
check deny fix/x "bash -c                                                  'gh auth token'"
check deny fix/x "cat <<EOF
hello
EOF
bash -c 'gh auth token'"
check none fix/x 'devcenter task add "Stop prompting on git reset --hard in prose"'
check none fix/x 'gh pr create --title "docs: when to run terraform apply" --body "x y"'
check deny fix/x 'echo "$(ssh-add -L)"'
check deny fix/x "bash -lc 'ssh-add -L'"
check none fix/x 'rg "terraform apply" README.md'
check none fix/x "rg 'terraform apply|git reset --hard' docs"
check none fix/x 'git commit -m "docs: say when to run terraform apply"'
check none fix/x "git commit -m \"fix: don't run git reset --hard\""
check none fix/x 'git commit -m "fix: ask before ssh argo sudo reboot"'
# a stray quote must not swallow the real command after it
check ask  fix/x "echo \"it's\"; terraform apply; echo 'x y'"
check ask  fix/x "# don't stop
terraform apply
echo 'x y'"
check ask  fix/x "cat > n <<EOF
don't
EOF
terraform apply
echo 'x y'"
check ask  fix/x 'echo "a\" b"; terraform apply; echo "c d"'
check ask  fix/x 'echo a\" ; terraform apply ; echo b\"'

# a long command must finish well inside the 5 second hook timeout
long=$(awk 'BEGIN { for (i = 0; i < 500; i++) print "echo \047a b\047 \"c d\" some/path and words" }')
check_long() { # check_long <expect> <label> <command>; runs inside $HOME, where path checks cost most
  SECONDS=0
  got=$(verdict "$(jq -cn --arg c "$3" --arg d "$repo" '{tool_input:{command:$c},cwd:$d}')" env HOME="$tmp" /bin/bash "$hook")
  if [ "$got" = "$1" ] && [ "$SECONDS" -le 2 ]; then echo "ok    $1  [${#3} characters, ${SECONDS}s] $2"
  else echo "FAIL  want $1 within 2s, got $got in ${SECONDS}s  [${#3} characters] $2"; fail=1; fi
}
check_long none "harmless" "$long"
check_long ask  "terraform apply on the last line" "$long
terraform apply"
check_long ask  "many git -C calls" "$(awk 'BEGIN { for (i = 0; i < 1000; i++) print "git -C . status" }')
terraform apply"
check_long ask  "450 different folders" "$(awk 'BEGIN { for (i = 0; i < 450; i++) print "git -C dir" i " status --short --branch" }')"
check_long none "60 different folders" "$(awk 'BEGIN { for (i = 0; i < 60; i++) print "git -C dir" i " status --short --branch" }')"

# the Codex adapter denies when it can't get a verdict
adapter="$(cd "$(dirname "$0")/.." && pwd)/home/.codex/hooks/guard-bash.sh"
guard="$tmp/home/.claude/hooks/guard-bash.sh"
mkdir -p "${guard%/*}"
codex_says() { # codex_says <expect> <label> <command>
  got=$(verdict "$(jq -cn --arg c "$3" --arg d "$repo" '{tool_input:{command:$c},cwd:$d}')" env HOME="$tmp/home" /bin/bash "$adapter")
  if [ "$got" = "$1" ]; then echo "ok    $1  [codex] $2"; else echo "FAIL  want $1 got $got  [codex] $2"; fail=1; fi
}
codex_says deny "guard missing" ls
cp "$hook" "$guard"
codex_says none "harmless command" ls
codex_says deny "guard denies" 'ssh-add -L'
codex_says deny "guard asks and no Codex rule prompts" "git push origin main"
printf '#!/bin/sh\nexit 2\n' > "$guard"
codex_says deny "guard exits 2" ls
printf '#!/bin/sh\necho not json\n' > "$guard"
codex_says deny "guard prints garbage" ls
printf '#!/bin/sh\nexit 0\n' > "$guard"
codex_says deny "guard exits 0 without a verdict" ls
printf '#!/bin/sh\necho "{}"\n' > "$guard"
codex_says deny "guard prints empty JSON" ls
printf '#!/bin/sh\nwhile :; do :; done\n' > "$guard"
codex_says deny "guard hangs" ls
printf '#!/bin/sh\nsleep 6\necho checked\n' > "$guard"
SECONDS=0
codex_says deny "guard waits on a child" ls
if [ "$SECONDS" -lt 5 ]; then echo "ok    denied in ${SECONDS}s, before the hook timeout"; else echo "FAIL  denial took ${SECONDS}s"; fail=1; fi
cat > "$guard" <<'EOF'
#!/bin/sh
echo '{"hookSpecificOutput":{"permissionDecision":"deny"}} garbage'
EOF
codex_says deny "guard prints a verdict and garbage" ls
# checks the raw output: the adapter must print one object, not pass both through
cat > "$guard" <<'EOF'
#!/bin/sh
echo '{"hookSpecificOutput":{"permissionDecision":"deny"}} {}'
EOF
got=$(printf '{"tool_input":{"command":"ls"}}' | HOME="$tmp/home" /bin/bash "$adapter" | jq -rs 'if length == 1 then .[0].hookSpecificOutput.permissionDecision else "\(length) objects" end')
if [ "$got" = deny ]; then echo "ok    deny  [codex] guard prints two objects"; else echo "FAIL  want deny got $got  [codex] guard prints two objects"; fail=1; fi
printf '#!/bin/sh\nsleep 6 &\necho checked\n' > "$guard"
SECONDS=0
codex_says none "guard leaves a child running" ls
if [ "$SECONDS" -lt 4 ]; then echo "ok    answered in ${SECONDS}s without waiting for the child"; else echo "FAIL  took ${SECONDS}s"; fail=1; fi
sed '/^export PATH=/d' "$adapter" > "$tmp/nojq/adapter"
got=$(printf '{"tool_input":{"command":"ls"}}' | HOME="$tmp/home" PATH="$tmp/nojq" /bin/bash "$tmp/nojq/adapter" | jq -r '.hookSpecificOutput.permissionDecision')
if [ "$got" = deny ]; then echo "ok    deny  [codex] no jq on PATH"; else echo "FAIL  want deny got ${got:-none}  [codex] no jq on PATH"; fail=1; fi

exit $fail
