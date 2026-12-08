# What this setup runs on. `brew bundle` installs whatever is missing and
# leaves the rest alone; install.sh runs it for you.

tap "nikitabobko/tap"
tap "felixkratz/formulae"
tap "d12frosted/emacs-plus"
tap "kaydenvrh/tap"

# The desktop: tiling, the shell over it, live wallpapers, window borders
cask "nikitabobko/tap/aerospace"
brew "kaydenvrh/tap/kshell"
brew "kaydenvrh/tap/lwp"
brew "felixkratz/formulae/borders"

# Terminals and fonts
cask "kitty"
cask "ghostty"
cask "font-hack-nerd-font"
cask "font-jetbrains-mono-nerd-font"

# The terminal side
brew "neovim"
brew "tmux"
brew "herdr"
brew "fastfetch"
brew "fzf"
brew "fd"
brew "lazygit"

# Media: what kshell's media centre and music use, and YouTube in the terminal
brew "nowplaying-cli"
brew "termusic"
brew "grpcurl"        # kshell talks to termusic over its gRPC socket
brew "jq"
brew "mpv"
brew "yt-dlp"
brew "ffmpeg"
brew "kaydenvrh/tap/yt-tui"

# Linking the configs into place
brew "stow"
cask "zed"
brew "d12frosted/emacs-plus/emacs-plus"   # built with ~/.config/emacs-plus/build.yml (blur patch)
