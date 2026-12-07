# Mila-cluster-only zsh config. Sourced from the shared .zshrc on login and
# compute nodes. Ported from the former ~/.bashrc.

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# TinyTeX (lightweight TeX Live, install extra packages with: tlmgr install <pkg>)
export PATH="$HOME/bin:$HOME/.TinyTeX/bin/x86_64-linux:$PATH"

# ---- Aliases ----
# ll, la, l, grep, the squeue format and cdrun are shared with the DRAC clusters.
source "$DOTFILES/shell/cluster.sh"

alias sq='watch -n 60 squeue -u $USER'
alias nvsmi='watch -n 1 nvidia-smi'
alias htop='htop -u $USER'
alias cdproj='cd /network/projects/neuro-galaxy/data'
alias inspect='ncdu'
alias nvtop='module load anaconda/3 && conda activate nvtop && nvtop'
alias arclone='module load anaconda/3 && conda activate rclone'
alias rclone='rclone --s3-no-check-bucket'
alias ollama='module load anaconda/3 && conda activate ollama && ollama'

# Clusters that `whyqueue -a` also asks, over the ssh connections opened from
# this node (see ~/.ssh/config). Mila itself is always included.
export WHYQUEUE_CLUSTERS="trillium trillium-gpu tamia lynx"
