if type mise &>/dev/null; then
  eval "$(mise activate zsh)"
fi

if type starship &>/dev/null; then
  eval "$(starship init zsh)"
fi

if type fzf &>/dev/null; then
  source <(fzf --zsh)
fi

if type sheldon &>/dev/null; then
  eval "$(sheldon source)"
fi

if type zoxide &>/dev/null; then
  eval "$(zoxide init zsh)"
fi

if type git-wt &>/dev/null; then
  eval "$(git wt --init zsh)"
fi
