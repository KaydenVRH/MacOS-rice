#!/usr/bin/env bash
# Install this setup on Arch Linux — install.sh hands over to this on Linux:
#
#   curl -fsSL https://raw.githubusercontent.com/KaydenVRH/MacOS-rice/main/install.sh | bash
#
# The packages in arch-packages.txt (paru for the AUR ones), the drivers this
# laptop needs, yt-tui built from source, then the configs linked into place
# with Stow (anything already there is moved to ~/.dotfiles-backup first).
# Safe to run again: each step skips what is already done.
set -euo pipefail

DOTFILES="$HOME/dotfiles"
# The packages both systems share, plus hypr and quickshell (Linux's AeroSpace
# and kshell). kshell's config comes too: its [[theme_launcher.themes]] are the
# theme list here as well, and its [theme] section is the active theme that
# yt-tui and the bar follow.
PACKAGES=(claude fastfetch fontconfig hypr kitty kshell nvim quickshell tmux)

say() { printf '\n\033[1;35m==>\033[0m \033[1m%s\033[0m\n' "$1"; }
ok() { printf '  \033[36m✓\033[0m %s\n' "$1"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$1"; }

[[ $EUID -ne 0 ]] || { echo "Run this as your own user; it asks for sudo when it needs it." >&2; exit 1; }

list() { sed 's/#.*//; s/[[:space:]]*$//' "$DOTFILES/arch-packages.txt" | grep -v '^$' || true; }

say "Packages"
mapfile -t official < <(list | grep -v '^aur:')
sudo pacman -Syu --needed --noconfirm "${official[@]}"
ok "${#official[@]} from the Arch repos"

say "AUR"
if ! command -v paru >/dev/null 2>&1; then
  sudo pacman -S --needed --noconfirm base-devel
  build=$(mktemp -d)
  git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$build/paru-bin"
  (cd "$build/paru-bin" && makepkg -si --noconfirm)
  rm -rf "$build"
fi
mapfile -t aur < <(list | sed -n 's/^aur://p')
paru -S --needed --noconfirm "${aur[@]}"
ok "${#aur[@]} from the AUR"

say "Laptop"
# NVIDIA's open modules cover Turing and newer (the A15's RTX 2050 is Ampere).
# The desktop runs on the AMD iGPU; the NVIDIA card is for prime-run.
if lspci 2>/dev/null | grep -qi 'nvidia'; then
  if pacman -Q linux >/dev/null 2>&1; then nvidia=nvidia-open; else nvidia="nvidia-open-dkms linux-headers"; fi
  # shellcheck disable=SC2086 # two packages in one word on purpose
  sudo pacman -S --needed --noconfirm $nvidia nvidia-utils nvidia-prime
  # The kms hook puts nouveau in the initramfs, where it takes the card before
  # nvidia can ("already bound to nouveau"). Drop it, and load amdgpu early by
  # name instead so the screen still comes up at once.
  if grep -q '^HOOKS=.* kms' /etc/mkinitcpio.conf; then
    sudo sed -i -E '/^HOOKS=/ s/ kms//' /etc/mkinitcpio.conf
    if lspci 2>/dev/null | grep -Ei 'vga|display' | grep -qi 'amd'; then
      grep -q '^MODULES=.*amdgpu' /etc/mkinitcpio.conf \
        || sudo sed -i -E 's/^MODULES=\((.+)\)/MODULES=(\1 amdgpu)/; s/^MODULES=\(\)/MODULES=(amdgpu)/' /etc/mkinitcpio.conf
    fi
    sudo mkinitcpio -P
    warn "restart once so nvidia, not nouveau, takes the card"
  fi
  ok "NVIDIA driver, prime-run"
fi
# asusctl: fan profiles, charge limit, keyboard light; supergfxctl (AUR): GPU modes.
if grep -qi 'asus' /sys/class/dmi/id/sys_vendor 2>/dev/null; then
  sudo pacman -S --needed --noconfirm asusctl
  paru -S --needed --noconfirm supergfxctl
  sudo systemctl enable --now supergfxd.service
  ok "asusctl, supergfxctl"
fi
sudo systemctl enable --now bluetooth.service
ok "Bluetooth"

say "yt-tui"
if command -v yt-tui >/dev/null 2>&1; then
  ok "installed"
elif cargo install --locked --git https://github.com/KaydenVRH/yt-tui 2>/dev/null; then
  ok "built into ~/.cargo/bin"
else
  # The repo is private until release: clone it with your GitHub login, then
  # `cargo install --locked --path <clone>`.
  warn "couldn't build it from GitHub (private repo?); skipped"
fi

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

# The themes' kitty, neovim and Claude files are kshell's, and the wallpapers
# their own repo; both private until release, so this needs your GitHub login
# (gh auth login) and is skipped without it. kshell doesn't run here: its
# checkout is only where the theme files come from.
mkdir -p "$HOME/programs" "$HOME/.claude/themes"
for repo in kshell wallpapers; do
  if [[ -d "$HOME/programs/$repo/.git" ]]; then
    git -C "$HOME/programs/$repo" pull --ff-only --quiet || true
  elif ! GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 "https://github.com/KaydenVRH/$repo.git" "$HOME/programs/$repo" 2>/dev/null; then
    warn "$repo: no access to KaydenVRH/$repo yet (gh auth login, then run this again)"
  fi
done
if [[ -x "$HOME/programs/kshell/scripts/link-themes.sh" ]]; then
  "$HOME/programs/kshell/scripts/link-themes.sh" >/dev/null
  ok "theme files (linked from ~/programs/kshell)"
fi
# Qt's ShaderEffect only takes compiled shaders.
"$DOTFILES/quickshell/.config/quickshell/shaders/build.sh" >/dev/null
ok "live wallpaper shaders"

say "Theme"
"$DOTFILES/scripts/linux-theme.sh" "${THEME:-Eclipse}"

say "Done"
cat <<EOF
  • Start Hyprland from the TTY: start-hyprland
  • alt-enter a terminal, alt-r apps, alt-t themes, alt-1…9 workspaces,
    alt-shift-q closes a window, alt-shift-x leaves Hyprland.
  • Not here yet: the rest of the Quickshell shell (menus, notifications)
    and live wallpapers.
EOF
