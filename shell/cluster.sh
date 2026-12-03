# Aliases shared by every cluster shell: sourced by zsh/mila.zsh (Mila, zsh)
# and by bash/drac.bashrc (DRAC clusters, bash). Keep it valid in both shells.

alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'

# squeue: only my jobs, with wide name, time limit, CPU and GPU columns.
alias squeue='squeue -u $USER --format="%.18i %.10P %.35j %.8T %.10M %.10l %.4D %.4C %.18b %R"'

alias cdrun='cd $SCRATCH/runs'
