-- From a floating window, `wincmd hjkl` always jumps into the tiled layout behind it,
-- which zellij-nav takes as "moved inside nvim", so go straight to zellij instead.
local function nav(dir, action)
	return function()
		if vim.env.ZELLIJ and vim.api.nvim_win_get_config(0).relative ~= "" then
			vim.fn.system({ "zellij", "action", action, dir })
		else
			require("zellij-nav")[action == "move-focus-or-tab" and dir .. "_tab" or dir]()
		end
	end
end

local modes = { "n", "i", "x", "s", "t" }

return {
	"swaits/zellij-nav.nvim",
	lazy = false,
	keys = {
		{ "<M-h>", nav("left", "move-focus-or-tab"), mode = modes, desc = "Move to left split/pane" },
		{ "<M-j>", nav("down", "move-focus"), mode = modes, desc = "Move to below split/pane" },
		{ "<M-k>", nav("up", "move-focus"), mode = modes, desc = "Move to above split/pane" },
		{ "<M-l>", nav("right", "move-focus-or-tab"), mode = modes, desc = "Move to right split/pane" },
	},
	opts = {},
}
