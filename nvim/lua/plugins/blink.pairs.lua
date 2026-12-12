return {
	"saghen/blink.pairs",
	dependencies = "saghen/blink.lib",
	version = "*",
	build = function()
		require("blink.pairs").download():pwait(60000)
	end,

	---@module 'blink.pairs'
	opts = function()
		local default_pairs = require("blink.pairs.config.mappings").pairs[1]
		local quote_pairs = {}
		for _, quote in ipairs({ "'", '"', "`" }) do
			local rules = vim.deepcopy(default_pairs[quote])
			for _, rule in ipairs(rules) do
				rule.enter = true
			end
			quote_pairs[quote] = rules
		end

		---@type blink.pairs.Config
		return {
			mappings = {
				enabled = true,
				cmdline = true,
				pairs = quote_pairs,
			},
			highlights = {
				enabled = true,
				groups = {},
			},
		}
	end,
}
