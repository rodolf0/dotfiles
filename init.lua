--
-- General config ----------------------------------------------
--
vim.g.have_nerd_font = true
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.opt.mouse = "a"
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.timeoutlen = 300 -- faster which-key popup
vim.opt.updatetime = 250 -- CursorHold delay (LSP highlight)
vim.opt.undofile = true
-- Sync clipboard after UiEnter for faster startup
vim.schedule(function()
	vim.opt.clipboard = "unnamedplus"
end)

--
-- Display -----------------------------------------------------
--
vim.opt.showmatch = true
vim.opt.signcolumn = "yes"
vim.opt.scrolloff = 8
vim.opt.breakindent = true
vim.opt.showbreak = "↪ "
vim.opt.wrap = false
vim.opt.cursorline = false
vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.list = false
vim.opt.listchars = "eol:¬,tab:▸ ,trail:•,extends:❯,precedes:❮"
local list_augroup = vim.api.nvim_create_augroup("insert-list-toggle", { clear = true })
vim.api.nvim_create_autocmd("InsertEnter", {
	group = list_augroup,
	callback = function()
		vim.opt_local.list = true
	end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
	group = list_augroup,
	callback = function()
		vim.opt_local.list = false
	end,
})
vim.opt.winborder = "rounded"

--
-- Key maps ----------------------------------------------------
--
-- Clear highlights on search when pressing <Esc> in normal mode
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
-- Easier exit for terminal mode (May not work in tmux)
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
vim.keymap.set("t", "<C-g>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
-- Keybinds to make split navigation easier.
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })
vim.keymap.set("n", "<M-h>", "<C-w>5<", { desc = "Decrease window width" })
vim.keymap.set("n", "<M-l>", "<C-w>5>", { desc = "Increase window width" })
vim.keymap.set("n", "<M-j>", "<C-w>3-", { desc = "Decrease window height" })
vim.keymap.set("n", "<M-k>", "<C-w>3+", { desc = "Increase window height" })
vim.keymap.set("n", "j", "gj") -- Easier move on wrapped lines
vim.keymap.set("n", "k", "gk")
vim.keymap.set("n", "'", "`") -- remember column position on marks
vim.keymap.set("n", "<leader>q", function()
	vim.diagnostic.open_float({
		scope = "cursor",
		focusable = false,
		close_events = { "CursorMoved", "InsertCharPre", "BufLeave", "WinClosed" },
	})
end, {
	desc = "Open diagnostic float",
})

--
-- Search config -----------------------------------------------
--
vim.opt.ignorecase = true -- case-insensitive search (unless \C), or smart
vim.opt.smartcase = true
vim.opt.inccommand = "split" -- Preview substitutions live, as you type!

--
-- LSP ---------------------------------------------------------
--
local highlight_augroup = vim.api.nvim_create_augroup("lsp-highlight", { clear = true })
vim.api.nvim_create_autocmd("LspDetach", {
	group = vim.api.nvim_create_augroup("lsp-detach", { clear = true }),
	callback = function(event)
		vim.lsp.buf.clear_references()
		vim.api.nvim_clear_autocmds({
			group = highlight_augroup,
			buffer = event.buf,
		})
	end,
})

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
	callback = function(event)
		local map = function(keys, func, desc, mode)
			mode = mode or "n"
			vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
		end
		map("gd", require("telescope.builtin").lsp_definitions, "[G]oto [D]efinition")
		map("gr", require("telescope.builtin").lsp_references, "[G]oto [R]eferences")
		map("gI", require("telescope.builtin").lsp_implementations, "[G]oto [I]mplementation")
		map("<leader>D", require("telescope.builtin").lsp_type_definitions, "Type [D]efinition")
		map("<leader>ds", require("telescope.builtin").lsp_document_symbols, "[D]ocument [S]ymbols")
		map("<leader>ws", require("telescope.builtin").lsp_dynamic_workspace_symbols, "[W]orkspace [S]ymbols")
		map("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
		map("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction", { "n", "x" })
		map("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")

		local client = vim.lsp.get_client_by_id(event.data.client_id)
		if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
			vim.api.nvim_clear_autocmds({ group = highlight_augroup, buffer = event.buf })
			vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
				buffer = event.buf,
				group = highlight_augroup,
				callback = vim.lsp.buf.document_highlight,
			})
			vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
				buffer = event.buf,
				group = highlight_augroup,
				callback = vim.lsp.buf.clear_references,
			})
		end

		if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
			map("<leader>th", function()
				vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }))
			end, "[T]oggle Inlay [H]ints")
		end
	end,
})

--
-- Plugins -----------------------------------------------------
--

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		error("Error cloning lazy.nvim:\n" .. out)
	end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	checker = { enabled = true, notify = false },
	spec = {
		-- UI & theme
		{
			"catppuccin/nvim",
			name = "catppuccin",
			priority = 1000,
			opts = {
				flavour = "mocha",
				custom_highlights = function(colors)
					return {
						WinSeparator = { fg = colors.overlay0 },
					}
				end,
			},
			config = function(_, opts)
				require("catppuccin").setup(opts)
				vim.cmd.colorscheme("catppuccin-mocha")
			end,
		},
		{ "j-hui/fidget.nvim", event = "LspAttach", opts = {} },
		{
			"folke/which-key.nvim",
			event = "VeryLazy",
			opts = {
				icons = {
					mappings = vim.g.have_nerd_font,
					keys = {},
				},
				spec = {
					{ "<leader>c", group = "[C]ode", mode = { "n", "x" } },
					{ "<leader>d", group = "[D]ocument" },
					{ "<leader>r", group = "[R]ename" },
					{ "<leader>s", group = "[S]earch" },
					{ "<leader>w", group = "[W]orkspace" },
					{ "<leader>t", group = "[T]oggle" },
					{ "<leader>v", group = "[V]CS" },
				},
			},
		},
		{
			"folke/todo-comments.nvim",
			event = "VeryLazy",
			dependencies = { "nvim-lua/plenary.nvim" },
			opts = { signs = false },
		},
		{
			"MeanderingProgrammer/render-markdown.nvim",
			ft = { "markdown" },
			dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
			opts = {},
		},

		-- Navigation
		{
			"nvim-telescope/telescope.nvim",
			event = "VeryLazy",
			dependencies = {
				"nvim-lua/plenary.nvim",
				{
					"nvim-telescope/telescope-fzf-native.nvim",
					build = "make",
					cond = function()
						return vim.fn.executable("make") == 1
					end,
				},
				{ "nvim-telescope/telescope-ui-select.nvim" },
				{ "nvim-tree/nvim-web-devicons", enabled = vim.g.have_nerd_font },
			},
			config = function()
				require("telescope").setup({
					defaults = {
						path_display = { "truncate" },
					},
					extensions = {
						["ui-select"] = {
							require("telescope.themes").get_dropdown(),
						},
					},
				})
				pcall(require("telescope").load_extension, "fzf")
				pcall(require("telescope").load_extension, "ui-select")

				local builtin = require("telescope.builtin")
				vim.keymap.set("n", "<leader>sh", builtin.help_tags, { desc = "[S]earch [H]elp" })
				vim.keymap.set("n", "<leader>sk", builtin.keymaps, { desc = "[S]earch [K]eymaps" })
				vim.keymap.set("n", "<leader>sf", builtin.find_files, { desc = "[S]earch [F]iles" })
				vim.keymap.set("n", "<leader>ss", builtin.builtin, { desc = "[S]earch [S]elect Telescope" })
				vim.keymap.set("n", "<leader>sw", builtin.grep_string, { desc = "[S]earch current [W]ord" })
				vim.keymap.set("n", "<leader>sg", builtin.live_grep, { desc = "[S]earch by [G]rep" })
				vim.keymap.set("n", "<leader>sd", builtin.diagnostics, { desc = "[S]earch [D]iagnostics" })
				vim.keymap.set("n", "<leader>sr", builtin.resume, { desc = "[S]earch [R]esume" })
				vim.keymap.set("n", "<leader>s.", builtin.oldfiles, { desc = "[S]earch Recent Files" })
				vim.keymap.set("n", "<leader><leader>", function()
					builtin.buffers({ sort_mru = true, ignore_current_buffer = true })
				end, { desc = "[ ] Find existing buffers" })
				vim.keymap.set("n", "<leader>/", function()
					builtin.current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
						winblend = 10,
						previewer = false,
					}))
				end, { desc = "[/] Fuzzily search in current buffer" })
				vim.keymap.set("n", "<leader>s/", function()
					builtin.live_grep({
						grep_open_files = true,
						prompt_title = "Live Grep in Open Files",
					})
				end, { desc = "[S]earch [/] in Open Files" })
			end,
		},

		-- Editing & formatting
		{
			"stevearc/conform.nvim",
			event = { "BufWritePre" },
			cmd = { "ConformInfo" },
			keys = {
				{
					"<leader>f",
					function()
						require("conform").format({ async = true, lsp_format = "fallback" })
					end,
					mode = "",
					desc = "[F]ormat buffer",
				},
			},
			opts = {
				notify_on_error = false,
				format_on_save = {
					timeout_ms = 500,
					lsp_format = "fallback",
				},
				formatters_by_ft = {
					lua = { "stylua" },
				},
			},
		},

		-- Treesitter
		{
			"nvim-treesitter/nvim-treesitter",
			lazy = false,
			branch = "main",
			build = ":TSUpdate",
			config = function()
				local ts = require("nvim-treesitter")
				ts.setup({})
				if #vim.api.nvim_list_uis() > 0 then
					ts.install({
						"bash",
						"c",
						"cpp",
						"diff",
						"go",
						"html",
						"lua",
						"luadoc",
						"markdown",
						"markdown_inline",
						"python",
						"query",
						"rust",
						"vim",
						"vimdoc",
					})
				end
				vim.api.nvim_create_autocmd("FileType", {
					group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
					callback = function()
						pcall(vim.treesitter.start)
					end,
				})
			end,
		},
		{
			"nvim-treesitter/nvim-treesitter-context",
			event = { "BufReadPost", "BufNewFile" },
			opts = {
				max_lines = 5,
				min_window_height = 45,
			},
		},

		-- LSP & completion
		{
			"mason-org/mason-lspconfig.nvim",
			dependencies = {
				{ "mason-org/mason.nvim", opts = {} },
				"neovim/nvim-lspconfig",
				"hrsh7th/cmp-nvim-lsp",
				{
					"WhoIsSethDaniel/mason-tool-installer.nvim",
					opts = {
						ensure_installed = {
							"stylua",
						},
					},
				},
			},
			config = function()
				local capabilities = vim.lsp.protocol.make_client_capabilities()
				capabilities =
					vim.tbl_deep_extend("force", capabilities, require("cmp_nvim_lsp").default_capabilities())

				vim.lsp.config("*", { capabilities = capabilities })

				local servers = {
					clangd = {},
					gopls = {},
					pylsp = {},
					rust_analyzer = {},
					lua_ls = {
						settings = {
							Lua = {
								completion = {
									callSnippet = "Replace",
								},
							},
						},
					},
				}

				for server_name, server in pairs(servers) do
					vim.lsp.config(server_name, server)
				end

				require("mason-lspconfig").setup({
					ensure_installed = vim.tbl_keys(servers),
				})
			end,
		},
		{
			"hrsh7th/nvim-cmp",
			event = "InsertEnter",
			dependencies = {
				"hrsh7th/cmp-nvim-lsp",
				"hrsh7th/cmp-path",
				{ "windwp/nvim-autopairs", config = true },
			},
			config = function()
				local cmp = require("cmp")

				cmp.setup({
					snippet = {
						expand = function(args)
							vim.snippet.expand(args.body)
						end,
					},
					completion = { completeopt = "menu,menuone,noinsert" },
					mapping = cmp.mapping.preset.insert({
						["<C-n>"] = cmp.mapping.select_next_item(),
						["<C-p>"] = cmp.mapping.select_prev_item(),
						["<C-b>"] = cmp.mapping.scroll_docs(-4),
						["<C-f>"] = cmp.mapping.scroll_docs(4),
						["<C-y>"] = cmp.mapping.confirm({ select = true }),
						["<CR>"] = cmp.mapping.confirm({ select = false }),
						["<C-Space>"] = cmp.mapping.complete({}),
						["<C-l>"] = cmp.mapping(function(fallback)
							if vim.snippet.active({ direction = 1 }) then
								vim.snippet.jump(1)
							else
								fallback()
							end
						end, { "i", "s" }),
						["<S-Tab>"] = cmp.mapping(function(fallback)
							if vim.snippet.active({ direction = -1 }) then
								vim.snippet.jump(-1)
							else
								fallback()
							end
						end, { "i", "s" }),
					}),
					sources = {
						{ name = "nvim_lsp" },
						{ name = "path" },
					},
					window = { completion = { border = "rounded" }, documentation = { border = "rounded" } },
				})

				local ok, cmp_autopairs = pcall(require, "nvim-autopairs.completion.cmp")
				if ok then
					cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
				end
			end,
		},

		-- VCS
		{
			"mhinz/vim-signify",
			event = "VeryLazy",
			init = function()
				vim.g.signify_vcs_list = { "hg", "git" }
			end,
			keys = function()
				local function signify_run(cmd)
					local sy = vim.b.sy
					if sy and sy.updated_by and sy.updated_by ~= "" then
						vim.cmd(cmd)
						return
					end
					local buf = vim.api.nvim_get_current_buf()
					vim.api.nvim_create_autocmd("User", {
						pattern = "Signify",
						once = true,
						callback = function()
							if vim.api.nvim_get_current_buf() == buf then
								vim.cmd(cmd)
							end
						end,
					})
					vim.cmd(sy and "SignifyRefresh" or "SignifyEnable")
				end
				return {
					{ "<leader>vd", function() signify_run("SignifyDiff") end, desc = "[V]CS [D]iff" },
					{ "<leader>vp", function() signify_run("SignifyHunkDiff") end, desc = "[V]CS [P]review hunk" },
				}
			end,
		},
	},
})

-- vim: ts=2 sts=2 sw=2 et
