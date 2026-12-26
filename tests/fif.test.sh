#!/usr/bin/env bash
# Run the command fzf would start, without opening tmux or searching real files.
set -eu
common="$(cd "$(dirname "$0")/.." && pwd)/home/.shell_common"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/fif-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

cat > "$tmp/fzf-tmux" <<'EOF'
#!/bin/bash
set -eu
[[ $1 == -- ]] # Stop fzf-tmux from consuming queries like --help.
shift
while (( $# )); do
    case $1 in
        -q) query=$2; shift ;;
        --bind) binding=$2; shift ;;
    esac
    shift
done
[[ $query == "$expected" && $binding == 'change:reload:'*' {q}' ]]
"$SHELL" -c "$FZF_DEFAULT_COMMAND"
# Stand in for fzf replacing {q} with the shell-quoted, edited query.
reload=${binding#change:reload:}
expected='edited query' "$SHELL" -c "${reload% *} 'edited query'" >/dev/null
EOF
cat > "$tmp/rga" <<'EOF'
#!/bin/bash
while (( $# )) && [[ $1 != -- ]]; do shift; done
[[ $# == 2 && $2 == "$expected" ]] || exit 1
echo match.txt
EOF
chmod +x "$tmp/fzf-tmux" "$tmp/rga"

queries=("don't" '  two  words  ' "it's 'quoted'" '--help' '' '$(echo expanded)' $'a\tb\nc' '~/src' '=sh')
for shell in /bin/bash /bin/zsh; do
    for runner in /bin/bash /bin/zsh; do
        for query in "${queries[@]}"; do
            env -i HOME="$tmp" PATH="$tmp:/usr/bin:/bin" SHELL="$runner" expected="$query" \
                "$shell" -f -c 'source "$1"; nvim() { [[ $1 == match.txt ]]; }; fif "$expected"' \
                test "$common" </dev/null || { echo "FAIL $shell -> $runner fif [$query]"; exit 1; }
        done
        echo "ok    $shell -> $runner fif preserves the initial query and reload binding"
    done
done
