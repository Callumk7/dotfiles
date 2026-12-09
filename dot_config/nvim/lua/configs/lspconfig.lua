local pnpm_root = vim.fn.system("pnpm root -g"):gsub("\n", "")
local vue_typescript_plugin_path = vim.fs.normalize(pnpm_root .. "/../.pnpm/node_modules")

-- servers with default config
local servers = {
	"html",
	"cssls",
	"bashls",
	"astro",
	"eslint",
	"jsonls",
	"gopls",
	"gleam",
	"pyright",
	"svelte",
	"markdown_oxide",
	"taplo",
	"ruby_lsp",
	"rust_analyzer",
	"jdtls",
}
vim.lsp.enable(servers)

-- typescript
-- TypeScript 7 (native) ships no tsserver.js, so ts_ls can't use it; those
-- projects get the `tsc` server (`tsc --lsp`) instead. ts_ls stays for TS <=6,
-- which is also what Vue needs until vue language server v4 + TS 7.1 land.

-- Major version of the TypeScript installed for `root`, looking in node_modules
-- from `root` upward (so a monorepo's hoisted copy is found). nil if none.
local function workspace_ts_major(root)
	local dir = root
	while dir do
		local pkg = dir .. "/node_modules/typescript/package.json"
		if vim.uv.fs_stat(pkg) then
			local ok, data = pcall(function()
				return vim.json.decode(table.concat(vim.fn.readfile(pkg), "\n"))
			end)
			local v = ok and type(data.version) == "string" and vim.version.parse(data.version)
			return v and v.major or nil
		end
		local parent = vim.fs.dirname(dir)
		if parent == dir then
			return nil
		end
		dir = parent
	end
end

vim.lsp.config("ts_ls", {
	init_options = {
		plugins = {
			{
				name = "@vue/typescript-plugin",
				location = vue_typescript_plugin_path,
				languages = { "vue" },
				configNamespace = "typescript",
			},
		},
	},
	-- Only attach where the project's TypeScript is <=6; TS 7 projects get `tsc`.
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, { "package.json" })
		if not root then
			return
		end
		local major = workspace_ts_major(root)
		if major and major >= 7 then
			return
		end
		on_dir(root)
	end,
	filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" },
})

-- tailwindcss
vim.lsp.config("tailwindcss", {
	root_markers = { "package.json", "mix.exs", ".git" },
	filetypes = {
		"html",
		"heex",
		"eelixir",
		"css",
		"scss",
		"javascript",
		"typescript",
		"vue",
		"svelte",
		"javascriptreact",
		"typescriptreact",
	},
	settings = {
		tailwindCSS = {
			lint = {
				cssConflict = "ignore",
			},
			experimental = {
				classRegex = {
					{ "cva\\(([^)]*)\\)", "[\"'`]([^\"'`]*).*?[\"'`]" },
					{ "tv\\(([^)]*)\\)", "[\"'`]([^\"'`]*).*?[\"'`]" },
				},
			},
			includeLanguages = { heex = "html", eelixir = "html" },
		},
	},
	on_attach = function(_, bufnr)
		vim.lsp.document_color.enable(false, { bufnr = bufnr })
	end,
})

-- biome
vim.lsp.config("biome", {
	root_markers = { "biome.json" },
	workspace_required = true,
})

-- deno (should only trigger with deno root file)
vim.lsp.config("denols", {
	root_markers = { "deno.json" },
	workspace_required = true,
	cmd_env = { NO_COLOR = false },
})

-- omnisharp
vim.lsp.config("omnisharp", {
	cmd = { "dotnet", vim.fn.stdpath "data" .. "/mason/packages/omnisharp/libexec/OmniSharp.dll" },
	settings = {
		FormattingOptions = {
			EnableEditorConfigSupport = true,
			OrganizeImports = true,
		},
		RoslynExtensionsOptions = {
			EnableAnalyzersSupport = true,
			EnableImportCompletion = true,
		},
	},
})

-- elixir
vim.lsp.config("elixirls", {
	cmd = { vim.fn.stdpath "data" .. "/mason/packages/elixir-ls/language_server.sh" },
})

-- enable all custom servers
vim.lsp.enable { "ts_ls", "tsc", "vue_ls", "tailwindcss", "biome", "denols", "omnisharp", "elixirls" }

-- Deno has some stupid semantic token highlighting built into
-- the LSP, so we need to lower the priority of that
vim.highlight.priorities.semantic_tokens = 95

-- Come write OCaml with me
vim.lsp.config["ocamllsp"] = {
	cmd = { "ocamllsp" },
	filetypes = {
		"ocaml",
		"ocaml.interface",
		"ocaml.menhir",
		"ocaml.ocamllex",
		"dune",
		"reason",
	},
	root_markers = {
		{ "dune-project", "dune-workspace" },
		{ "*.opam", "esy.json", "package.json" },
		".git",
	},
	settings = {},
}

vim.lsp.enable "ocamllsp"
