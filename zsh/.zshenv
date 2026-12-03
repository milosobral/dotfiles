# Read by every zsh, before the system and user zshrc. Keep it small.

# On Mila, Lmod exports FPATH for ksh, which replaces zsh's own function path
# and hides compinit (the system zshrc already needs it). Put the system
# function directories back when they are missing.
if [[ -z "$(print -l ${^fpath}/compinit(N))" ]]; then
  fpath+=(
    /usr/local/share/zsh/site-functions(/N)
    /usr/share/zsh/vendor-functions(/N)
    /usr/share/zsh/vendor-completions(/N)
    /usr/share/zsh/site-functions(/N)
    /usr/share/zsh/functions/*(/N)
    /usr/share/zsh/functions/*/*(/N)
  )
fi

[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
