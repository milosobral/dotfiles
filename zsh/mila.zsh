# Mila-cluster-only zsh config. Sourced from the shared .zshrc on login and
# compute nodes. Ported from the former ~/.bashrc.

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# TinyTeX (lightweight TeX Live, install extra packages with: tlmgr install <pkg>)
export PATH="$HOME/bin:$HOME/.TinyTeX/bin/x86_64-linux:$PATH"

# ---- Aliases ----
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias sq='watch -n 60 squeue -u $USER'
alias nvsmi='watch -n 1 nvidia-smi'
alias htop='htop -u $USER'
alias cdproj='cd /network/projects/neuro-galaxy/data'
alias cdrun='cd $SCRATCH/runs'
alias inspect='ncdu'
alias nvtop='module load anaconda/3 && conda activate nvtop && nvtop'
alias arclone='module load anaconda/3 && conda activate rclone'
alias rclone='rclone --s3-no-check-bucket'
alias ollama='module load anaconda/3 && conda activate ollama && ollama'
alias squeue='squeue -u $USER --format="%.18i %.10P %.35j %.8T %.10M %.10l %.4D %.4C %.18b %R"'

# Custom Slurm job history summary (default: 1 day(s))
myjobs() {
    local days="${1:-1}"

    sacct -u "$USER" -S "now-${days}days" -X --format=JobID,JobName,State,Start,End,Elapsed --parsable2 | awk -F'|' -v days="$days" '
    function parse_elapsed(str,  parts, d, h, m, s, np) {
        d = 0; h = 0; m = 0; s = 0
        sub(/\..*/, "", str)
        if (str ~ /-/) {
            split(str, parts, "-")
            d = parts[1]
            str = parts[2]
        }
        np = split(str, parts, ":")
        if (np == 3) { h = parts[1]; m = parts[2]; s = parts[3] }
        else if (np == 2) { m = parts[1]; s = parts[2] }
        return (d * 86400) + (h * 3600) + (m * 60) + s
    }

    function fmt_sec(sec,  d, h, m, s) {
        d = int(sec / 86400); sec %= 86400
        h = int(sec / 3600);  sec %= 3600
        m = int(sec / 60);    s = sec % 60
        if (d > 0) return sprintf("%dd %02dh %02dm %02ds", d, h, m, s)
        if (h > 0) return sprintf("%02dh %02dm %02ds", h, m, s)
        return sprintf("%02dm %02ds", m, s)
    }

    BEGIN { OFS="\t" }
    NR==1 { next }
    $1 != "" {
        split($1, a, "_")
        b = a[1]
        if (!(b in seen)) {
            order[++n] = b
            seen[b] = 1
            name[b] = $2
            state[b] = $3
            start[b] = $4
            end[b] = $5
            elapsed[b] = $6
        }
        count[b]++
        total_tasks++
        total_sec += parse_elapsed($6)

        if ($4 != "Unknown" && $4 != "" && ($4 < start[b] || start[b] == "Unknown")) start[b] = $4
        if ($5 != "Unknown" && $5 != "" && ($5 > end[b] || end[b] == "Unknown")) end[b] = $5
    }
    END {
        print "JOB_ID", "TASKS", "JOB_NAME", "STATE", "START", "END", "ELAPSED"
        for (i = n; i >= 1; i--) {
            id = order[i]
            print id, count[id], name[id], state[id], start[id], end[id], elapsed[id]
        }
        print "___SUMMARY___"
        printf "\nSummary (%s days): %d unique job(s) (%d total task(s)) | Total Runtime: %s\n", days, n, total_tasks, fmt_sec(total_sec)
    }' | {
        local output
        output=$(cat)
        echo "${output%%___SUMMARY___*}" | column -t -s $'\t'
        echo "${output#*___SUMMARY___}"
    }
}

# Watch Slurm jobs by name and notify via ntfy.sh.
# The topic comes from NTFY_TOPIC in ~/.secrets.zsh (or the second argument).
notify_job() {
    local job_name="$1"
    local topic="${2:-$NTFY_TOPIC}"

    if [ -z "$job_name" ]; then
        echo "Usage: notify_job <job_name> [custom_topic]"
        return 1
    fi
    if [ -z "$topic" ]; then
        echo "No ntfy topic: set NTFY_TOPIC in ~/.secrets.zsh or pass one as the second argument."
        return 1
    fi

    echo "Watching jobs named '$job_name' in the background..."

    ( exec -a "notify_watcher_$job_name" bash -c '
        job_name="$1"
        topic="$2"
        user="$3"
        host="$4"

        while squeue -u "$user" --name="$job_name" -h | grep -q .; do
            sleep 120
        done

        curl -s \
             -H "Title: Slurm Job Finished" \
             -H "Priority: high" \
             -H "Tags: party_popper,checkMark" \
             -d "All jobs matching '\''$job_name'\'' completed on $host!" \
             "https://ntfy.sh/$topic" > /dev/null
    ' _ "$job_name" "$topic" "$USER" "$(hostname)" ) > /dev/null 2>&1 &!
}

# List all active watchers and their job names
list_notifies() {
    if ! pgrep -f '^notify_watcher_' >/dev/null; then
        echo "No active job watchers running."
        return
    fi

    echo "Active job watchers:"
    pgrep -a -f '^notify_watcher_' |
    awk '
    {
        pid = $1
        for (i = 2; i <= NF; i++) {
            if ($i == "_") {
                printf("  PID %-6s Job %s\n", pid, $(i+1))
                break
            }
        }
    }'
}

# Stop a watcher by job name, or stop all
stop_notify() {
    local target="$1"
    if [ -z "$target" ]; then
        echo "Usage: stop_notify <job_name|all>"
        return 1
    fi

    if [ "$target" = "all" ]; then
        pkill -f "notify_watcher_"
        echo "Stopped all job watchers."
    else
        pkill -f "notify_watcher_$target"
        echo "Stopped watcher for '$target'."
    fi
}
