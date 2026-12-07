#!/usr/bin/env bash
# Set up this machine from the dotfiles repo. Safe to re-run. No sudo.
#
#   1. Symlinks the configs into place (existing real files are backed up).
#   2. Installs missing command-line tools into ~/.local.
#   3. Bootstraps the tmux plugin manager.
#
# On DRAC clusters (Trillium, Tamia, ...) and on Lynx it only does a small part of step 1:
# bash stays the shell, and nothing is downloaded. See the "drac" block.
#
# zsh plugins (zinit) and nvim plugins (vim.pack) install themselves the
# first time zsh / nvim starts.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y-%m-%d-%H%M%S)"
BIN="$HOME/.local/bin"
OPT="$HOME/.local/opt"

case "$(hostname -s)" in
    cn-*|login-*) MACHINE=mila ;;
    *)            MACHINE=laptop ;;
esac
# DRAC clusters all set CC_CLUSTER; their host names follow no common pattern.
if [ "$MACHINE" = laptop ] && [ -n "${CC_CLUSTER:-}" ]; then
    MACHINE=drac
fi

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }

# link <file in repo> <destination>
link() {
    local src="$DOTFILES/$1" dst="$2"
    if [ "$(readlink -f "$dst" 2>/dev/null)" = "$(readlink -f "$src")" ] && [ -L "$dst" ]; then
        note "ok       $dst"
        return
    fi
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mv "$dst" "$dst.bak-$STAMP"
        note "backup   $dst -> $dst.bak-$STAMP"
    fi
    ln -s "$src" "$dst"
    note "linked   $dst"
}

have() { command -v "$1" >/dev/null 2>&1; }

# fetch_tar <url> <dir to extract into> [tar options...]
fetch_tar() {
    local url="$1" dest="$2"; shift 2
    mkdir -p "$dest"
    curl -fsSL "$url" | tar -xz -C "$dest" "$@"
}

# ---------------------------------------------------------------------------
if [ "$MACHINE" = drac ]; then
    say "DRAC cluster ($CC_CLUSTER): bash config and whyqueue only"
    link bin/whyqueue "$BIN/whyqueue"

    # One line at the end of ~/.bashrc loads bash/drac.bashrc. The site's own
    # lines in ~/.bashrc are left alone.
    hook=". \"\$HOME${DOTFILES#"$HOME"}/bash/drac.bashrc\"  # dotfiles"
    if grep -qF "bash/drac.bashrc" "$HOME/.bashrc" 2>/dev/null; then
        note "ok       ~/.bashrc already loads bash/drac.bashrc"
    else
        [ -e "$HOME/.bashrc" ] && cp -p "$HOME/.bashrc" "$HOME/.bashrc.bak-$STAMP" \
            && note "backup   ~/.bashrc -> ~/.bashrc.bak-$STAMP"
        printf '\n%s\n' "$hook" >> "$HOME/.bashrc"
        note "added    one line to ~/.bashrc"
    fi

    git -C "$DOTFILES" config core.hooksPath hooks
    say "Done. Open a new shell to pick everything up."
    exit 0
fi

# ---------------------------------------------------------------------------
say "Linking configs ($MACHINE)"
link zsh/.zshrc      "$HOME/.zshrc"
link zsh/.zshenv     "$HOME/.zshenv"
link .p10k.zsh       "$HOME/.p10k.zsh"
link tmux/tmux.conf  "$HOME/.tmux.conf"
link nvim            "$HOME/.config/nvim"

if [ "$MACHINE" = laptop ]; then
    link alacritty/alacritty.toml "$HOME/.config/alacritty/alacritty.toml"
    link bin/mila-code-proxy      "$BIN/mila-code-proxy"
else
    link bash/mila.bashrc "$HOME/.bashrc"
    link bin/whyqueue     "$BIN/whyqueue"
fi

# ---------------------------------------------------------------------------
say "Secrets"
if [ ! -e "$HOME/.secrets.zsh" ]; then
    cp "$DOTFILES/secrets.zsh.example" "$HOME/.secrets.zsh"
    note "created  ~/.secrets.zsh from the template: fill it in"
fi
chmod 600 "$HOME/.secrets.zsh"
note "ok       ~/.secrets.zsh (mode 600, untracked)"

# ---------------------------------------------------------------------------
say "Tools (installed into ~/.local only when missing)"
mkdir -p "$BIN" "$OPT"
export PATH="$BIN:$PATH"

# nvim: the config needs 0.12 or newer (built-in plugin manager).
nvim_ok() {
    have nvim || return 1
    local minor
    minor="$(nvim --version | head -n 1 | sed -E 's/^NVIM v[0-9]+\.([0-9]+).*/\1/')"
    [ "${minor:-0}" -ge 12 ]
}
if nvim_ok; then
    note "ok       nvim ($(nvim --version | head -n 1))"
else
    rm -rf "$OPT/nvim-linux-x86_64"
    fetch_tar "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz" "$OPT"
    ln -sf "$OPT/nvim-linux-x86_64/bin/nvim" "$BIN/nvim"
    note "install  nvim ($("$BIN/nvim" --version | head -n 1))"
fi

if have fzf; then
    note "ok       fzf"
else
    [ -d "$HOME/.fzf" ] || git clone -q --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
    "$HOME/.fzf/install" --bin >/dev/null
    ln -sf "$HOME/.fzf/bin/fzf" "$BIN/fzf"
    note "install  fzf ($("$BIN/fzf" --version))"
fi

if have zoxide; then
    note "ok       zoxide"
else
    curl -fsSL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh \
        | sh -s -- --bin-dir "$BIN" >/dev/null 2>&1
    note "install  zoxide ($("$BIN/zoxide" --version))"
fi

# ripgrep: used by the nvim fuzzy finder. fd: no longer used by nvim.
RG_VERSION=14.1.1
FD_VERSION=10.2.0
if have rg; then
    note "ok       ripgrep"
else
    fetch_tar "https://github.com/BurntSushi/ripgrep/releases/download/${RG_VERSION}/ripgrep-${RG_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
        "$OPT/ripgrep" --strip-components=1
    ln -sf "$OPT/ripgrep/rg" "$BIN/rg"
    note "install  ripgrep ($("$BIN/rg" --version | head -n 1))"
fi
if have fd || have fdfind; then
    note "ok       fd"
else
    fetch_tar "https://github.com/sharkdp/fd/releases/download/v${FD_VERSION}/fd-v${FD_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
        "$OPT/fd" --strip-components=1
    ln -sf "$OPT/fd/fd" "$BIN/fd"
    note "install  fd ($("$BIN/fd" --version))"
fi

# ---------------------------------------------------------------------------
say "tmux plugins"
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
    git clone -q --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    note "install  tpm"
fi
if tmux list-sessions >/dev/null 2>&1; then
    # Needs a running tmux server to read the plugin list from.
    [ -n "${TMUX:-}" ] || export TMUX="$(tmux display-message -p '#{socket_path},#{pid},0')"
    "$HOME/.tmux/plugins/tpm/bin/install_plugins" | sed 's/^/    /'
else
    note "no tmux server running: press prefix + I inside tmux to install plugins"
fi

# ---------------------------------------------------------------------------
say "Git hooks"
git -C "$DOTFILES" config core.hooksPath hooks
note "ok       pre-commit secret check enabled"

say "Done. Open a new shell to pick everything up."
