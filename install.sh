#!/usr/bin/env bash
# Install this setup from nothing (macOS; on Arch it runs install-arch.sh):
#
#   curl -fsSL https://raw.githubusercontent.com/KaydenVRH/MacOS-rice/main/install.sh | bash
#
# Homebrew, the packages in the Brewfile, the configs linked into place with
# Stow (anything already there is moved to ~/.dotfiles-backup first), then
# kshell's setup and the Chameleon theme. Safe to run again: each step skips
# what is already done.
set -euo pipefail

REPO="https://github.com/KaydenVRH/MacOS-rice.git"
# The configs refer to ~/dotfiles (scripts, wallpapers), so that is where it goes.
DOTFILES="$HOME/dotfiles"
PACKAGES=(aerospace claude fastfetch ghostty git glasstty herdr karabiner ked kitty kshell nvim opencode programs tmux zsh)
THEME="${THEME:-Chameleon}"

say() { printf '\n\033[1;35m==>\033[0m \033[1m%s\033[0m\n' "$1"; }
ok() { printf '  \033[36m✓\033[0m %s\n' "$1"; }

if [[ "$(uname)" == "Linux" ]]; then
  # Arch has its own installer in the repo: fetch the repo, then hand over.
  command -v pacman >/dev/null 2>&1 || { echo "On Linux this setup is for Arch." >&2; exit 1; }
  command -v git >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm git
  [[ -d "$DOTFILES/.git" ]] || git clone --depth 1 "$REPO" "$DOTFILES"
  exec bash "$DOTFILES/install-arch.sh"
fi
[[ "$(uname)" == "Darwin" ]] || { echo "This setup is for macOS or Arch Linux." >&2; exit 1; }

say "Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then
  ok "installed"
else
  xcode-select --install || true
  echo "  Finish the Command Line Tools installer, then run this again."
  exit 1
fi

say "Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  for prefix in /opt/homebrew /usr/local; do
    [[ -x "$prefix/bin/brew" ]] && eval "$("$prefix/bin/brew" shellenv)"
  done
fi
if command -v brew >/dev/null 2>&1; then
  # Homebrew belongs to the account that installed it; another account can't
  # install into it.
  if [[ ! -w "$(brew --prefix)/Cellar" ]]; then
    echo "  Homebrew at $(brew --prefix) belongs to another account ($(stat -f %Su "$(brew --prefix)/Cellar"))."
    echo "  Run this from that account, or give this one its own Homebrew."
    exit 1
  fi
  ok "$(brew --version | head -1)"
else
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  for prefix in /opt/homebrew /usr/local; do
    [[ -x "$prefix/bin/brew" ]] && eval "$("$prefix/bin/brew" shellenv)"
  done
fi

say "Dotfiles"
if [[ -d "$DOTFILES/.git" ]]; then
  git -C "$DOTFILES" pull --ff-only --quiet || true
  ok "$DOTFILES (updated)"
else
  [[ -e "$DOTFILES" ]] && { echo "  $DOTFILES exists and isn't this repo; move it aside first." >&2; exit 1; }
  git clone --depth 1 "$REPO" "$DOTFILES"
  ok "cloned into $DOTFILES"
fi

# config.toml's [theme] changes with every theme and wallpaper; this filter
# keeps those rewrites out of git's diffs (tools/kshell-theme-filter.py).
git -C "$DOTFILES" config filter.kshell-theme.clean 'tools/kshell-theme-filter.py %f'

say "Wallpapers"
# Their own private repo; the kshell config looks for them here. Without
# access (a fresh Mac before `gh auth login`) this is skipped: run it again
# later, or clone it by hand.
WALLPAPERS="$HOME/programs/wallpapers"
if [[ -d "$WALLPAPERS/.git" ]]; then
  git -C "$WALLPAPERS" pull --ff-only --quiet || true
  ok "$WALLPAPERS (updated)"
elif mkdir -p "$(dirname "$WALLPAPERS")" &&
  GIT_TERMINAL_PROMPT=0 git clone --quiet https://github.com/KaydenVRH/wallpapers.git "$WALLPAPERS" 2>/dev/null; then
  ok "cloned into $WALLPAPERS"
else
  echo "  Skipped: no access to KaydenVRH/wallpapers yet (gh auth login, then run this again)."
fi

say "Packages"
# Homebrew 7 asks third-party taps to be trusted; trust just what's used.
if brew help trust >/dev/null 2>&1; then
  for tap in nikitabobko/tap felixkratz/formulae kaydenvrh/tap; do brew tap "$tap" >/dev/null; done
  brew trust --cask nikitabobko/tap/aerospace >/dev/null 2>&1 || true
  brew trust --formula felixkratz/formulae/borders kaydenvrh/tap/kshell kaydenvrh/tap/lwp kaydenvrh/tap/yt-tui \
    >/dev/null 2>&1 || true
fi
brew bundle --file "$DOTFILES/Brewfile"

say "Configs"
backup="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
for package in "${PACKAGES[@]}"; do
  # Files Stow would refuse to replace: move them out of the way first.
  conflicts=$(stow -d "$DOTFILES" -t "$HOME" -n "$package" 2>&1 \
    | sed -n 's/.*existing target \(is not owned by stow\|is neither a link nor a directory\): //p; s/.*over existing target \(.*\) since.*/\1/p')
  while IFS= read -r target; do
    [[ -z "$target" ]] && continue
    mkdir -p "$backup/$(dirname "$target")"
    mv "$HOME/$target" "$backup/$target"
  done <<<"$conflicts"
  stow -d "$DOTFILES" -t "$HOME" --restow "$package"
  ok "$package"
done
[[ -d "$backup" ]] && echo "  Replaced files are in $backup"

say "kshell"
# The configs call kshell at ~/.local/bin/kshell; point it at Homebrew's.
mkdir -p "$HOME/.local/bin"
[[ -e "$HOME/.local/bin/kshell" ]] || ln -s "$(brew --prefix)/bin/kshell" "$HOME/.local/bin/kshell"
kshell setup

say "Theme"
kshell theme "$THEME"
lwp autostart-on >/dev/null 2>&1 || true
open -a AeroSpace || true
ok "$THEME"

say "Done"
cat <<EOF
  • Allow kshell in System Settings → Privacy & Security if it asked
    (Screen Recording, Accessibility), then: brew services restart kshell
  • alt-1…9 switch workspaces, alt-shift-1…9 move windows, alt-t picks a theme.
  • kshell doctor checks everything again any time.
EOF
