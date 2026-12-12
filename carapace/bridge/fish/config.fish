# Fish 4 embeds its default config.fish in the binary, so `fish --no-config`
# (used by carapace-bridge) leaves `$fish_complete_path` empty.
# Populate it here so carapace can discover and evaluate fish completions.
set -gx fish_complete_path \
    "$HOME/Library/Application Support/fish/completions" \
    "$HOME/.config/fish/completions" \
    "/opt/homebrew/etc/fish/completions" \
    "$HOME/.local/share/fish/vendor_completions.d" \
    "/usr/local/share/fish/vendor_completions.d" \
    "/usr/share/fish/vendor_completions.d" \
    "/Applications/Alacritty.app/Contents/Resources/completions" \
    "/Applications/Ghostty.app/Contents/Resources/fish/vendor_completions.d" \
    "/opt/homebrew/share/fish/vendor_completions.d" \
    "$HOME/.cache/fish/generated_completions"
