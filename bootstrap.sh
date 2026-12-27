#!/usr/bin/env bash
# tienviitta/dotfiles bootstrap: Ubuntu (26.04 LTS) dev environment in one command.
#
#   git clone git@github.com:tienviitta/dotfiles.git ~/dotfiles && ~/dotfiles/bootstrap.sh
#
# What it does, in order (safe to run again; it skips what's already done):
#   1. updates Ubuntu (apt full-upgrade; snaps update themselves in the background)
#   2. installs zsh ghostty fzf zoxide bat fd ripgrep tmux git lazygit podman stow
#   3. replaces the archive's old gh with GitHub's own apt repo
#   4. installs the Hack Nerd Font
#   5. backs up conflicting configs to ~/.dotfiles-backup/<date>/ and links the
#      configs with GNU Stow (packages: zsh ghostty tmux git lazygit zed)
#   6. installs Oh My Zsh + Powerlevel10k + zsh-autosuggestions,
#      zsh-syntax-highlighting, fzf-tab; and TPM + the tmux plugins
#   7. sets up SSH commit signing and registers the key on GitHub (asks first)
#   8. makes zsh your login shell; optionally Ghostty your default terminal
#   9. installs the udev rule that lets a Bluetooth mouse/keyboard wake the PC
#
# Options: --no-update (skip step 1)   --yes (accept defaults, no questions)
set -euo pipefail

DOTFILES_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PACKAGES=(zsh ghostty tmux git lazygit zed)          # stow packages in this repo
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y-%m-%d_%H%M%S)"
DO_UPDATE=1 ASSUME_YES=0

while (($#)); do
  case $1 in
    --no-update) DO_UPDATE=0 ;;
    --yes|-y)    ASSUME_YES=1 ;;
    -h|--help)   sed -n '2,19p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

# ---------------------------------------------------------------- helpers
bold=$'\e[1m' green=$'\e[32m' yellow=$'\e[33m' red=$'\e[31m' reset=$'\e[0m'
step() { printf '\n%s==>%s %s%s%s\n' "$green" "$reset" "$bold" "$*" "$reset"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '    %s!%s %s\n' "$yellow" "$reset" "$*"; }
die()  { printf '%sx%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
quiet() {  # run silently; show output only on failure
  local log rc; log=$(mktemp)
  if "$@" >"$log" 2>&1; then rm -f "$log"; else rc=$?; cat "$log" >&2; rm -f "$log"; return $rc; fi
}
confirm() {  # confirm "Question" [default y|n]
  local def=${2:-y} reply
  if ((ASSUME_YES)) || [[ ! -r /dev/tty ]]; then [[ $def == y ]]; return; fi
  read -r -p "    $1 [$([[ $def == y ]] && echo Y/n || echo y/N)]: " reply </dev/tty || true
  reply=${reply:-$def}
  [[ $reply == [Yy]* ]]
}
clone_or_pull() {  # clone_or_pull URL DIR
  if [[ -d $2/.git ]]; then
    git -C "$2" pull -q --ff-only || warn "couldn't update $2"
  else
    git clone -q --depth 1 "$1" "$2"
  fi
}

((EUID != 0)) || die "run this as your normal user, not root (it uses sudo where needed)"
have sudo || die "sudo is needed"
. /etc/os-release
[[ " ${ID:-} ${ID_LIKE:-} " == *" ubuntu "* || ${ID:-} == ubuntu ]] || die "this script is for Ubuntu (found: ${PRETTY_NAME:-unknown})"

printf '%stienviitta/dotfiles%s · %s · repo: %s\n' "$bold" "$reset" "$PRETTY_NAME" "${DOTFILES_DIR/#$HOME/~}"
sudo -v   # ask for the password once, up front
export DEBIAN_FRONTEND=noninteractive

# ---------------------------------------------------------------- 1. system update
if ((DO_UPDATE)); then
  step "Updating Ubuntu"
  quiet sudo apt-get update
  sudo apt-get full-upgrade -y
  sudo apt-get autoremove -y >/dev/null
  # snaps (Firefox, App Center…) are not refreshed here: snapd updates them in the background
fi

# ---------------------------------------------------------------- 2. packages
step "Installing packages"
quiet sudo apt-get update
quiet sudo apt-get install -y zsh ghostty fzf zoxide bat fd-find ripgrep tmux git lazygit podman stow \
  curl wget unzip ca-certificates fontconfig wl-clipboard
info "zsh ghostty fzf zoxide bat fd ripgrep tmux git lazygit podman stow"

# Ubuntu names these batcat and fdfind; give them their usual names
mkdir -p "$HOME/.local/bin"
have batcat && ln -sfn "$(command -v batcat)" "$HOME/.local/bin/bat"
have fdfind && ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd"
export PATH="$HOME/.local/bin:$PATH"

# ---------------------------------------------------------------- 3. gh from GitHub's repo
step "GitHub CLI"
if [[ ! -f /etc/apt/sources.list.d/github-cli.list ]]; then
  sudo mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
  sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  quiet sudo apt-get update
fi
quiet sudo apt-get install -y gh
info "$(gh --version | head -1)"

# ---------------------------------------------------------------- 4. font
step "Hack Nerd Font"
font_dir="$HOME/.local/share/fonts/HackNerdFont"
if [[ -d $font_dir ]]; then
  info "already installed"
else
  tmp=$(mktemp -d)
  if curl -fsSL -o "$tmp/Hack.zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Hack.zip; then
    mkdir -p "$font_dir" && unzip -q -o "$tmp/Hack.zip" -d "$font_dir" && fc-cache -f "$font_dir" >/dev/null
    info "installed"
  else
    warn "download failed; run this script again later"
  fi
  rm -rf "$tmp"
fi

# ---------------------------------------------------------------- 5. backup + stow
step "Linking configs"
backed_up=0
for pkg in "${PACKAGES[@]}"; do
  while IFS= read -r -d '' src; do
    rel=${src#"$DOTFILES_DIR/$pkg/"}
    dst="$HOME/$rel"
    [[ -e $dst || -L $dst ]] || continue
    [[ -L $dst && $(readlink -f "$dst") == "$DOTFILES_DIR/"* ]] && continue   # already ours
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$dst" "$BACKUP_DIR/$rel"
    info "backed up ~/$rel"
    backed_up=1
  done < <(find "$DOTFILES_DIR/$pkg" -type f -print0)
done
stow --dir "$DOTFILES_DIR" --target "$HOME" --no-folding --restow "${PACKAGES[@]}"
info "stowed: ${PACKAGES[*]}"
((backed_up)) && info "old configs saved in ${BACKUP_DIR/#$HOME/~}"

# ---------------------------------------------------------------- 6. shell + tmux plugins
step "Oh My Zsh, Powerlevel10k and plugins"
ZSH="$HOME/.oh-my-zsh"
ZSH_CUSTOM="$ZSH/custom"
clone_or_pull https://github.com/ohmyzsh/ohmyzsh.git                 "$ZSH"
clone_or_pull https://github.com/romkatv/powerlevel10k.git           "$ZSH_CUSTOM/themes/powerlevel10k"
clone_or_pull https://github.com/zsh-users/zsh-autosuggestions.git   "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_or_pull https://github.com/zsh-users/zsh-syntax-highlighting.git "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
clone_or_pull https://github.com/Aloxaf/fzf-tab.git                  "$ZSH_CUSTOM/plugins/fzf-tab"
info "done"

step "tmux plugins"
TPM="$HOME/.config/tmux/plugins/tpm"
clone_or_pull https://github.com/tmux-plugins/tpm "$TPM"
if timeout 300 "$TPM/bin/install_plugins" >/dev/null 2>&1; then
  info "installed"
else
  warn "some plugins didn't install; inside tmux press Ctrl-Space then I"
fi

# ---------------------------------------------------------------- 7. git signing
step "Git identity and SSH commit signing"
name=$(git config --global user.name || true)
email=$(git config --global user.email || true)
[[ -n $name && -n $email ]] || warn "set your identity: git config --global user.name/user.email (kept in ~/.gitconfig, not this repo)"
info "${name:-?} <${email:-?}>"

pubkey="$HOME/.ssh/id_ed25519.pub"
if [[ ! -f $pubkey ]]; then
  warn "no $pubkey; make one with: ssh-keygen -t ed25519 -C \"$(hostname)\", then run this again"
elif [[ $(git config --global gpg.format || true) == ssh ]]; then
  info "already signing with $(git config --global user.signingkey)"
elif confirm "Sign every commit with your SSH key ($pubkey)?" y; then
  git config --global gpg.format ssh
  git config --global user.signingkey "$pubkey"
  git config --global commit.gpgsign true
  git config --global tag.gpgsign true
  # lets `git log --show-signature` verify your own commits locally
  signers="$HOME/.config/git/allowed_signers"
  mkdir -p "$(dirname "$signers")"
  echo "${email:-$USER} $(cut -d' ' -f1,2 "$pubkey")" > "$signers"
  git config --global gpg.ssh.allowedSignersFile "$signers"
  info "commits and tags are now signed"
fi

# Register the key on GitHub as a *signing* key (separate from the auth key)
if [[ -f $pubkey ]] && have gh && gh auth status >/dev/null 2>&1; then
  key_body=$(cut -d' ' -f2 "$pubkey")
  if gh ssh-key list 2>/dev/null | grep -F "$key_body" | grep -q signing; then
    info "signing key already on GitHub"
  elif confirm "Upload it to GitHub as a signing key (for the Verified badge)?" y; then
    if ! gh api user/ssh_signing_keys >/dev/null 2>&1; then
      info "gh needs the admin:ssh_signing_key scope; a browser login follows"
      gh auth refresh -h github.com -s admin:ssh_signing_key </dev/tty
    fi
    gh ssh-key add "$pubkey" --type signing --title "$(hostname) signing" && info "added"
  fi
fi

# ---------------------------------------------------------------- 8. login shell, terminal, podman
step "Login shell"
zsh_path=$(command -v zsh)
if [[ $(getent passwd "$USER" | cut -d: -f7) == "$zsh_path" ]]; then
  info "already zsh"
else
  sudo chsh -s "$zsh_path" "$USER" && info "zsh (takes effect after you log out and back in)"
fi

step "Default terminal"
xdg_list="$HOME/.config/xdg-terminals.list"
if [[ -f $xdg_list ]] && grep -q ghostty "$xdg_list"; then
  info "already Ghostty"
elif confirm "Make Ghostty the default terminal (Ctrl-Alt-T, 'Open in Terminal')?" y; then
  desktop=$(basename "$(ls /usr/share/applications/*ghostty*.desktop 2>/dev/null | head -1)")
  if [[ -n $desktop ]]; then
    printf '%s\n' "$desktop" > "$xdg_list"
    if update-alternatives --list x-terminal-emulator 2>/dev/null | grep -q ghostty; then
      sudo update-alternatives --set x-terminal-emulator "$(update-alternatives --list x-terminal-emulator | grep ghostty | head -1)"
    fi
    info "Ghostty ($desktop)"
  else
    warn "couldn't find Ghostty's .desktop file"
  fi
fi

step "Podman"
if podman info >/dev/null 2>&1; then
  info "rootless podman OK ($(podman --version))"
else
  warn "podman info failed; check /etc/subuid and /etc/subgid have a line for $USER"
fi

# ---------------------------------------------------------------- 9. udev rule
# Copied, not stowed: it belongs to root. It only matches the um790's Bluetooth adapter.
step "Wake from suspend with Bluetooth mouse/keyboard"
rule=etc/udev/rules.d/90-bluetooth-wakeup.rules
if cmp -s "$DOTFILES_DIR/system/$rule" "/$rule"; then
  info "already installed"
else
  sudo install -D -m 644 "$DOTFILES_DIR/system/$rule" "/$rule"
  sudo udevadm control --reload
  info "installed (takes effect after a reboot)"
fi

printf '\n%s✓ done%s\n' "$green$bold" "$reset"
printf '  Next: log out and back in (zsh becomes your shell), open Ghostty and run: p10k configure\n'
[[ -f /var/run/reboot-required ]] && printf '  %s!%s The update needs a reboot: sudo reboot\n' "$yellow" "$reset"
exit 0
