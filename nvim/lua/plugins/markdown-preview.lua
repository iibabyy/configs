return {
	"iamcco/markdown-preview.nvim",
	cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
	ft = { "markdown" },
	build = "npm --prefix app install --no-package-lock",
	keys = {
		{ "<leader>Mp", "<cmd>MarkdownPreviewToggle<CR>", ft = "markdown", desc = "[M]arkdown browser [P]review toggle" },
	},
}
