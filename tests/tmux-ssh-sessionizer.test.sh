#!/usr/bin/env bash
# Capture the picker input and cancel before starting a session.
set -eu
script="$(cd "$(dirname "$0")/.." && pwd)/home/.local/bin/tmux-ssh-sessionizer"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/tmux-ssh-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" PATH="$tmp:/usr/bin:/bin"
cd "$tmp"
mkdir .ssh

# Redirect the system config as well as the user config.
sed 's|/etc/ssh/ssh_config|$HOME/system_config|g' "$script" > sessionizer
grep -qF '$HOME/system_config' sessionizer
printf '#!/bin/bash\ncat > "$HOME/choices"\n' > fzf
for cmd in pgrep tmux ssh; do
    printf '#!/bin/bash\ntouch "$HOME/unexpected"\nexit 1\n' > "$cmd"
done
chmod +x fzf pgrep tmux ssh

touch web1
cat > .ssh/config <<'EOF'
Host prod-* staging
    HostName ignored
# Host commented
Host * alpha !excluded web? beta # ignore these
Host "prod-#*" preview
Host '!hidden' 'build' # skip
Host prod-"*" staging
Host !"hidden" visible
Host web-"blue" 'web-'green
EOF
printf '\thOsT\t staging  gamma\tdelta\r\n' >> .ssh/config
printf 'Host = alpha "!hidden" "last"' > system_config
bash sessionizer
printf '%s\n' staging alpha beta preview build visible web-blue web-green gamma delta last > expected
diff -u expected choices
echo "ok    only literal aliases reach the picker, in first-seen order"

printf 'Host * !excluded web? # ignored\n' > .ssh/config
: > system_config
: > choices
if bash sessionizer > output; then
    echo "FAIL  expected no hosts"
    exit 1
fi
grep -q 'No SSH hosts found' output
[[ ! -s choices && ! -e unexpected ]]
echo "ok    no session starts on cancel or when only patterns exist"
