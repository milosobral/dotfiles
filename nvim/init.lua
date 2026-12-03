-- Minimal Neovim config: read code, make small edits, search a project.
-- Three plugins, installed by Neovim's built-in manager (vim.pack, needs 0.12+).

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Options --------------------------------------------------------------------
vim.o.number = true
vim.o.relativenumber = true
vim.o.cursorline = true
vim.o.signcolumn = "yes" -- always reserve the margin so git markers don't shift the text
vim.o.scrolloff = 10
vim.o.showmode = false -- the statusline already shows the mode
vim.o.mouse = "a"
vim.o.ignorecase = true
vim.o.smartcase = true -- case-sensitive only when the search has a capital
vim.o.inccommand = "split" -- preview :s substitutions while typing
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.breakindent = true
vim.o.undofile = true -- undo history survives closing the file
vim.o.expandtab = true
vim.o.shiftwidth = 4
vim.o.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
-- Share the system clipboard. Deferred because detecting it can slow startup.
vim.schedule(function()
	vim.o.clipboard = "unnamedplus"
end)

-- Plugins --------------------------------------------------------------------
-- Exact versions are recorded in nvim-pack-lock.json next to this file.
-- Update with `:lua vim.pack.update()`, review, then `:write` to accept.
vim.pack.add({
	{ src = "https://github.com/catppuccin/nvim", name = "catppuccin" },
	-- "stable" = released versions; the main branch can require a newer nvim
	{ src = "https://github.com/nvim-mini/mini.nvim", version = "stable" },
	"https://github.com/MeanderingProgrammer/render-markdown.nvim",
}, { confirm = false })

require("catppuccin").setup({ flavour = "mocha", transparent_background = true })
vim.cmd.colorscheme("catppuccin")

require("mini.icons").setup() -- Nerd Font file icons for the picker and statusline
require("mini.statusline").setup()
require("mini.diff").setup() -- git change markers; [h / ]h jump between changes
require("mini.pick").setup()
require("render-markdown").setup({ sign = { enabled = false } }) -- keep the margin for git markers

-- Colour code blocks inside markdown with the classic highlighter, so no extra
-- language parsers have to be installed.
vim.g.markdown_fenced_languages = { "python", "bash", "sh", "lua", "json", "yaml", "toml" }
vim.api.nvim_set_hl(0, "@markup.raw.block", {}) -- stop the theme painting blocks one colour
vim.api.nvim_create_autocmd("FileType", {
	pattern = "markdown",
	callback = function(ev)
		vim.schedule(function()
			if vim.api.nvim_buf_is_valid(ev.buf) then
				vim.bo[ev.buf].syntax = "on"
			end
		end)
	end,
})

-- Keymaps --------------------------------------------------------------------
local map = function(keys, action, desc)
	vim.keymap.set("n", keys, action, { desc = desc })
end

map("<Esc>", "<cmd>nohlsearch<CR>", "Clear search highlight")
for _, key in ipairs({ "<Left>", "<Right>", "<Up>", "<Down>" }) do
	map(key, "<Nop>", "Arrow keys disabled")
end

-- Windows (move between them with Ctrl+w then h/j/k/l; tmux owns Ctrl+h/j/k/l)
map("<leader>wz", "<C-w>|", "Zoom window to full width")
map("<leader>w=", "<C-w>=", "Make windows equal size")
map("<leader>wv", "<C-w>v", "Split window vertically")

-- Search (inside the picker: Ctrl+n / Ctrl+p move, Enter opens, Esc closes)
local pick = MiniPick.builtin
map("<leader>sf", pick.files, "Search files")
map("<leader>sg", pick.grep_live, "Search text (live grep)")
map("<leader>sh", pick.help, "Search help")
map("<leader>sr", pick.resume, "Reopen last search")
map("<leader>sw", function()
	pick.grep({ pattern = vim.fn.expand("<cword>") })
end, "Search word under cursor")
map("<leader><leader>", function()
	-- Ctrl+d closes the highlighted buffer and removes it from the list
	local delete_buffer = function()
		local current = MiniPick.get_picker_matches().current
		vim.api.nvim_buf_delete(current.bufnr, {})
		MiniPick.set_picker_items(vim.tbl_filter(function(item)
			return item.bufnr ~= current.bufnr
		end, MiniPick.get_picker_items()))
	end
	pick.buffers({}, { mappings = { delete_buffer = { char = "<C-d>", func = delete_buffer } } })
end, "Search open buffers")

-- Git and markdown views
map("<leader>go", MiniDiff.toggle_overlay, "Toggle inline diff of git changes")
map("<leader>m", "<cmd>RenderMarkdown toggle<CR>", "Toggle rendered markdown")

-- Python go-to-definition -----------------------------------------------------
-- Uses the `ty` language server when it is installed (`uv tool install ty`).
-- Built-in keys: grr references, K docs, Ctrl+o jump back.
if vim.fn.executable("ty") == 1 then
	vim.lsp.config("ty", {
		cmd = { "ty", "server" },
		filetypes = { "python" },
		root_markers = { "ty.toml", "pyproject.toml", ".git" },
	})
	vim.lsp.enable("ty")
	vim.diagnostic.enable(false) -- no error squiggles, only navigation
	vim.api.nvim_create_autocmd("LspAttach", {
		callback = function(ev)
			vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "Go to definition" })
		end,
	})
end

-- Briefly highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.hl.on_yank()
	end,
})

-- Publish the open file's folder as the terminal title. tmux reads it so that
-- prefix + K can open a second nvim beside this one in the same folder.
vim.o.title = true
vim.o.titlelen = 0 -- never shorten it
vim.o.titlestring = "%{expand('%:p:h')}"
