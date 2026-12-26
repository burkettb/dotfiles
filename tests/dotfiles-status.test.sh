#!/usr/bin/env bash
# Healthy links and fresh fetches leave only Git state to report.
set -eu
status="$(cd "$(dirname "$0")/.." && pwd)/home/.local/bin/dotfiles-status"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/status-test.XXXX")
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
repo="$HOME/.dotfiles"
state="$HOME/.local/state/dotfiles"
mkdir -p "$repo" "$state" "$HOME/Library/LaunchAgents"
touch "$HOME/Library/LaunchAgents/com.burkettb.dotsync.plist" "$state/last-attempt" "$state/last-success"
printf '#!/bin/sh\nexit 0\n' > "$repo/install.sh"
chmod +x "$repo/install.sh"

cd "$repo"
git init -q -b main
git add install.sh
git -c user.name=t -c user.email=t@example.com commit -qm first
git -c user.name=t -c user.email=t@example.com commit -qm second --allow-empty
git update-ref refs/remotes/origin/main HEAD
tip=$(git rev-parse --short origin/main)

fail=0
expect() {
    if [[ $3 == *"$2"* ]]; then
        echo "ok    $1"
    else
        echo "FAIL  $1: want '$2', got '$3'"
        fail=1
    fi
}

git checkout -q --detach
expect "detached at main" "detached HEAD" "$("$status")"
expect "quick status sees detached HEAD" "detached HEAD" "$("$status" --quick)"
expect "tmux shows detached HEAD" "dotfiles detached " "$("$status" --tmux)"

git checkout -q --detach HEAD~1
out=$("$status")
expect "detached behind main" "detached HEAD" "$out"
expect "still offers a pinned review" "1 commit behind main: review with git -C ~/.dotfiles log -p HEAD..$tip" "$out"
if [[ $out == *--apply* ]]; then
    echo "FAIL  suggests applying while detached: $out"
    fail=1
fi
expect "tmux keeps the count" "detached ↓1" "$("$status" --tmux)"

git checkout -qb experiment
expect "named branch keeps its warning" "on branch experiment" "$("$status")"
expect "named branch keeps its tmux label" "experiment ↓1" "$("$status" --tmux)"
exit "$fail"
