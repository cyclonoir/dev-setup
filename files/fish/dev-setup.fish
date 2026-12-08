# Managed by ~/dev-setup. Your own settings go in config.fish, which fish loads after this file.

# fish as a login shell (SSH, a console) never reads ~/.profile.
fish_add_path --global --path ~/.local/bin

# Shims outside interactive shells, as mise's docs recommend.
if status is-interactive
    @MISE@ activate fish | source
    starship init fish | source
else
    @MISE@ activate fish --shims | source
end
