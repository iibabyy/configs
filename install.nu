#!/usr/bin/env nu

const script_dir = path self .

# Link `link` -> `target`. Never deletes anything.
def link [target: path, link: path] {
    let link = $link | path expand --no-symlink

    if ($link | path type) == 'symlink' {
        if (($link | path expand) == ($target | path expand)) {
            print $"ok       ($link) -> ($target)"
        } else {
            print --stderr $"warning: `($link)` is a symlink to somewhere else, skipping"
        }
        return
    }

    if ($link | path exists) {
        print --stderr $"warning: `($link)` already exists and is not a symlink, skipping"
        return
    }

    mkdir ($link | path dirname)
    ^ln -s $target $link
    print $"linked   ($link) -> ($target)"
}

def write-launch-agent [root: string] {
    let agents = $"($env.HOME)/Library/LaunchAgents"
    let plist = $"($agents)/setenv.XDG_CONFIG_HOME.plist"
    let xml_root = $root | str replace --all '&' '&amp;' | str replace --all '<' '&lt;' | str replace --all '>' '&gt;'
    let content = $'<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>setenv.XDG_CONFIG_HOME</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/launchctl</string>
        <string>setenv</string>
        <string>XDG_CONFIG_HOME</string>
        <string>($xml_root)</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
</dict>
</plist>
'
    mkdir $agents
    if ($plist | path exists) and (open --raw $plist) == $content {
        print $"ok       ($plist)"
    } else {
        $content | save --force $plist
        print $"wrote    ($plist)"
    }
}

def font-installed [] {
    if $nu.os-info.name == 'macos' {
        let dirs = [$"($env.HOME)/Library/Fonts" "/Library/Fonts"] | where { $in | path exists }
        $dirs | any { |d| (glob $"($d)/JetBrainsMono*Nerd*" | is-not-empty) }
    } else if (which fc-list | is-not-empty) {
        (^fc-list | complete | get stdout | str contains --ignore-case "JetBrainsMono Nerd")
    } else {
        true
    }
}

def report-dependencies [] {
    let required = [nu git zellij nvim]
    let optional = [starship carapace zoxide eza lazygit lazydocker btop htop make cc tree-sitter npm nufmt pueue cargo rustup]
    let clipboard = if $nu.os-info.name == 'linux' {
        if (which xclip wl-copy | is-empty) { ["xclip|wl-copy"] } else { [] }
    } else { [] }

    let missing = (
        ($required | where { which $in | is-empty } | each { {tool: $in, kind: required} })
        ++ ($optional | where { which $in | is-empty } | each { {tool: $in, kind: optional} })
        ++ ($clipboard | each { {tool: $in, kind: optional} })
        ++ (if (font-installed) { [] } else { [{tool: "JetBrainsMono Nerd Font", kind: font}] })
    )

    if ($missing | is-empty) {
        print "All dependencies found."
    } else {
        print --stderr "Missing dependencies:"
        print --stderr ($missing | table --index false)
    }
}

def main [
    --no-launchctl # macOS: don't run `launchctl setenv` right now
] {
    let root = $script_dir | path expand
    let home = $env.HOME | path expand
    let os = $nu.os-info.name

    let expected = match $os {
        'macos' => $"($home)/Library/Application Support"
        'linux' => ($env.XDG_CONFIG_HOME? | default $"($home)/.config" | path expand)
        _ => (error make --unspanned { msg: $"unsupported OS: ($os)" })
    }

    if $root != ($expected | path expand) {
        error make --unspanned {
            msg: $"This repo is checked out in `($root)` but must live in `($expected)`. See the Install section of the Readme."
        }
    }

    match $os {
        'macos' => {
            write-launch-agent $root
            if not $no_launchctl {
                let res = ^/bin/launchctl setenv XDG_CONFIG_HOME $root | complete
                if $res.exit_code != 0 {
                    print --stderr $"warning: launchctl setenv failed: ($res.stderr | str trim)"
                } else {
                    print $"set      XDG_CONFIG_HOME=($root) via launchctl"
                }
            }
            link $"($root)/zellij" $"($home)/.config/zellij"
        }
        'linux' => {
            link $"($root)/com.mitchellh.ghostty" $"($home)/.config/ghostty"
        }
    }

    report-dependencies

    print ""
    print "Next step (install nvim plugins from lazy-lock.json):"
    print '  nvim --headless "+Lazy! restore" +qa'
}
