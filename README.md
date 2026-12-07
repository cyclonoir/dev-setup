# dev-setup

Scripts that configure an Ubuntu 26.04 machine as my desktop and dev environment: the work laptop
or a personal machine. They follow the "My Ubuntu 26.04 Desktop & Dev Setup" guide.

They work for an AD (SSSD) account or a local one; the user is whoever runs them. On the work laptop
they sit on top of IT's compliance baseline (LUKS, AD join, Sophos, Nessus Agent, FortiClient), which
`--work` and `verify.sh --work` check but never change.

## Usage

```bash
git clone <this repo> ~/dev-setup && cd ~/dev-setup
./install.sh --dry-run         # see every command first
./install.sh                   # run all default steps (personal machine)
./install.sh --work            # work laptop: also install Edge, wine-wpf and the Outlook web app, and check IT's baseline
./install.sh --only greetd --switch-dm   # make Noctalia Greeter the login screen (on next reboot)
./verify.sh                    # check the result (add --work on the work laptop)
```

Run as your own user (not root); steps call `sudo` where needed. Re-running is safe: each step
checks before acting, so a second run changes nothing. Before a file is first changed in a run, the
original is copied to `/var/backups/dev-setup/<run>/` (system files) or
`~/.local/state/dev-setup/backups/<run>/` (your files), mirroring its path; the run ends by listing them.
Logs go to `~/.local/state/dev-setup/install.log`.
The first run also asks once for your dotfiles' age passphrase (the `dotfiles` step).

Options: `--only a,b`, `--skip a,b`, `--with fingerprint,umbriel`, `--work`, `--dry-run`, `--switch-dm`.

## Steps

| Step | What it does |
| --- | --- |
| `preflight` | Ubuntu 26.04, installs curl; with `--work`, warns about missing IT baseline items (LUKS, AD join, Sophos, Nessus Agent, FortiClient, GNOME fallback), never changing them |
| `base` | Build tools, git, git-lfs, delta (git's pager), lazygit, python3-venv (for Mason's Python tools in Neovim), ripgrep, fd (`fd` link), tmux, btop; apt pin keeping Microsoft's .NET packages out |
| `fonts` | JetBrainsMono Nerd Font + Symbols Nerd Font (nerd-fonts releases) in `~/.local/share/fonts`; fontconfig rule making it the default monospace (foot picks it up); Inter (`fonts-inter`) for Noctalia's shell text |
| `hyprland` | Hyprland 0.53, portal (screen sharing), wl-clipboard, brightnessctl, foot; hyprland-guiutils (Hyprland's own dialogs), which Ubuntu only packages from 26.10, so on 26.04 it is rebuilt from the 26.10 source package (build dependencies are removed again) |
| `browsers` | Vivaldi from its vendor's repo; on a work machine (`--work`) also Microsoft Edge, the keymap's work browser |
| `noctalia` | Noctalia APT repo + `noctalia` |
| `hypr-config` | `~/.config/hypr/dev-setup.conf`: the whole keymap (ported from Omarchy, shell actions via Noctalia; SUPER+K searches it; SUPER+RETURN opens the terminal in the focused terminal's directory), autostart, `DOTNET_ROOT`; helper scripts in `~/.local/bin`; the laptop screen turns off while the lid is closed and another monitor is on; window rules floating Wine apps' popup dialogs (`wine-wpf`), which tiling cuts off, and Bitwarden's unlock popup in Vivaldi, which tiling breaks; `hyprland.conf` created without Hyprland's default binds, plus one `source =` line; power button opens Noctalia's session menu (logind drop-in, active after reboot) |
| `webapps` | `dev-webapp` in `~/.local/bin`, which makes a website a launcher app as Omarchy's web apps do (`dev-webapp add NAME URL ICON_URL`, `dev-webapp remove NAME`, `dev-webapp list`; icons from dashboardicons.com): Vivaldi opens it in a window of its own, shown with its icon in Noctalia's launcher and window switcher, sharing the browser's sign-ins. On a work machine (`--work`) it adds Outlook, only while it's missing. The keymap's SUPER+SHIFT+E (Email, Omarchy's key) opens Outlook the same way on any machine |
| `mise` | mise, bash activation, `neovim node go dotnet@10 gh` (GitHub CLI), Claude Code (`claude@latest`: Anthropic's release binaries; update with `mise upgrade claude`), chezmoi, tree-sitter CLI (nvim-treesitter needs a newer one than Ubuntu's), CSharpier (`dotnet:csharpier`, a .NET tool), uv, atuin and vivid (Ubuntu's are too old for fish 4 and the `ansi` theme), docker-compose (Docker's release binary, which `podman compose` runs in place of podman-compose), `global.json` support |
| `shell` | fish, starship, and the tools the fish config uses: zoxide, eza, bat (`bat` link), fzf, 7zip; fish as your login shell (`chsh` for a local account; `sss_override` for an AD account, which isn't in `/etc/passwd`); `~/.config/fish/conf.d/dev-setup.fish` starts mise and starship (managed: your own settings go in `config.fish`) |
| `dotfiles` | Your chezmoi dotfiles (`cyclonoir/dotfiles_chezmoi`, a work machine's with `--work`): cloned over HTTPS and applied on the first run, which asks once for the age passphrase that decrypts the repo's encrypted files (SSH keys, work server list); then `origin` switches to SSH through `personal.github.com`, for this repo's clone too, and GitHub's host keys (from its API) go into `~/.ssh/known_hosts`. After that chezmoi manages them (`chezmoi update`); later runs don't apply them again |
| `theme` | Noctalia palette (Everforest, from its community catalog) and the apps it themes, in `~/.config/noctalia/00-dev-setup.toml`: built-in templates for foot, Hyprland borders, GTK 3/4 and btop; community templates for tmux and Claude Code. Wallpapers: the Everforest collection from `Apeiros-46B/everforest-walls` (downloaded into `~/Pictures/wallpapers/everforest` while that has no images), a random one every 30 minutes. Creates `foot.ini`, `btop.conf` and a tmux config if missing, since Noctalia only adds its theme lines to configs that exist. Turns on Noctalia's polkit agent, so admin password prompts (installing software, network changes) match the shell; it removes `hyprpolkitagent`, whose plain Qt dialog would otherwise take those prompts. Turns on Noctalia's auto-locate, which finds your location from your IP address for weather and sunrise/sunset times (on a VPN, it finds the VPN's exit instead), and shows the weather in Fahrenheit. Shell text is in Inter, at 1.35 times Noctalia's default size. When the laptop is idle, the screen locks after 10 minutes and turns off after 11. After 15 minutes the laptop suspends if it is on battery, and stays awake on AC. Neovim switches to a real colorscheme per palette (Everforest, Gruvbox, Gruvbox Material, Catppuccin, Rosé Pine, each in the matching variant): a Noctalia hook runs `~/.local/bin/dev-theme-sync`, and `~/.config/nvim/lua/plugins/noctalia-theme.lua` applies the match (installed once your lazy.nvim config exists) |
| `podman` | Podman + podman-compose; subuid/subgid range for the user via `usermod` if missing (AD/SSSD users never get one from `useradd`; local users already have one); an AppArmor rule letting Podman stop pasta, without which removing a container's network fails (LP: #2154379); `podman.socket`, through which docker-compose drives Podman; `~/.config/containers/containers.conf.d/dev-setup.conf`, which stops `podman compose` announcing its provider on every run |
| `wine-wpf` | Work machine (`--work`) only: `wine-wpf` in `~/.local/bin`, which runs a Windows WPF (.NET) app's `.exe` under Wine in rootless Podman, as you and on the host's network, with options for the Windows identity's domain and a My Documents folder kept on the host (`wine-wpf --help`). `wine-dotnet`, also in `~/.local/bin`, runs the Windows `dotnet` CLI there headless, in the current folder. It is for tests built natively for a `-windows` target framework: `wine-dotnet test path/to/Tests.dll`. Both launchers use one image. It has corefonts, Xvfb, the Windows .NET 10 SDK and ICU. Wine in it reports Windows 11, and WPF renders in software. A launcher builds the image from `~/.local/share/wine-wpf/Containerfile` on first use: several minutes, about 5 GB |
| `virt` | QEMU/KVM, libvirt, virt-manager, OVMF, swtpm; user added to `libvirt` + `kvm` |
| `greetd` | greetd + Noctalia Greeter (its package configures greetd), pre-filled user/session, keyring PAM lines, passwordless theme sync; switches from GDM only with `--switch-dm` |
| `fingerprint` | Optional (`--with fingerprint`), machines with a reader: fprintd (checked for a reader before the PAM module goes in); fingerprint for `sudo` and admin (polkit) prompts, falling back to the password after 10 s; keeps it out of the shared login stack (removing it if someone enabled it there), where it would fight Noctalia's lock screen for the sensor. The lock screen uses the reader directly; the login screen stays password-only. Enroll with `fprintd-enroll` |
| `umbriel` | Optional (`--with umbriel`): Umbriel as an extra session to trial |

Constants (terminal, mise tools, package lists, palette and theme templates) live at the top of `lib/common.sh`; to leave out a
mise tool (Claude Code, say, where policy rules it out), remove it from `MISE_TOOLS`. The username
is always the account running the scripts (AD or local); per-user changes go to that account's home.

## Rollback: login screen

If Noctalia Greeter won't log you in: press Ctrl+Alt+F3, log in on the console, then

```bash
sudo systemctl enable --force gdm && echo /usr/sbin/gdm3 | sudo tee /etc/X11/default-display-manager && sudo reboot
```

(The step's own rollback notice prints the exact unit and path that were active before the switch;
`grep NOTICE ~/.local/state/dev-setup/install.log` finds it again later.)

Logs: `journalctl -b -u greetd`.

## Not automated

Windows VM creation, screen-sharing tests, the greeter's "Sync Now" button and choosing the Noctalia
theme in Claude Code's `/theme`.
`verify.sh` lists these at the end.

## Notes

- Hyprland config uses `hyprland.conf` syntax for Ubuntu's Hyprland 0.53. Upstream moved to Lua in
  0.55; translate snippets from newer docs, and skip features newer than 0.53.
- mise-installed tools (including .NET and Claude Code) don't get Ubuntu's automatic security updates: run
  `mise upgrade`, and `mise prune` to remove old versions. Re-running the scripts doesn't upgrade them; it
  only adds tools missing from your global mise config.
- On an AD account, fish as your login shell is an `sss_override` kept in SSSD's cache on this machine.
  Deleting that cache (a common SSSD fix) puts you back on bash until `./install.sh --only shell` runs
  again. An `override_shell` in `/etc/sssd/sssd.conf` would win over it; IT's setup doesn't set one.
- Some steps edit package conffiles (`/etc/pam.d/sudo` with `--with fingerprint`, greetd's PAM file).
  If a later update of that package changes the same file, unattended-upgrades holds it back for a
  manual `apt upgrade`, which asks whether to keep your version.
- With `--with fingerprint` on an AD account, a fingerprint never reaches SSSD, so it doesn't renew the
  offline sign-in allowance IT sets (`offline_credentials_expiration`). Type your password for `sudo` or
  at the lock screen now and then while on the office network or VPN; once the allowance runs out, the
  login screen refuses you until the laptop is on the office network.
- With Noctalia Greeter as the login screen (`--switch-dm`), a GNOME session can't lock its screen:
  GNOME Shell only locks when GDM is running. GNOME stays installed as IT's fallback session, and the
  greeter lists it as "Ubuntu".
- Theme: Noctalia writes each app's theme file and the line that loads it, on its first start and on
  every palette change; the `theme` step only picks the palette and templates. A choice made in Noctalia's
  Settings window is saved to `~/.local/state/noctalia/settings.toml` and wins over the managed config
  (delete that file to go back). Hand-written settings go in `~/.config/noctalia/config.toml`, which
  loads after `00-dev-setup.toml` and wins over it.
- The built-in templates come with the `noctalia` package. The community ones (tmux, Claude Code)
  are downloaded from [noctalia-dev/community-templates](https://github.com/noctalia-dev/community-templates)
  and kept up to date by Noctalia, and their hook scripts run as you.
- Neovim works like Omarchy's themes: each Noctalia palette maps to a colorscheme plugin, set to the
  matching variant (Gruvbox Material Hard gets `gruvbox-material` with a hard background, and so on). The
  mapping is the table at the top of `files/nvim/noctalia-theme.lua`; to add a theme, add an entry there
  (palette names, plugin, colorscheme, and its `vim.g` or `setup()` options) and run
  `./install.sh --only theme`. A palette with no entry leaves your own colorscheme alone. Running Neovims
  switch when the palette or light/dark mode changes. The spec needs a lazy.nvim config that imports
  `lua/plugins` (LazyVim's starter does), so the step skips it until `~/.config/nvim/lua/plugins` exists.
  If you copy your config from Omarchy, delete its `lua/plugins/theme.lua` and
  `omarchy-theme-hotreload.lua`; the step and `verify.sh` point them out. If your config runs
  `:colorscheme` after lazy.nvim's setup, remove that line, or it overrides the palette's choice at startup.
- GTK 4 apps (Nautilus) follow the palette. GTK 3 apps (virt-manager) only do with the adw-gtk3 theme,
  which Ubuntu doesn't package; without it they keep Ubuntu's Yaru theme.
