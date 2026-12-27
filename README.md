# dotfiles

My Linux (Ubuntu 26.04 LTS) developer environment: **Ghostty**, **zsh** with **Oh My Zsh** and **Powerlevel10k**, the five small tools (**fzf**, **zoxide**, **bat**, **ripgrep**, **fd**), **tmux**, **git** + **gh** + **lazygit**, and rootless **podman**. **Zed** is the editor (no Neovim).

Inspired by [CodeOpsHQ/dotfiles](https://github.com/CodeOpsHQ/dotfiles) and its "perfect developer environment on Linux for 2027" video.

## Install

```bash
git clone git@github.com:tienviitta/dotfiles.git ~/dotfiles
~/dotfiles/bootstrap.sh          # --no-update to skip the apt upgrade, --yes for no questions
```

Then log out and back in, open Ghostty and run `p10k configure`. It writes a plain `~/.p10k.zsh`. Move that into the repo and re-link it:

```bash
mv ~/.p10k.zsh ~/dotfiles/zsh/.p10k.zsh && cd ~/dotfiles && stow --no-folding -R -t ~ zsh && git add zsh/.p10k.zsh
```

Zed may also replace its `settings.json` symlink with a plain file when it saves. If `ls -l ~/.config/zed/settings.json` no longer shows a link, run `cd ~/dotfiles && stow --no-folding --adopt -t ~ zed`. That pulls Zed's version into the repo; check it with `git diff`.

What [`bootstrap.sh`](bootstrap.sh) does (it's safe to run again):

1. Updates Ubuntu with `apt full-upgrade`. Snaps aren't touched; snapd updates them in the background.
2. Installs the tools with apt. It links `bat` and `fd` to Ubuntu's `batcat`/`fdfind`.
3. Installs `gh` from GitHub's apt repo, since the Ubuntu archive's build is too old.
4. Installs the Hack Nerd Font.
5. Moves any config it would replace to `~/.dotfiles-backup/<date>/`, then links everything with GNU Stow.
6. Installs Oh My Zsh, Powerlevel10k, zsh-autosuggestions, zsh-syntax-highlighting, fzf-tab, and TPM with the tmux plugins.
7. Turns on SSH commit signing and uploads the key to GitHub as a signing key, so commits show **Verified**.
8. Makes zsh the login shell and, if you agree, Ghostty the default terminal. Then it checks rootless podman.
9. Installs a udev rule that lets a Bluetooth mouse or keyboard wake the PC from suspend. It only matches my um790's MediaTek adapter (`0e8d:c616`) and does nothing on other machines.

## Layout

One [GNU Stow](https://www.gnu.org/software/stow/) package per tool. Links are made file by file (`--no-folding`), so plugins and caches never end up in the repo.

| Package   | Files                                          |
|-----------|------------------------------------------------|
| `zsh`     | `~/.zshrc`, `~/.p10k.zsh`, `~/.config/zsh/aliases.zsh` |
| `ghostty` | `~/.config/ghostty/config`                     |
| `tmux`    | `~/.config/tmux/tmux.conf`                     |
| `git`     | `~/.config/git/config`, `~/.config/git/ignore` |
| `lazygit` | `~/.config/lazygit/config.yml`                 |
| `zed`     | `~/.config/zed/settings.json`                  |

`system/` is not a Stow package. It holds root-owned files that `bootstrap.sh` copies to the same path under `/`.

Re-link by hand: `cd ~/dotfiles && stow --no-folding -R -t ~ zsh ghostty tmux git lazygit zed`

**Not in this repo:** your git name and email, and the signing setup. Both stay in `~/.gitconfig`, which git reads after `~/.config/git/config`, so its values win. Put machine-specific shell config in `~/.zshrc.local`.

## Cheat sheet

| Keys / command | What it does |
|---|---|
| `Ctrl-R` / `Ctrl-T` / `Alt-C` | fzf: history / files / cd into folder |
| `Tab` | fzf-tab completion with previews (`<` `>` switch groups) |
| `cd foo` / `cdi` / `z foo` / `zi` | zoxide jumps |
| `Esc Esc` | prefix the last command with `sudo` |
| `lg` | lazygit |
| `zf [query]` | fuzzy-pick a file, open in Zed |
| `rgz pattern` | ripgrep → fzf → open Zed at the line |
| tmux prefix | `Ctrl-Space`; `hjkl` panes, `r` reload, `o` sessions, `p` floating pane, `I` install plugins |

## Guides

- [tmux](docs/tmux.md)
- [fzf and zoxide](docs/fzf-zoxide.md)

## License

MIT
