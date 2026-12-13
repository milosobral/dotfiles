# Terminal Configuration Cheat Sheet

## Tmux
### Leader Key
- `<Leader>` → `Ctrl + Space`

### Window Management
- `<Leader>c` → Open a new window
- `Ctrl + l` → Go to the window on the right
- `Ctrl + h` → Go to the window on the left
- `<Leader>k` / `<Leader>j` → Split side by side / stacked
- `<Leader>K` → Split side by side; from nvim, opens nvim in the open file's folder

### Copy-Paste
- `<Leader>[` → Open a prompt as a buffer to copy-paste in the terminal

---

## Neovim
Config: `nvim/init.lua`. `<Leader>` → `Space`

### Search
- `<Leader>sf` → Find a file in the project
- `<Leader>sg` → Search text in the project (live grep)
- `<Leader>sw` → Search the word under the cursor
- `<Leader>sr` → Reopen the last search
- `<Leader>sh` → Search help
- `<Leader><Leader>` → Open buffers; `Ctrl + d` closes the highlighted one
- In a search: `Ctrl + n` / `Ctrl + p` move, `Enter` opens, `Esc` closes

### Git changes
- `]h` / `[h` → Next / previous changed block
- `<Leader>go` → Toggle an inline diff of the changes

### Markdown
- `<Leader>m` → Toggle the rendered view

### Python (needs `uv tool install ty`)
- `gd` → Go to definition
- `grr` → List references
- `K` → Show documentation
- `Ctrl + o` → Jump back

### Windows
- `<Leader>wv` → Vertical split
- `<Leader>wz` → Set the current window to maximum width
- `<Leader>w=` → Set all windows to equal width
- `Ctrl + w` then `h` / `j` / `k` / `l` → Move between windows

### Plugins
- `:lua vim.pack.update()` → Check for plugin updates; `:write` accepts them

---

## ZSH
### General Commands
- `c` → Clear terminal
- `gca` → Add and commit changes
- `gst` → Git status

### Navigation with Zoxide
- `cd <partial_name>` → Change directory using a partial name (autocompleted by Zoxide)

---

## Voice Dictation (Laptop)
Config: `voxtype/config.toml` (Voxtype + Parakeet v3 + `gnome-voxtype-indicator`).
- Hold `Right Ctrl` → Record speech (red trace + Listening pill at top center)
- Release `Right Ctrl` → Transcribe locally and paste at cursor
- `Esc` (while holding `Right Ctrl`) → Cancel recording


