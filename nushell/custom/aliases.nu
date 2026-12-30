export alias res = exec nu
export alias c = clear

export alias v = nvim .
export alias vi = nvim
export alias vu = nvim $nu.default-config-dir # ~/.config/nushell
export alias vn = nvim ($env.XDG_CONFIG_HOME | default ~/.config | path join nvim)

export def vc --env []: nothing -> nothing {
    cd ($env.XDG_CONFIG_HOME | default ~/.config)
    nvim .
}

export alias ze = zellij
export alias zm = zellij attach --create main
export alias zk = zellij kill-all-sessions --yes

export alias l = ls
export alias la = ls -la

export alias gg = lazygit
export alias gd = lazydocker

export alias agy = agy --dangerously-skip-permissions
export alias devin = devin --permission-mode dangerous
export alias codex = codex --dangerously-bypass-approvals-and-sandbox
export alias cx = codex

export alias eza = ^eza --icons
export alias x = eza

# Git Aliases
export alias g = git
export alias ga = git add
export alias gc = git commit '-m'
export alias gcl = git clone
export alias gp = git push
export alias gpl = git pull
export alias gst = git status
export alias gsw = git switch

# Cargo Aliases
export alias cr = cargo run
export alias cb = cargo build
export alias cmod = cargo modules structure
export alias ct = cargo nextest run
export alias cw = cargo watch '-q' '-c' '-x'
