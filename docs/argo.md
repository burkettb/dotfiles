# Argo setup and recovery

Argo is the headless Mac mini. FileVault waits for an unlock after power loss.
T3 Code starts when the desktop session logs in.

## Get back online

From Iris on the LAN, unlock the disk with Argo’s login password. The SSH
connection drops while macOS starts services. Reconnect to check the machine.

```sh
ssh -o PubkeyAuthentication=no argo
ssh argo .local/bin/argo-health
```

[SSH unlock](https://support.apple.com/guide/deployment/intro-to-filevault-dep82064ec40/web)
requires Apple silicon, macOS 26+, Remote Login and Ethernet or known WPA2 Wi-Fi.
If the desktop session is missing, use `open vnc://argo` from Iris and sign in.
If SSH unlock fails, someone needs to unlock the disk at Argo.

For a planned restart, run `sudo fdesetup authrestart` on Argo and check
`argo-health` afterward. Install macOS updates manually when you can unlock it.

## Fresh setup

Install Homebrew on Argo, then clone over HTTPS until Secretive is ready.

```sh
git clone https://github.com/burkettb/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh --host argo
brew bundle --global
```

1. Install T3 Code and open a new terminal. Run `argo-setup` to check power,
   Remote Login, updates, FileVault and services. Review changes before
   `argo-setup --apply`, which uses sudo for system settings.
2. Screen share in to configure [Secretive and Git signing](../README.md#set-up-a-mac).
   Run `git -C ~/.dotfiles remote set-url origin git@github.com:burkettb/dotfiles.git`.
3. Sign in to T3 and run `agent-bootstrap`. Keep private hostnames and LAN
   addresses in `~/.config/agent/machine.local.md`.
4. Rerun `argo-setup` and `argo-health`. A fresh install starts sandboxed,
   so expect a Codex profile mismatch until you review the setting below.

Argo’s `agent-box` check expects `sandbox_mode = "danger-full-access"` in
`~/.codex/config.toml` in place of `default_permissions = "safe-workspace"`.
That grants full machine access. Keep the sandbox unless you intend to grant it.

Claude is a separate decision. The [optional Claude settings](../seeds/claude-agent-box.json)
disable its sandbox. The installer never applies them. To turn them on:

```sh
sudo cp ~/.dotfiles/seeds/claude-agent-box.json "/Library/Application Support/ClaudeCode/managed-settings.json"
```

With the sandbox off, an agent can edit its own deny rules and guard hook, so
treat both as advice.

The installer records `argo` in `~/.config/dotfiles/host` and adds only the
files under `hosts/argo/`. The machine notes tell agents you're on Iris.
