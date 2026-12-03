# macOS dotfiles

Personal macOS configuration, themes, scripts, and wallpaper assets. The app
directories are arranged as GNU Stow packages where practical; the files in
`scripts/`, `wallpapers/`, and `live-wallpapers/` are shared assets referenced
by the configs.

## Install

On a fresh Mac:

```sh
curl -fsSL https://raw.githubusercontent.com/KaydenVRH/MacOS-rice/main/install.sh | bash
```

`install.sh` installs the Command Line Tools and Homebrew if they're missing,
clones this repo to `~/dotfiles`, installs everything in the
[`Brewfile`](Brewfile) (AeroSpace, kshell, lwp, borders, kitty, Ghostty, the
fonts, neovim, tmux, yt-tui and the media tools), links the configs into place
with Stow — files already there are moved to `~/.dotfiles-backup/<date>/`
first — runs `kshell setup`, and puts on the Eclipse theme (`THEME=Neon` picks
another). It is safe to run again.

kshell, lwp and yt-tui come from [KaydenVRH/homebrew-tap](https://github.com/KaydenVRH/homebrew-tap)
and can be installed on their own: `brew install kaydenvrh/tap/kshell`.
[How it fits together](https://github.com/KaydenVRH/kshell/blob/main/docs/ecosystem.md)
explains what each piece does and how they talk to each other.

## Arch Linux (in progress)

The same one-liner works on Arch: `install.sh` sees Linux, clones the repo and
hands over to [`install-arch.sh`](install-arch.sh), which installs
[`arch-packages.txt`](arch-packages.txt) (paru for the AUR), the NVIDIA and
ASUS laptop tools when it finds that hardware, builds yt-tui, and stows the
packages both systems share: `claude fastfetch kitty kshell nvim tmux`. kshell
doesn't run there; its config comes along because its theme list and active
`[theme]` are what the Linux side reads too.

Settings that differ live in per-OS files next to the shared one — kitty
includes `${KITTY_OS}.conf` (`macos.conf` or `linux.conf`) last.

Still to come: the Hyprland config, the Linux theme switcher, and a Quickshell
shell in place of kshell.

## Packages

| Directory | Managed configuration |
| --- | --- |
| `aerospace/` | `~/.aerospace.toml` |
| `claude/` | Claude Code themes, one per kshell theme |
| `fastfetch/` | `~/.config/fastfetch/` |
| `ghostty/` | Ghostty's Application Support config |
| `herdr/` | `~/.config/herdr/config.toml` |
| `kitty/` | `~/.config/kitty/` |
| `kshell/` | `~/.config/kshell/config.toml` |
| `nvim/` | `~/.config/nvim/` |
| `sketchybar/` | `~/.config/sketchybar/` (the old bar, before kshell; not installed by default) |
| `tmux/` | `~/.config/tmux/` |

With GNU Stow installed, packages can be linked from this directory with:

```sh
cd ~/dotfiles
stow -t "$HOME" aerospace claude fastfetch ghostty herdr kitty kshell nvim tmux
```

This repo assumes shared assets remain at `~/dotfiles`, as referenced by some
theme and launcher configs. Review the package list before stowing on another
machine, since these settings are tailored to this macOS setup.

## kshell

The personal kshell config is versioned at
`kshell/.config/kshell/config.toml` and linked at `~/.config/kshell`. kshell
itself is [its own project](https://github.com/KaydenVRH/kshell), installed
from the tap; this repo only owns its configuration. `kshell doctor` checks
everything it depends on.

## tmux

`tmux/.config/tmux/tmux.conf` mirrors the kitty multiplexing bindings in
`kitty/.config/kitty/kitty.conf` — same `Ctrl+B` prefix, same keys for splits,
pane movement, tabs, layouts, zoom, scrollback, reload and the fzf script
picker. Two kitty-specific bindings have the closest tmux equivalent: `w`
(kitty's `launch --location=neighbor`) opens a pane beside this one, and `s`
runs the same script picker inside a tmux popup.

Colours are not stored in `tmux.conf`. `scripts/tmux-theme.sh` writes
`theme.conf` from the active kshell theme's palette and reloads a running
server, and both switchers call it — `kshell theme <name>` from the app and
`scripts/theme-switch.sh <name>` from a shell. `theme.conf` is generated, so it
is gitignored; delete it and tmux falls back to its own colours.

## Preserved items

`misc/lost-and-found/` contains old backups, cache data, a loose image, and
files that were removed from the active layout. They are kept for reference,
not used by the current configuration. The tmux plugin backups remain recorded
as submodules there; initialize them only if you need their archived contents.
