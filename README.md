# Brandon’s dotfiles

`home/` mirrors the Mac home directory. The installer links files from
`~/.dotfiles`. Make changes in a separate clone at `~/dev/dotfiles` and
open a PR. Editing a live link changes the running configuration.

## Daily use

```sh
dotsync
sha=$(git -C ~/.dotfiles rev-parse origin/main)
git -C ~/.dotfiles log -p HEAD..$sha
```

After reviewing the changes, run `dotsync --apply "$sha"` in the same shell.
The background job checks every 15 minutes. Only `--apply` installs changes.
It stops for tracked edits, local commits or a branch other than main.
Run `git -C ~/.dotfiles diff` to inspect edits an app made through a link.

- `dotfiles-status` checks links, local edits and background fetches.
  New shells and tmux reuse successful link checks for up to five minutes.
- `~/.dotfiles/install.sh --check` lists broken links. Rerun without
  `--check` to repair them. Differing files move to `~/.dotfiles-backup/`.
- In tmux, press Ctrl-A then `f` for projects, `r` for SSH or `u` for updates.

## Set up a Mac

For the headless Mac mini, use [Argo setup and recovery](docs/argo.md).
Otherwise install [Homebrew](https://brew.sh) and `brew install --cask secretive`.
Create a key in Secretive, add its public key to GitHub for authentication
and signing, and configure SSH to use it in `~/.ssh/config`.

```sshconfig
Host *
    IdentityAgent ~/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh
    IdentityFile ~/.ssh/<key>.pub
    IdentitiesOnly yes
```

```sh
git clone git@github.com:burkettb/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
brew bundle --global
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

Open a new terminal. Set your signing key in [the local Git config](seeds/examples/gitconfig.local.example)
at `~/.gitconfig.local` and add the public key to `home/.config/git/allowed_signers`
in the development clone. In tmux press Ctrl-A then Shift-I to install plugins.

```sh
mise install
dotsync --install-agent
agent-bootstrap     # installs agent plugins and runs agent-doctor
```

Pick extra apps from [Brewfile.optional](Brewfile.optional). Work Git settings
go in `~/.gitconfig-icfcorp`, shell overrides in [~/.shell_local](seeds/examples/shell_local.example).
When migrating from chezmoi, verify the links and work email before uninstalling it.
Don't run `chezmoi apply` after linking.

## Agents

Claude and Codex share [instructions](home/.claude/CLAUDE.md). Add skills to
`home/.claude/skills/<name>/` and track them in Git. The installer links them
into both `~/.claude/skills` and `~/.agents/skills`. It copies
[Codex defaults](seeds/codex-config.toml) only if the local config is missing.
Run `agent-doctor` to check the setup or `agent-bootstrap` to repair plugins.
