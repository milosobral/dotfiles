# Interactive bash on the DRAC / Alliance clusters (Trillium, Tamia, ...) and
# on Lynx (Mila), which is set up the same way and also sets $CC_CLUSTER.
#
# install.sh adds one line at the end of ~/.bashrc that sources this file, so
# the lines each site puts in ~/.bashrc stay as they are. These clusters keep
# bash on purpose: no zsh, plugins or nvim to maintain there.

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) PATH="$HOME/.local/bin:$PATH" ;;
esac

# Everything below is for interactive shells only.
case $- in
    *i*) ;;
      *) return ;;
esac

. "$(dirname "${BASH_SOURCE[0]}")/../shell/cluster.sh"

# ---- History: long, without duplicates, written after every command so
# several open shells do not overwrite each other's history.
HISTSIZE=100000
HISTFILESIZE=200000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize
case "${PROMPT_COMMAND:-}" in
    *"history -a"*) ;;
    *) PROMPT_COMMAND="history -a${PROMPT_COMMAND:+; $PROMPT_COMMAND}" ;;
esac

# ---- Prompt: which cluster this is, then the folder.
# Trillium and Trillium GPU share a home and the same $CC_CLUSTER, so the GPU
# side is told apart by its login node names (trig-...).
case "$(hostname -s)" in
    trig-*) __cluster=trillium-gpu ;;
    *)      __cluster="${CC_CLUSTER:-$(hostname -s)}" ;;
esac
PS1='\[\e[1;35m\]'"$__cluster"'\[\e[0m\] \[\e[1;34m\]\w\[\e[0m\] \$ '
unset __cluster

# ---- fzf (provided by the cluster): Ctrl+r fuzzy history, Ctrl+t files.
if command -v fzf >/dev/null 2>&1; then
    eval "$(fzf --bash 2>/dev/null)"
fi
