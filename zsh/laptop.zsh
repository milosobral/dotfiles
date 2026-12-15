# Laptop-only zsh config. Sourced from the shared .zshrc.

export PATH=$PATH:/usr/local/go/bin
export PATH=$PATH:/home/milo/miniconda3/bin
export PATH="$PATH:$HOME/.cargo/bin"
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

function cursor {
    /opt/cursor/AppRun
}

# This alias runs the Cursor Setup Wizard, simplifying installation and configuration.
# For more details, visit: https://github.com/jorcelinojunior/cursor-setup-wizard
alias cursor-setup="$HOME/cursor-setup-wizard/cursor_setup.sh"

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$("$HOME/anaconda3/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$HOME/anaconda3/etc/profile.d/conda.sh" ]; then
        . "$HOME/anaconda3/etc/profile.d/conda.sh"
    else
        export PATH="$HOME/anaconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# ---------------------------------------------------------------------------
# Mila cluster
# ---------------------------------------------------------------------------

# Resources for the persistent mila-code job.
MILA_JOB_FLAGS=(-c 8 --mem 32G --time=5-00:00:00 --partition=main-cpu)

# Where the dotfiles repo is cloned on Mila and on the DRAC clusters.
MILA_DOTFILES='~/dotfiles'

# Other clusters that have a checkout (DRAC, and Mila's Lynx, which is set up
# the same way), one name per home directory (Trillium
# and Trillium GPU share theirs). They are reached from the Mila compute node.
DRAC_HOSTS=(trillium tamia lynx)

# Redo the Mila login (2FA) if the shared connection is gone. A shared
# connection can look alive locally while the network under it is gone (after
# sleep or a network change), so probe it for real; if it does not answer
# within 8 seconds, drop it and log in again.
mila-login() {
    if ssh -O check mila 2>/dev/null && ! timeout 8 ssh -n mila true 2>/dev/null; then
        echo "The Mila connection is stale; closing it and logging in again."
        ssh -O exit mila 2>/dev/null
    fi
    ssh -O check mila 2>/dev/null || ssh mila true
}

# Single entry point for Mila with tmux. Run it in its own terminal window,
# outside the local tmux. It:
#   1. redoes the Mila login (2FA) if the shared connection is gone,
#   2. submits the mila-code job if none is running, and waits for it,
#   3. attaches to (or creates) the persistent tmux on the compute node.
mila-attach() {
    local session="${1:-main}"

    if [[ -n "$TMUX" ]]; then
        echo "You are inside the local tmux. Run mila-attach in a separate terminal window." >&2
        return 1
    fi
    mila-login || return 1
    mila-job || return 1
    dots-status -q
    ssh -t mila-code "tmux new-session -A -s ${(q)session}"
}

# Same as mila-attach, but for Herdr: the compute node is the Herdr machine
# `mila-code` (added once with `hc machine add mila-code`), whose herdr-core
# keeps the terminals alive. Run it from any terminal. After the login and the
# job, it reconnects the machine if needed and shows its space in the Herdr
# window, creating one named after the argument (default: mila) if none exists.
mila-herdr() {
    local name="${1:-mila}" space

    mila-login || return 1
    mila-job || return 1
    dots-status -q
    if [[ "$(hc machine ls --json | jq -r '.machines[] | select(.name == "mila-code") | .state')" != connected ]]; then
        hc machine login mila-code || return 1
    fi
    space="$(herdr-app ls | jq -r '[.spaces[] | select(.machine == "mila-code")][0].id // empty')"
    if [[ -n "$space" ]]; then
        herdr-app do space.select --id "$space" >/dev/null
    else
        herdr-app do space.new --machine mila-code --name "$name" >/dev/null
    fi
}

# Make sure a mila-code job is running: submit one if there is none, then wait
# until it starts. Same submission as `mila code --persist`, minus the editor.
mila-job() {
    local state jobid
    local query='squeue --me --name=mila-code --states=RUNNING,PENDING --noheader --format="%T %i %N"'

    state="$(ssh -n mila "$query" | sort -r | head -n 1)"
    if [[ -z "$state" ]]; then
        jobid="$(ssh -n mila "cd \$SCRATCH && sbatch --parsable ${(j: :)${(q)MILA_JOB_FLAGS[@]}} --job-name=mila-code --wrap 'srun sleep 7d'")" || return 1
        [[ "$jobid" == <-> ]] || { echo "Job submission failed: $jobid" >&2; return 1; }
        echo "Submitted mila-code job $jobid (${MILA_JOB_FLAGS[*]})."
        state="PENDING $jobid"
    fi

    while [[ "$state" != RUNNING* ]]; do
        [[ -n "$state" ]] || { echo "The mila-code job disappeared from the queue." >&2; return 1; }
        echo "Waiting for the mila-code job to start (${state%% *})... Ctrl+C to stop waiting."
        sleep 5
        state="$(ssh -n mila "$query" | sort -r | head -n 1)"
    done
    echo "mila-code job ${${(s: :)state}[2]} is running on ${${(s: :)state}[3]}."
}

# Editor-based alternatives (open VS Code / Cursor on a compute node).
cpupls() {
    # Defaults to "Foundry" if no argument is provided
    local target="${1:-Foundry}"

    mila code "$target" --command code --persist --alloc "${MILA_JOB_FLAGS[@]}"
}

gpupls() {
    # Defaults to "Foundry" if no argument is provided
    local target="${1:-Foundry}"

    mila code "$target" --command cursor --persist --alloc -c 6 --mem 28G --time=24:00:00 --partition=unkillable --gres=gpu:rtx8000:1
}

# Forward a port from the mila-code compute node to the laptop, over the
# existing connection (no new login). Usage: fwd 8080 [local_port]
fwd() {
    local remote="${1:?usage: fwd <remote_port> [local_port]}" local_port="${2:-$1}" node
    node="$(ssh -n mila 'squeue --me --name=mila-code --states=RUNNING --noheader --format=%N' | head -n 1)"
    [[ -n "$node" ]] || { echo "No running mila-code job." >&2; return 1; }
    ssh -O forward -L "${local_port}:localhost:${remote}" "$node" \
        && echo "http://localhost:${local_port} -> ${node}:${remote}  (stop with: ssh -O cancel -L ${local_port}:localhost:${remote} ${node})"
}

# ---------------------------------------------------------------------------
# Dotfiles sync
# ---------------------------------------------------------------------------

# Tell whether the Mila checkout is on the same commit as the laptop.
# With -q, stay silent when everything is in sync (used by mila-attach).
dots-status() {
    local here there ok=1
    here="$(git -C "$DOTFILES" rev-parse HEAD 2>/dev/null)"
    there="$(ssh -n mila "git -C $MILA_DOTFILES rev-parse HEAD" 2>/dev/null)"
    if [[ -z "$there" ]]; then
        echo "dotfiles: could not read the Mila checkout ($MILA_DOTFILES). Is the Mila connection up?"; ok=0
    elif [[ "$here" != "$there" ]]; then
        echo "dotfiles: Mila is on a different commit than the laptop. Run dots-sync."; ok=0
    fi
    if [[ -n "$(git -C "$DOTFILES" status --porcelain 2>/dev/null)" ]]; then
        echo "dotfiles: uncommitted changes on the laptop."; ok=0
    fi
    if (( ok )) && [[ "$1" != -q ]]; then
        echo "dotfiles: laptop and Mila are in sync (${here[1,7]}), nothing uncommitted."
    fi
}

# Push the laptop's dotfiles to GitHub, then pull them on Mila and on every
# DRAC cluster the Mila compute node has an open connection to.
dots-sync() {
    if [[ -n "$(git -C "$DOTFILES" status --porcelain)" ]]; then
        echo "Uncommitted changes in $DOTFILES; commit them first:" >&2
        git -C "$DOTFILES" status --short >&2
        return 1
    fi
    git -C "$DOTFILES" pull --ff-only || return 1
    git -C "$DOTFILES" push || return 1
    ssh mila "git -C $MILA_DOTFILES pull --ff-only" || return 1
    echo "Mila is up to date. Open a new shell there (or re-run ./install.sh if files or tools were added)."

    local host
    for host in $DRAC_HOSTS; do
        ssh -n mila-code "ssh -o BatchMode=yes -o ConnectTimeout=10 $host 'git -C $MILA_DOTFILES pull --ff-only'" 2>/dev/null \
            && echo "$host is up to date." \
            || echo "$host skipped: no open connection from the Mila node (run 'ssh $host' there once), or no checkout."
    done
}
