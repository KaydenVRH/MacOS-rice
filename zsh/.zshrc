# Interactive shells. PATH is set in .zprofile (and .zshenv for cargo/lwp);
# typeset -U keeps it free of the duplicates nested shells would add.
typeset -U path

eval "$(starship init zsh)"
eval "$(zoxide init zsh)"

# pipx and `go install` tools; repeated from .zprofile for non-login shells.
export PATH="$PATH:$HOME/.local/bin:$HOME/go/bin"

alias py="python3"
# Run one of ~/dotfiles/scripts, picked with choose.
alias runscript='sel="$(find "$HOME/dotfiles/scripts" -maxdepth 1 -type f -name "*.sh" -print | choose)"; [ -n "$sel" ] && bash "$sel"'
