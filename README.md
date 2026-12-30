# macOS dotfiles

Personal macOS configuration, themes and scripts. Each app directory is a GNU
Stow package; `scripts/` holds shared scripts the configs refer to at
`~/dotfiles/scripts`. The wallpapers are their own (private) repo,
[KaydenVRH/wallpapers](https://github.com/KaydenVRH/wallpapers), checked out at
`~/programs/wallpapers`.

The rule for what lives here: personal settings and this machine's glue. A
project's own code, and anything it generates, lives in that project's repo —
kshell, ked, lwp, yt-tui and recall are each their own.

## Install

On a fresh Mac:

```sh
curl -fsSL https://raw.githubusercontent.com/KaydenVRH/MacOS-rice/main/install.sh | bash
```

`install.sh` installs the Command Line Tools and Homebrew if they're missing,
clones this repo to `~/dotfiles` and the wallpapers to `~/programs/wallpapers`
(when it has access), installs everything in the
[`Brewfile`](Brewfile) (AeroSpace, kshell, lwp, borders, kitty, Ghostty, the
fonts, the shell and terminal tools, yt-tui and the media tools), links the
configs into place with Stow — files already there are moved to
`~/.dotfiles-backup/<date>/` first — runs `kshell setup`, and puts on the
Chameleon theme (`THEME=<name>` picks another). It is safe to run again.

The rest of what this Mac has installed is in
[`Brewfile.extra`](Brewfile.extra); install.sh leaves it alone.

kshell, lwp and yt-tui come from [KaydenVRH/homebrew-tap](https://github.com/KaydenVRH/homebrew-tap)
and can be installed on their own: `brew install kaydenvrh/tap/kshell`.
[How it fits together](https://github.com/KaydenVRH/kshell/blob/main/docs/ecosystem.md)
explains what each piece does and how they talk to each other.

## Arch Linux (in progress)

The same one-liner works on Arch: `install.sh` sees Linux, clones the repo and
hands over to [`install-arch.sh`](install-arch.sh), which installs
[`arch-packages.txt`](arch-packages.txt) (paru for the AUR), the NVIDIA and
ASUS laptop tools when it finds that hardware, builds yt-tui, and stows
`claude fastfetch fontconfig hypr kitty kshell nvim quickshell tmux`. kshell
doesn't run there; its config comes along because its theme list and active
`[theme]` are what `scripts/linux-theme.sh`, Hyprland and the Quickshell bar
read.

Settings that differ live in per-OS files next to the shared one — kitty
includes `${KITTY_OS}.conf` (`macos.conf` or `linux.conf`) last.

## Packages

| Directory | Managed configuration |
| --- | --- |
| `aerospace/` | `~/.aerospace.toml` |
| `glasstty/` | `~/.config/glasstty` |
| `claude/` | Claude Code: `CLAUDE.md` and the skills in `~/.claude/skills` |
| `fastfetch/` | `~/.config/fastfetch/` |
| `fontconfig/` | `~/.config/fontconfig/` (Linux) |
| `ghostty/` | Ghostty's Application Support config |
| `git/` | `~/.gitconfig`, `~/.config/git/ignore` |
| `herdr/` | `~/.config/herdr/config.toml` |
| `hypr/` | `~/.config/hypr/` (Linux) |
| `karabiner/` | `~/.config/karabiner/` (the whole folder: Karabiner replaces `karabiner.json` when it saves) |
| `ked/` | `~/.config/ked/config.toml` |
| `kitty/` | `~/.config/kitty/` |
| `kshell/` | `~/.config/kshell/config.toml` |
| `nvim/` | `~/.config/nvim/` |
| `opencode/` | opencode's config and the kshell-notify plugin |
| `programs/` | `~/programs/AGENTS.md`, the notes every project there shares |
| `quickshell/` | `~/.config/quickshell/` (Linux) |
| `tmux/` | `~/.config/tmux/` |
| `zsh/` | `~/.zshrc`, `~/.zprofile`, `~/.zshenv` |

With GNU Stow installed, packages can be linked from this directory with:

```sh
cd ~/dotfiles
stow -t "$HOME" aerospace claude fastfetch ghostty git glasstty herdr karabiner ked kitty kshell nvim opencode programs tmux zsh
```

Not here on purpose: `~/.claude/settings.json` (kshell rewrites its theme, and
it holds machine-specific notes), the borders config (kshell writes it from the
theme), and the LaunchAgents (each project installs its own).

Retired packages — zed, emacs, sketchybar and the old `misc/lost-and-found`
backups — are kept at the tag `archive/pre-cleanup`.

## kshell

The personal kshell config is versioned at
`kshell/.config/kshell/config.toml` and linked at `~/.config/kshell`. kshell
itself is [its own project](https://github.com/KaydenVRH/kshell), installed
from the tap; this repo only owns its configuration. `kshell doctor` checks
everything it depends on.

kshell writes files by replacing them, which would turn a stowed symlink into
a plain file. That is why its config names the files it rewrites by their
place in this repo (`~/dotfiles/kitty/.config/kitty/kitty.conf`, …) rather
than by their linked path.

What a theme changes stays out of git:

- kitty and neovim take the theme from files kshell writes whole,
  `kitty/.config/kitty/kshell-theme.conf` and `nvim/.config/nvim/kshell-theme.lua`
  (`[theme_launcher] kitty_theme` and `nvim_theme`); `kitty.conf` includes
  one and `init.lua` reads the other, and follows it in open editors. Both are
  gitignored, so `kitty.conf` and `init.lua` change only when you edit them.
- `config.toml`'s `[theme]` section is rewritten too, and many tools read it
  there (yt-tui, ked, recall, the Linux side), so it stays — but a git clean
  filter, `tools/kshell-theme-filter.py`, hands git the section as last
  committed, and those rewrites never show up as changes. install.sh sets it
  up; by hand it's
  `git config filter.kshell-theme.clean 'tools/kshell-theme-filter.py %f'`.
  To commit a `[theme]` change on purpose:
  `KSHELL_THEME_COMMIT=1 git add kshell/.config/kshell/config.toml`.
- The themes' own kitty, neovim and Claude Code files are kshell's (its
  `themes/`, where its generators write them). They're not tracked here: on
  this Mac they're links into the kshell checkout (its
  `scripts/link-themes.sh`), on a fresh one `kshell setup` copies them in, and
  on Arch install-arch.sh links them from a kshell clone. The kitty and neovim
  themes still tracked here are the older ones of your own that kshell doesn't
  ship.

## tmux

`tmux/.config/tmux/tmux.conf` mirrors the kitty multiplexing bindings in
`kitty/.config/kitty/kitty.conf` — same `Ctrl+B` prefix, same keys for splits,
pane movement, tabs, layouts, zoom, scrollback, reload and the fzf script
picker. Two kitty-specific bindings have the closest tmux equivalent: `w`
(kitty's `launch --location=neighbor`) opens a pane beside this one, and `s`
runs the same script picker inside a tmux popup.

Colours are not stored in `tmux.conf`. `scripts/tmux-theme.sh` writes
`theme.conf` from the active kshell theme's palette and reloads a running
server; `kshell theme <name>` calls it. `theme.conf` is generated, so it is
gitignored; delete it and tmux falls back to its own colours.
