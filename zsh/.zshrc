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
# Bare Ctrl+s normally freezes terminal output until Ctrl+q (XON/XOFF flow
# control). Turn that off so a stray Ctrl+s cannot hang the terminal.
[[ -t 0 ]] && stty -ixon
setopt no_flow_control

# No terminal bell from the shell: not on completion, history or editing errors.
setopt no_beep no_list_beep no_hist_beep

# Standard (emacs-style) line editing: no vi modes, Esc does nothing special.
bindkey -e

# Word operations stop at / . - = instead of swallowing a whole path.
WORDCHARS='*?_[]~&;!#$%^(){}<>'

# Built in with these keys: Ctrl+a / Ctrl+e (start / end of line),
# Ctrl+w (delete previous word), Ctrl+u (delete line), Ctrl+k (delete to end).
# Ctrl+Backspace: Alacritty sends it as Ctrl+w; other terminals send Ctrl+h.
bindkey '^H' backward-kill-word
bindkey '^[[3;5~' kill-word            # Ctrl+Delete
bindkey '^[[1;5D' backward-word        # Ctrl+Left
bindkey '^[[1;5C' forward-word         # Ctrl+Right
bindkey '^[[H'  beginning-of-line      # Home
bindkey '^[OH'  beginning-of-line
bindkey '^[[1~' beginning-of-line
bindkey '^[[F'  end-of-line            # End
bindkey '^[OF'  end-of-line
bindkey '^[[4~' end-of-line
bindkey '^[[3~' delete-char            # Delete

bindkey '^f' autosuggest-accept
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
