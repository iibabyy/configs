return {
	"swaits/zellij-nav.nvim",
	lazy = false,
	keys = {
		{ "<M-h>", "<cmd>ZellijNavigateLeftTab<cr>", desc = "Move to left split/pane" },
		{ "<M-j>", "<cmd>ZellijNavigateDown<cr>", desc = "Move to below split/pane" },
		{ "<M-k>", "<cmd>ZellijNavigateUp<cr>", desc = "Move to above split/pane" },
		{ "<M-l>", "<cmd>ZellijNavigateRightTab<cr>", desc = "Move to right split/pane" },
	},
	opts = {},
}
