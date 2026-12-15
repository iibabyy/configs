# ---------------------
# Nushell config
# use `config nu --doc` to see all available config options
# ---------------------
$env.config = ($env.config | merge deep {
	# Deactivate the banner when Nushell start
    show_banner: false,

    # Default editor (change this to your preferred editor, e.g. "nano", "code", "emacs")
    buffer_editor: "nvim",

    # use_kitty_protocol (bool): Enable the Kitty keyboard enhancement protocol.
    use_kitty_protocol: true,

    completions: {
        # completions.cache_size (int): How many Tab-completion prefixes to remember.
        cache_size: 500
    },

    # highlight_resolved_externals (bool): Style confirmed external commands differently.
    highlight_resolved_externals: true,

    history: {
        # history.file_format (string): The format used for the command history file.
        file_format: sqlite,

        # history.max_size (int): Maximum number of entries allowed in the history.
        max_size: 5_000,
    },
})

# ---------------------
# Generated completions
# ---------------------
# Fallback externs for CLIs unsupported by Carapace (loaded before aliases, e.g. `gd`)
source $"($nu.cache-dir)/completions.nu"

# ---------------------
# Carapace
# ---------------------
source $"($nu.cache-dir)/carapace.nu"

# Strip leading '^' (e.g. `^open`, `alias eza = ^eza --icons`) before invoking carapace
if $env.config.completions.external.completer? != null {
    $env.config.completions.external.completer = {|place|
        # backwards compatible workaround for positional completer input, see nushell #18791
        let spans = if ($place | describe) =~ "record" { $place.command } else { $place }

        if ($spans | length) <= 1 {
            null
        } else {
            let expanded_alias = scope aliases | where name == $spans.0 | $in.0?.expansion?
            let cmd = (if $expanded_alias != null {
                $expanded_alias | split row " " | first
            } else {
                $spans.0
            } | str trim --left --char '^')
            let cmd = (if $cmd =~ '^python3\.\d+$' { 'python3' } else { $cmd })
            let spans = $spans | skip 1 | prepend $cmd

            with-env { CARAPACE_SHELL: 'nushell' } {
                carapace $spans.0 nushell ...$spans | from json
            }
        }
    }
}

# ---------------------
# Custom exports
# ---------------------
use custom *

# ---------------------
# Zoxide
# ---------------------
source "~/.zoxide.nu"

# Auto-attach to zellij in Ghostty
if ($env.ZELLIJ? == null) and ($env.TERM_PROGRAM? == "ghostty") {
    zellij attach --create main
}
