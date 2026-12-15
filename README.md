# Dotfiles

Terminal setup shared between the laptop and the Mila cluster: zsh
(Powerlevel10k, zinit), tmux, Neovim and Alacritty. The DRAC clusters
(Trillium, Tamia) and Lynx get a deliberately small part of it: a bash config and
`whyqueue`.

## Install on a machine

```bash
git clone git@github.com:milosobral/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

`install.sh` is safe to re-run and needs no sudo. It:

1. symlinks the configs into place, backing up any real file it replaces;
2. installs missing tools into `~/.local` (nvim, fzf, zoxide, ripgrep, fd);
3. bootstraps the tmux plugin manager and enables the commit guard.

zsh plugins and nvim plugins install themselves on first launch. Then fill in
`~/.secrets.zsh` (created from `secrets.zsh.example`) and open a new shell.

On a DRAC cluster or Lynx, clone over https (`git clone
https://github.com/milosobral/dotfiles.git ~/dotfiles`) and run the same
`./install.sh`. There it only links `whyqueue` into `~/.local/bin` and adds
one line at the end of `~/.bashrc` (after a backup) that loads
`bash/drac.bashrc`. The shell stays bash and nothing is downloaded.

## Layout

| Path | What | Where it is used |
|---|---|---|
| `zsh/.zshrc` | Shared shell config | everywhere |
| `zsh/laptop.zsh` | conda, nvm, Mila helpers (`mila-attach`, `mila-herdr`, `fwd`, `dots-sync`) | laptop |
| `zsh/mila.zsh` | Mila aliases, list of clusters for `whyqueue -a` | Mila nodes |
| `shell/cluster.sh` | Aliases shared by all clusters (`squeue` format, `ll`, `cdrun`) | Mila and DRAC |
| `bash/mila.bashrc` | Hands interactive bash over to zsh | Mila nodes |
| `bash/drac.bashrc` | Prompt with the cluster name, history, fzf keys | DRAC clusters |
| `bin/whyqueue` | Says why your Slurm jobs are pending | Mila and DRAC |
| `tmux/tmux.conf` | Shared tmux config, with a `%if` block for Mila | everywhere |
| `nvim/` | Neovim config | everywhere |
| `alacritty/` | Terminal config | laptop |
| `voxtype/` | Local hold-to-talk voice dictation config (`Parakeet v3`) and Ubuntu setup helper | laptop |
| `herdr/` | Herdr app: `custom` layout, its sidebar/tab mods, a `usage` mod (Claude and Antigravity quotas in the sidebar), Catppuccin theme | laptop |
| `bin/mila-code-proxy` | ssh proxy that finds the running `mila-code` job | laptop |
| `secrets.zsh.example` | Template for the untracked `~/.secrets.zsh` | everywhere |
| `hooks/pre-commit` | Refuses commits that look like they add a secret | everywhere |

The shared `.zshrc` picks `laptop.zsh` or `mila.zsh` from the hostname.

## Daily use

| Command | Where | What it does |
|---|---|---|
| `mila-attach` | laptop, in its own terminal window | Mila login if needed, starts the `mila-code` job if none runs, attaches to the tmux on the compute node |
| `mila-herdr` | laptop, any terminal | Same login and job steps, then reconnects the `mila-code` Herdr machine and shows its space in the Herdr window (one-time setup: `hc machine add mila-code`) |
| `fwd 8080` | laptop | Forwards a port from the compute node over the existing connection |
| `dots-sync` | laptop | Pushes the dotfiles and pulls them on Mila and on the DRAC clusters connected from the Mila node |
| `whyqueue` | any cluster | Why your jobs are pending: who is ahead, what is free, limits reached, estimated start |
| `whyqueue -a` | Mila node | The same for Mila and every DRAC cluster with an open ssh connection |
| `dots-status` | laptop | Says whether Mila and the laptop are on the same commit |
| prefix `Ctrl+s` / `Ctrl+r` | tmux | Save / restore the tmux layout (also auto-saved every 15 minutes) |
| hold `Right Ctrl` (`Esc` cancels) | laptop | Hold-to-talk local dictation (Voxtype + Parakeet v3), pastes at cursor |

## Changing a config

The live files are symlinks into this repo, so edit them in place, commit,
then run `dots-sync`. Re-run `./install.sh` on the other machine only when a
new file or tool was added.

## whyqueue

`bin/whyqueue` is one Python file (standard library only) that reads the
scheduler and explains each pending job in a few lines. It is read-only.

```bash
whyqueue            # this cluster
whyqueue -a         # plus the clusters in $WHYQUEUE_CLUSTERS (set in zsh/mila.zsh)
whyqueue -v         # adds the priority breakdown and how "ahead" is counted
whyqueue -s         # one line per job
whyqueue --json     # for scripts and agents
whyqueue -u someone # another user
```

With `-a` it pipes itself to `python3` on the other clusters over ssh
connections that are already open, so it works there even without a checkout.
It asks the scheduler about eight questions per run: run it by hand, not in a
loop (DRAC asks users not to poll the scheduler).

Secrets never go in the repo: put them in `~/.secrets.zsh` on each machine.
