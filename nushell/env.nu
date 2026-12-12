use std/util "path add"

# ---------------------
# Env variables
# ---------------------
$env.EDITOR = default "nvim"
$env.VISUAL = default "nvim"
$env.SHELL = $nu.current-exe

$env.CARGO_HOME = $env.CARGO_HOME? | default $"($env.HOME)/.cargo"
$env.CARGO_TARGET_DIR = $"($env.HOME)/.cargo-target/"

if ("~/sgoinfre" | path exists) {
    $env.XDG_CACHE_HOME = $"($env.HOME)/sgoinfre/.cache"
}

$env.XDG_CONFIG_HOME = $env.XDG_CONFIG_HOME? | default ($nu.default-config-dir | path dirname)

# ---------------------
# PATH env var
# ---------------------
let paths: list<string> = [
    $"($env.HOME)/.local/bin"
    $"($env.HOME )/.fzf/bin"
    $"($env.HOME )/.nvim/bin"
    $"($env.HOME )/go/bin"
    $"($env.HOME )/.opencode/bin"
    $"($env.CARGO_HOME)/bin"
    "/usr/local/bin"
    "/usr/local/sbin"
    "/opt/homebrew/bin"
]

for path in $paths {
    if ($path | path exists) {
        path add $path
    }
}

# ---------------------
# Symlinks
# ---------------------
def setup-symlink [
    target: path, # the path to link to
    path: path # the symlink to create
] {
    let path = $path | str trim --right --char '/' | path expand --no-symlink
    let target = $target | str trim --right --char '/' | path expand

    if ($path | path type) == 'symlink' { return }

    if ($path | path exists) {
        print --stderr $"warning: `($path)` already exists and is not a symlink, skipping"
        return
    }

    mkdir $target
    mkdir ($path | path dirname)
    ^ln -s $target $path
}

# list of (.0) symlink paths, (.1) directory to link to and (.2) base directory that must exist
let symlinks: list<list<string>> = [
    [$env.CARGO_TARGET_DIR, ~/goinfre/.cargo-target, ~/goinfre]
    [~/.cargo/registry/cache, ~/goinfre/.cargo-cache/registry, ~/goinfre]
    [~/.cargo/registry/src, ~/sgoinfre/.cargo-src, ~/sgoinfre]
]

for paths in $symlinks {
    if ($paths.2 | path exists) {
        try {
            setup-symlink $paths.1 $paths.0
        } catch { |e|
            print --stderr $"warning: could not link `($paths.0)` -> `($paths.1)`: ($e.msg)"
        }
    }
}

# ---------------------
# Zoxide
# ---------------------
let zoxide_path = "~/.zoxide.nu" | path expand
let missing = not ($zoxide_path | path exists)
let empty = not $missing and (ls $zoxide_path).0.size == 0B
if ($missing or $empty) and (which zoxide | is-not-empty) {
    ^zoxide init nushell | save --force $zoxide_path
} else if $missing {
    "" | save $zoxide_path
}

# ---------------------
# Carapace
# ---------------------
let carapace_path = $"($nu.cache-dir)/carapace.nu"
# Fish 4's `$fish_complete_path` is set as a real Fish array in `carapace/bridge/fish/config.fish`
$env.CARAPACE_BRIDGES = 'fish'
mkdir $nu.cache-dir
let missing = not ($carapace_path | path exists)
let empty = not $missing and (ls $carapace_path).0.size == 0B
if ($missing or $empty) and (which carapace | is-not-empty) {
    ^carapace _carapace nushell | save $carapace_path --force
} else if $missing {
    "" | save $carapace_path
}

# ---------------------
# Generated completions
# ---------------------
const completions_mod = (path self . | path join custom completions.nu)
use $completions_mod refresh-completions
let completions_path = $"($nu.cache-dir)/completions.nu"
let missing = not ($completions_path | path exists)
let empty = not $missing and (ls $completions_path).0.size == 0B
if ($missing or $empty) and (scope commands | any { $in.name == "generate completions" }) {
    refresh-completions --quiet
} else if $missing {
    "" | save $completions_path
}

# ---------------------
# Starship
# ---------------------
const starship_path = $"($nu.data-dir)/vendor/autoload/starship.nu"
mkdir ($starship_path | path dirname)
let missing = not ($starship_path | path exists)
let empty = not $missing and (ls $starship_path).0.size == 0B
if ($missing or $empty) and (which starship | is-not-empty) {
    ^starship init nu | save -f $starship_path
} else if $missing {
    "" | save $starship_path
}

# ---------------------
# esp32
# ---------------------
let esp_root = $"($env.HOME)/.rustup/toolchains/esp"
let esp_clang = glob $"($esp_root)/xtensa-esp32-elf-clang/*/esp-clang/lib" | sort | last 1
if ($esp_clang | is-not-empty) {
    $env.LIBCLANG_PATH = $esp_clang.0
}
let esp_bin = glob $"($esp_root)/xtensa-esp-elf/*/xtensa-esp-elf/bin" | sort | last 1
if ($esp_bin | is-not-empty) {
    path add $esp_bin.0
}

# App CLIs (Ghostty, Alacritty, Zed)
for app_bin in [
    "/Applications/Ghostty.app/Contents/MacOS"
    "/Applications/Alacritty.app/Contents/MacOS"
    "/Applications/Zed.app/Contents/MacOS"
] {
    if ($app_bin | path exists) {
        path add $app_bin
    }
}
