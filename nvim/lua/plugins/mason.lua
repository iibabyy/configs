return {
  "mason-org/mason.nvim",
  opts = {},
  build = ":MasonUpdate",

  cmd = {
    "Mason",
    "MasonUpdate",
    "MasonInstall",
    "MasonUninstall",
    "MasonUninstallAll",
    "MasonLog",
  },

  keys = {
    { "<leader>m", "<cmd>Mason<cr>", desc = "Open Mason" },
  },
}
