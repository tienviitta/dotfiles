# ~/.zshrc — Oh My Zsh + Powerlevel10k
# Managed in ~/dotfiles (stow package: zsh). Edit there, not via the symlink target.

# Powerlevel10k instant prompt. Keep near the top; anything that needs console
# input (password prompts, y/n questions) must go above this block.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

#######################################################
# PATH
#######################################################
typeset -U path PATH            # no duplicates
path=("$HOME/.local/bin" "$HOME/bin" $path)
[[ -d $HOME/.cargo/bin ]] && path+=("$HOME/.cargo/bin")
export PATH

#######################################################
# Oh My Zsh
#######################################################
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
zstyle ':omz:update' mode reminder   # tell me about updates, don't auto-run them
DISABLE_AUTO_TITLE="false"
COMPLETION_WAITING_DOTS="true"

# fzf-tab must load after compinit but before plugins that wrap widgets
# (autosuggestions, syntax-highlighting). OMZ runs compinit before plugins,
# so listing order here is enough. zsh-syntax-highlighting must be last.
plugins=(
  git
  sudo                    # Esc Esc: prefix the last command with sudo
  fzf                     # Ctrl-T files, Ctrl-R history, Alt-C dirs (uses `fzf --zsh`)
  podman
  command-not-found
  fzf-tab
  zsh-autosuggestions
  zsh-syntax-highlighting
)

[[ -r $ZSH/oh-my-zsh.sh ]] && source "$ZSH/oh-my-zsh.sh"

#######################################################
# Prompt (run `p10k configure` to regenerate ~/.p10k.zsh)
#######################################################
[[ -r ~/.p10k.zsh ]] && source ~/.p10k.zsh

#######################################################
# Options
#######################################################
setopt autocd               # type a folder name to cd into it
setopt interactivecomments  # allow # comments on the command line
setopt magicequalsubst      # expand ~ in foo=~/bar
setopt nonomatch            # pass unmatched globs through instead of erroring
setopt notify               # report background job status immediately
setopt numericglobsort      # file2 before file10

#######################################################
# History
#######################################################
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=$HISTSIZE
setopt appendhistory sharehistory
setopt hist_ignore_space hist_ignore_all_dups hist_save_no_dups hist_find_no_dups

#######################################################
# Keybindings (emacs mode)
#######################################################
bindkey -e
bindkey '^[[A' history-beginning-search-backward   # Up: search history by prefix
bindkey '^[[B' history-beginning-search-forward    # Down
bindkey '^[[1;5C' forward-word                     # Ctrl-Right
bindkey '^[[1;5D' backward-word                    # Ctrl-Left

#######################################################
# Environment
#######################################################
export EDITOR="zed --wait"
export VISUAL="$EDITOR"
export SUDO_EDITOR=nano          # sudoedit can't wait on a GUI editor reliably

if (( $+commands[bat] )); then
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
  export MANROFFOPT="-c"
  export BAT_THEME="TwoDark"
fi

# fzf: fd as the file source, Tokyo Night colours
if (( $+commands[fd] )); then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi
export FZF_DEFAULT_OPTS="--info=inline-right --layout=reverse --border=rounded \
  --color=border:#27a1b9,fg:#c0caf5,gutter:#16161e,header:#ff9e64 \
  --color=hl+:#2ac3de,hl:#2ac3de,info:#545c7e,marker:#ff007c,pointer:#ff007c \
  --color=prompt:#2ac3de,query:#c0caf5:regular,scrollbar:#27a1b9 \
  --color=separator:#ff9e64,spinner:#ff007c"
export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :500 {}'"
export FZF_ALT_C_OPTS="--preview 'ls -la --color=always {}'"

#######################################################
# Completion styling (fzf-tab)
#######################################################
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no                    # let fzf-tab handle the menu
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls -1 --color=always $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls -1 --color=always $realpath'
zstyle ':fzf-tab:*' switch-group '<' '>'

#######################################################
# Aliases and functions
#######################################################
[[ -r ~/.config/zsh/aliases.zsh ]] && source ~/.config/zsh/aliases.zsh
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local   # machine-specific, not in the repo

#######################################################
# zoxide: keep last. z/zi, and `cd`/`cdi` jump too.
# The first init skips its hook so folders aren't counted twice.
#######################################################
if (( $+commands[zoxide] )); then
  [[ -n $CLAUDECODE ]] && export _ZO_DOCTOR=0   # Claude Code's shell snapshot drops hooks; skip the false warning
  eval "$(zoxide init zsh --hook none)"
  eval "$(zoxide init --cmd cd zsh)"
fi
