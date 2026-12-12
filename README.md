# dev-setup

Re-runnable scripts that set up an Ubuntu 26.04 machine as my desktop and dev environment.
They install Hyprland with the Noctalia shell and login screen, fish, mise dev tools, Podman, KVM and my [chezmoi dotfiles](https://github.com/cyclonoir/dotfiles_chezmoi).
They work for an AD (SSSD) account or a local one.

## Usage

```bash
git clone https://github.com/cyclonoir/dev-setup.git ~/dev-setup && cd ~/dev-setup
./install.sh --dry-run                   # print every command first
./install.sh                             # personal machine
./install.sh --work                      # work laptop: also Edge, wine-wpf, the Outlook web app, the work keybinds and a check of IT's baseline
./install.sh --only greetd --switch-dm   # make Noctalia Greeter the login screen from the next boot
./verify.sh                              # check the result, with --work on the work laptop
```

`./install.sh --help` lists the steps and options.
After the first run, use the `dev-setup` fish function from the dotfiles.
`dev-setup [options]` runs `install.sh`, and `dev-setup verify` runs `verify.sh`.
On a machine that `chezmoi init` recorded as a work machine, the function adds `--work` to both.
Run the scripts as your own user, not root.
Re-running is safe, because each step checks before it changes anything.
The first run asks once for the age passphrase of the dotfiles.
Each run backs up the files it changes and lists the backups at the end.
The log is `~/.local/state/dev-setup/install.log`.

Package lists, mise tools and theme settings are constants at the top of `lib/common.sh`.

Re-running doesn't upgrade mise tools such as .NET and Claude Code, and Ubuntu's security updates don't cover them.
Run `mise upgrade` to update them.

## Login screen rollback

If Noctalia Greeter won't log you in, press Ctrl+Alt+F3, log in on the console, and run:

```bash
sudo systemctl enable --force gdm && echo /usr/sbin/gdm3 | sudo tee /etc/X11/default-display-manager && sudo reboot
```

`grep NOTICE ~/.local/state/dev-setup/install.log` shows the exact rollback command for this machine.
