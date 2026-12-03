# ~/.bashrc on the Mila cluster (managed by the dotfiles repo).
#
# The login shell on Mila is bash and is set centrally, so interactive bash
# sessions hand over to zsh here. Non-interactive bash (scp, Slurm job
# scripts, remote helpers) stops at the next block and is unaffected.
#
# Escape hatch: start bash with DOTFILES_NO_ZSH=1 to stay in bash.

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

if [ -z "${DOTFILES_NO_ZSH:-}" ] && [ -r "$HOME/.zshrc" ] && command -v zsh >/dev/null 2>&1; then
    export SHELL="$(command -v zsh)"
    exec zsh -l
fi

# ---- Fallback: plain bash, when zsh is unavailable ----
HISTCONTROL=ignoreboth
shopt -s histappend
HISTSIZE=1000
HISTFILESIZE=2000
shopt -s checkwinsize
PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
alias ls='ls --color=auto'
alias ll='ls -alF'
