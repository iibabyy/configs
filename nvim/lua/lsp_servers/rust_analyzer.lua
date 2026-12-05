return {
    "rust_analyzer",
    opts = {
        settings = {
            ["rust-analyzer"] = {
                check = { command = "clippy" },
                diagnostics = { enable = true },
            },
        },
    },
}
