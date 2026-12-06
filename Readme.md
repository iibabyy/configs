The more rust tools, the better...

[Zellij 🦀](https://github.com/zellij-org/zellij) • [Alacritty 🦀](https://github.com/alacritty/alacritty) • [Nushell 🦀](https://github.com/nushell/nushell) • [Nvim](https://github.com/neovim/neovim)

## Install

The repo must be checked out directly in your config root:

- macOS: `~/Library/Application Support`
- Linux: `~/.config` (or `$XDG_CONFIG_HOME`)

The directory is usually not empty, so `git clone` won't work. Initialize in place instead:

```sh
cd ~/Library/Application\ Support   # Linux: cd ~/.config
git init
git remote add origin https://github.com/iibabyy/configs.git
git fetch origin
git checkout -b main --track origin/main
```

Git refuses to check out if it would overwrite untracked files; move those files away first and retry.

Then run the install script (requires [Nushell](https://github.com/nushell/nushell)) and restore the Neovim plugins:

```sh
nu install.nu
nvim --headless "+Lazy! restore" +qa
```

`install.nu` is idempotent. On macOS it installs a LaunchAgent that sets `XDG_CONFIG_HOME` (so nvim and alacritty find their config) and links `~/.config/zellij`; on Linux it links `~/.config/ghostty`. It also lists any missing tools (use `--no-launchctl` to skip the immediate `launchctl setenv`).
