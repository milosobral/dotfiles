# Shared zsh config: identical on every machine.
# Machine-specific parts live in zsh/laptop.zsh and zsh/mila.zsh (loaded at the end).
# Secrets live in ~/.secrets.zsh, which is never tracked.

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Where this repo is checked out (~/.zshrc is a symlink into it).
export DOTFILES="${${(%):-%x}:A:h:h}"

export PATH="$HOME/.local/bin:$PATH"

# On Mila, Lmod exports FPATH for ksh, which replaces zsh's own function path
# and hides compinit. Put the system function directories back when missing.
if [[ -z "$(print -l ${^fpath}/compinit(N))" ]]; then
  fpath+=(
    /usr/local/share/zsh/site-functions(/N)
    /usr/share/zsh/vendor-functions(/N)
    /usr/share/zsh/vendor-completions(/N)
    /usr/share/zsh/site-functions(/N)
    /usr/share/zsh/functions/*(/N)
  )
fi

# ---- Plugins (zinit installs itself and the plugins on first launch) ----
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

zinit ice depth=1; zinit light romkatv/powerlevel10k

zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

zinit snippet OMZL::git.zsh
zinit snippet OMZP::git

autoload -Uz compinit && compinit
zinit cdreplay -q

# ---- Keys ----
bindkey -v
# Ctrl+Backspace is sent as C-W by Alacritty and deletes the previous word.
bindkey -M viins '^H' backward-kill-word
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^?' vi-backward-delete-char
bindkey -M viins $'\e[127;5u' backward-kill-word
bindkey '^f' autosuggest-accept
bindkey '^a' beginning-of-line
bindkey '^e' end-of-line
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# ---- History ----
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# ---- Completion styling ----
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# ---- Aliases ----
alias ls='ls --color'
alias c='clear'
alias ll='ls -color -l'
alias gitree='git log --graph --oneline --color --all --decorate'
if (( $+commands[nvim] )); then
  alias vim='nvim'
  export EDITOR=nvim
fi

# ---- Shell integrations (skipped when the tool is not installed) ----
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
(( $+commands[fzf] )) && eval "$(fzf --zsh)"
(( $+commands[zoxide] )) && eval "$(zoxide init --cmd cd zsh)"

# ---- Secrets (untracked, see secrets.zsh.example) ----
[[ -r ~/.secrets.zsh ]] && source ~/.secrets.zsh

# ---- Machine-specific config ----
case "${HOST%%.*}" in
  cn-*|login-*) source "$DOTFILES/zsh/mila.zsh" ;;
  *)            source "$DOTFILES/zsh/laptop.zsh" ;;
esac
