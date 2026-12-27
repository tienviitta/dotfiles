# Aliases and small functions, sourced from ~/.zshrc

# Navigation / basics
alias c='clear'
alias ..='cd ..'
alias ...='cd ../..'
alias u='cd ..'              # from my old Oh My Bash setup
alias lo='exit'              # from my old Oh My Bash setup
alias lst='ls -lta'          # from my old Oh My Bash setup
alias ll='ls -lAh --group-directories-first --color=auto'
alias mkdir='mkdir -pv'
alias grep='grep --color=auto'

# Modern tools
(( $+commands[bat] ))     && alias cat='bat --paging=never'
(( $+commands[lazygit] )) && alias lg='lazygit'
(( $+commands[fzf] ))     && alias fzfp='fzf --preview "bat --style=numbers --color=always --line-range :500 {}"'
(( $+commands[zed] ))     && alias e='zed'

# Network
alias iplocal='ip -br -c a'
alias ipexternal='curl -s ifconfig.me && echo'

# Allow / block suspend (doesn't sleep by itself; for that: systemctl suspend)
alias sleep-on='sudo systemctl unmask sleep.target suspend.target'
alias sleep-off='sudo systemctl mask sleep.target suspend.target'

# Create a folder and cd into it
mkdirg() { mkdir -p -- "$1" && cd -- "$1"; }

# Fuzzy-pick a file (with preview) and open it in Zed
zf() {
  local f
  f=$(fzf --preview 'bat --style=numbers --color=always --line-range :500 {}' --query="$*") && zed "$f"
}

# Ripgrep, then fuzzy-pick a match and open Zed at that line
rgz() {
  local hit
  hit=$(rg --line-number --no-heading --color=always --smart-case "$@" |
        fzf --ansi --delimiter : \
            --preview 'bat --color=always --highlight-line {2} {1}' \
            --preview-window '+{2}-/2') || return
  zed "$(cut -d: -f1,2 <<<"$hit")"
}
