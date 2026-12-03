# Dotfiles

Terminal setup shared between the laptop and the Mila cluster: zsh
(Powerlevel10k, zinit), tmux, Neovim and Alacritty.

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

## Layout

| Path | What | Where it is used |
|---|---|---|
| `zsh/.zshrc` | Shared shell config | everywhere |
| `zsh/laptop.zsh` | conda, nvm, Mila helpers (`mila-attach`, `fwd`, `dots-sync`) | laptop |
| `zsh/mila.zsh` | Slurm aliases and helpers | Mila nodes |
| `bash/mila.bashrc` | Hands interactive bash over to zsh | Mila nodes |
| `tmux/tmux.conf` | Shared tmux config, with a `%if` block for Mila | everywhere |
| `nvim/` | Neovim config | everywhere |
| `alacritty/` | Terminal config | laptop |
| `bin/mila-code-proxy` | ssh proxy that finds the running `mila-code` job | laptop |
| `secrets.zsh.example` | Template for the untracked `~/.secrets.zsh` | everywhere |
| `hooks/pre-commit` | Refuses commits that look like they add a secret | everywhere |

The shared `.zshrc` picks `laptop.zsh` or `mila.zsh` from the hostname.

## Daily use

| Command | Where | What it does |
|---|---|---|
| `mila-attach` | laptop, in its own terminal window | Mila login if needed, starts the `mila-code` job if none runs, attaches to the tmux on the compute node |
| `fwd 8080` | laptop | Forwards a port from the compute node over the existing connection |
| `dots-sync` | laptop | Pushes the dotfiles and pulls them on Mila |
| `dots-status` | laptop | Says whether Mila and the laptop are on the same commit |
| prefix `Ctrl+s` / `Ctrl+r` | tmux | Save / restore the tmux layout (also auto-saved every 15 minutes) |

## Changing a config

The live files are symlinks into this repo, so edit them in place, commit,
then run `dots-sync`. Re-run `./install.sh` on the other machine only when a
new file or tool was added.

Secrets never go in the repo: put them in `~/.secrets.zsh` on each machine.
