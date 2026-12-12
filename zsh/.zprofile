eval "$(/opt/homebrew/bin/brew shellenv zsh)"

# pipx and `go install` tools (gopls, dlv, …)
export PATH="$PATH:$HOME/.local/bin:$HOME/go/bin"
