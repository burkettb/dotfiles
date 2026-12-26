#!/usr/bin/env bash
# Exercise the project argument with a fake home and a fixed tmux listing.
set -eu
script="$(cd "$(dirname "$0")/.." && pwd)/home/.local/bin/tmux-sessionizer"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sessionizer-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export HOME="$(cd "$tmp" && pwd -P)" TMUX=stub
export PATH="$HOME/bin:/usr/bin:/bin"
project="$HOME/dev/team/my.app v2"
mkdir -p "$HOME/bin" "$project"
cat > "$HOME/bin/tmux" <<'EOF'
#!/bin/bash
case $1 in
    list-sessions) cat "$HOME/sessions" ;;
    has-session) cut -f1 "$HOME/sessions" | grep -Fxq -- "${2#-t=}" ;;
    new-session) printf '<%s>' "$@"; exit "${CREATE_STATUS:-0}" ;;
    switch-client) printf '<%s>' "$@"; exit "${SWITCH_STATUS:-0}" ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$HOME/bin/tmux"

check() { # description, expected name, optional "reuse", optional project link
    local want="" got
    if [[ ${3:-} != reuse ]]; then
        want="<new-session><-ds><$2><-c><$project>"
    fi
    want+="<switch-client><-t=$2>"
    got=$("$script" "${4:-$project}")
    if [[ $got != "$want" ]]; then
        echo "FAIL  $1: expected $want, got $got"
        exit 1
    fi
    echo "ok    $1"
}

session() { printf '%s\t%s\n' "$1" "$2" >> "$HOME/sessions"; }
: > "$HOME/sessions"
check "keep the short name and spaces" "my_app v2"
session "different project" "$project"$'\t'
check "a trailing tab makes a different directory" "my_app v2"
session "my_app v2" "$project-old"
check "try the parent" "team_my_app v2"
session "team_my_app v2" "$HOME/other"
check "try the full relative path" "dev_team_my_app v2"
session "dev_team_my_app v2" "$HOME/another"
check "all three names taken" "dev_team_my_app v2_2"
session "dev_team_my_app v2_2" "$HOME/more"
check "skip occupied suffixes" "dev_team_my_app v2_3"
: > "$HOME/sessions"
session "dev_team_my_app v2_3" "$project"
check "reuse the exact directory even after shorter names free up" "dev_team_my_app v2_3" reuse

# A generic session can start in the same directory as the project session.
: > "$HOME/sessions"
session 0 "$project"
session "my_app v2" "$project"
check "prefer the project name over an earlier generic session" "my_app v2" reuse
: > "$HOME/sessions"
session "my_app v2" "$project"
session 0 "$project"
check "prefer the project name in either order" "my_app v2" reuse
: > "$HOME/sessions"
session "my_app v2" "$HOME/other"
session 0 "$project"
session "team_my_app v2" "$project"
check "prefer the parent name when the short name is taken" "team_my_app v2" reuse

# Numbered names still identify the project when a generic session shares it.
occupied() {
    : > "$HOME/sessions"
    session "my_app v2" "$HOME/other"
    session "team_my_app v2" "$HOME/another"
    session "dev_team_my_app v2" "$HOME/more"
}
occupied
session 0 "$project"
session "dev_team_my_app v2_2" "$project"
check "prefer a numbered session over an earlier generic one" "dev_team_my_app v2_2" reuse
occupied
session "dev_team_my_app v2_2" "$project"
session 0 "$project"
check "prefer the numbered session in either order" "dev_team_my_app v2_2" reuse
occupied
session "dev_team_my_app v2_2" "$HOME/elsewhere"
session 0 "$project"
session "dev_team_my_app v2_12" "$project"
ln -s "$project" "$HOME/link"
check "reuse a higher suffix through a symlink despite gaps" "dev_team_my_app v2_12" reuse "$HOME/link"
session "dev_team_my_app v2_10" "$project"
check "compare suffixes with the same number of digits" "dev_team_my_app v2_10" reuse
session "dev_team_my_app v2_3" "$project"
check "prefer the lowest matching number" "dev_team_my_app v2_3" reuse
if got=$(SWITCH_STATUS=1 "$script" "$project") || [[ $got != "<switch-client><-t=dev_team_my_app v2_3>" ]]; then
    echo "FAIL  unexpected result after a failed switch: $got"
    exit 1
fi
echo "ok    stop if switching to the numbered session fails"
: > "$HOME/sessions"
session "custom name" "$project"
session "dev_team_my_app v2_1" "$project"
session "dev_team_my_app v2_02" "$project"
session "dev_team_my_app v2_backup_2" "$project"
check "keep custom names when no generated name matches" "custom name" reuse

# Another client could claim the name between listing and creation.
: > "$HOME/sessions"
if got=$(CREATE_STATUS=1 "$script" "$project") || [[ $got == *switch-client* ]]; then
    echo "FAIL  switched after creation failed: $got"
    exit 1
fi
echo "ok    stop if the name was claimed meanwhile"
